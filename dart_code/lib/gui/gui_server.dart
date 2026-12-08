// Owner: Member 3 (Interface) — local web GUI.
//
// A tiny HTTP server (dart:io only, no packages) that exposes the same
// InventoryService the CLI uses as a JSON API, and serves one HTML page
// (gui_page.dart) that calls it. It listens on 127.0.0.1 only.

import 'dart:convert';
import 'dart:io';

import '../errors/exceptions.dart';
import '../extensions/batch_list_ext.dart';
import '../extensions/date_ext.dart';
import '../models/batch.dart';
import '../models/medicine.dart';
import '../models/stock_status.dart';
import '../services/csv_importer.dart';
import '../services/inventory_service.dart';
import 'gui_page.dart';

class GuiServer {
  GuiServer(this.inventory);

  final InventoryService inventory;

  /// True when there are changes that have not been written to disk yet.
  bool _dirty = false;

  HttpServer? _server;

  Future<HttpServer> start({int port = 8080}) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    _server = server;
    server.listen(_handle);
    return server;
  }

  Future<void> close() async => _server?.close(force: true);

  // -------------------------------------------------------------- routing --

  Future<void> _handle(HttpRequest req) async {
    final res = req.response;
    try {
      final path = req.uri.path;
      if (req.method == 'GET' && path == '/') {
        res.headers.contentType = ContentType.html;
        res.write(guiPage);
      } else if (req.method == 'GET' && path == '/api/state') {
        _json(res, _state());
      } else if (req.method == 'GET' && path == '/api/substitutes') {
        _json(res, _substitutes(req.uri.queryParameters['q'] ?? ''));
      } else if (req.method == 'POST' && path.startsWith('/api/')) {
        final body = await _readBody(req);
        _json(res, await _post(path.substring(5), body));
      } else {
        res.statusCode = HttpStatus.notFound;
        res.write('Not found');
      }
    } on PharmacyException catch (e) {
      _error(res, e.message);
    } on FormatException catch (e) {
      _error(res, e.message);
    } on ArgumentError catch (e) {
      _error(res, '${e.name ?? 'value'} ${e.message}');
    } on FileSystemException catch (e) {
      _error(res, '${e.message}: ${e.path}');
    } catch (e) {
      res.statusCode = HttpStatus.internalServerError;
      _json(res, {'error': 'Unexpected error: $e'});
    } finally {
      await res.close();
    }
  }

  Future<Map<String, Object?>> _post(
      String action, Map<String, Object?> b) async {
    switch (action) {
      case 'dispense':
        final id = _str(b, 'id');
        final m = inventory.require(id);
        final (:dispensed, :shortfall, :allocations) =
            inventory.dispense(id, _int(b, 'quantity'));
        _dirty = true;
        return {
          'message': 'Dispensed $dispensed unit(s) of ${m.displayName}: '
              '${allocations.map((a) => '${a.quantity} from lot ${a.lot}').join(', ')}.',
          if (shortfall > 0) 'shortfall': shortfall,
        };

      case 'medicine':
        final formText = _str(b, 'form');
        final m = Medicine(
          id: inventory.nextId(),
          brandName: _str(b, 'brandName'),
          activeIngredient: _str(b, 'activeIngredient'),
          strength: (b['strength'] as String? ?? '').trim(),
          form: DosageForm.tryParse(formText) ??
              (throw FormatException('Unknown dosage form "$formText".')),
          reorderLevel: _int(b, 'reorderLevel'),
        );
        inventory.add(m);
        _dirty = true;
        return {'message': 'Added ${m.id} ${m.displayName}.', 'id': m.id};

      case 'batch':
        final id = _str(b, 'id');
        final expiry = tryParseDate(b['expiry'] as String?) ??
            (throw const FormatException(
                'Expiry must be a date (YYYY-MM-DD).'));
        if (expiry.isBefore(inventory.today)) {
          throw FormatException(
              'This batch already expired on ${expiry.isoDate}; '
              'expired stock cannot be received.');
        }
        final supplier = (b['supplier'] as String? ?? '').trim();
        final batch = inventory.addBatch(
          id,
          Batch(
            lot: _str(b, 'lot'),
            expiry: expiry,
            qty: _int(b, 'quantity'),
            costPrice: _num(b, 'costPrice'),
            supplier: supplier.isEmpty ? null : supplier,
          ),
        );
        _dirty = true;
        return {
          'message': 'Received ${batch.quantity} unit(s) of lot ${batch.lot}.'
        };

      case 'writeoff':
        final (:batches, :units, :value) = inventory.writeOffExpired();
        if (batches > 0) _dirty = true;
        return {
          'message': batches == 0
              ? 'No expired stock to write off.'
              : 'Wrote off $batches lot(s), $units unit(s), \$${value.toStringAsFixed(2)}.',
        };

      case 'import':
        final path = (b['path'] as String? ?? '').trim();
        final (:medicines, :rows, :errors) = await importCsvInBackground(
            path.isEmpty ? 'data/import_sample.csv' : path);
        final added = inventory.merge(medicines);
        if (medicines.isNotEmpty) _dirty = true;
        return {
          'message': 'Read $rows row(s): $added new medicine(s), '
              '${medicines.length - added} updated.',
          'errors': [
            for (final (:line, :error) in errors) 'line $line: $error'
          ],
        };

      case 'save':
        await inventory.save();
        _dirty = false;
        return {
          'message':
              'Saved ${inventory.length} medicines to ${inventory.storage?.path}.'
        };

      default:
        throw FormatException('Unknown action "$action".');
    }
  }

  // ---------------------------------------------------------------- views --

  Map<String, Object?> _state() {
    final today = inventory.today;
    final (:totalValue, :expiredLoss) = inventory.summary();
    final medicines = inventory.medicines.toList()
      ..sort((a, b) => a.brandName.compareTo(b.brandName));
    return {
      'today': today.isoDate,
      'warningDays': inventory.warningDays,
      'file': inventory.storage?.path,
      'unsaved': _dirty,
      'forms': [for (final f in DosageForm.values) f.label],
      'summary': {
        'medicines': inventory.length,
        'units':
            medicines.fold(0, (s, m) => s + m.batches.usableQuantity(today)),
        'stockValue': totalValue,
        'expiredLoss': expiredLoss,
      },
      'medicines': [
        for (final m in medicines)
          {
            'id': m.id,
            'name': m.displayName,
            'brandName': m.brandName,
            'ingredient': m.activeIngredient,
            'reorderLevel': m.reorderLevel,
            'usable': m.batches.usableQuantity(today),
            // Whether the medicine can be sold, judged on usable stock only.
            // An expired lot still on the shelf is reported separately, so a
            // fresh delivery shows as "In stock" even before the old lot is
            // written off.
            'status': _status(classify(m.batches.usableOn(today),
                reorderLevel: m.reorderLevel,
                today: today,
                warningDays: inventory.warningDays)),
            'expiredUnits': m.batches.expiredOn(today).totalQuantity,
            'batches': [
              for (final b in m.batches)
                {
                  'lot': b.lot,
                  'expiry': b.expiry.isoDate,
                  'quantity': b.quantity,
                  'costPrice': b.costPrice,
                  'supplier': b.supplier,
                  'expired': b.isExpiredOn(today),
                },
            ],
          },
      ],
      'alerts': [
        for (final (:medicine, :status) in inventory.alerts())
          {'id': medicine.id, 'name': medicine.displayName, ..._status(status)},
      ],
      'reorders': [
        for (final r in inventory.reorderSuggestions())
          {
            'id': r.medicine.id,
            'name': r.medicine.displayName,
            'usable': r.usable,
            'avgDailySales': r.avgDailySales,
            'daysOfCover': r.daysOfCover,
            'suggestedQty': r.suggestedQty,
          },
      ],
    };
  }

  List<Map<String, Object?>> _substitutes(String query) {
    final named = inventory.findById(query);
    final list = named != null
        ? inventory.substitutesFor(named.id)
        : inventory.findSubstitutes(query);
    return [
      for (final (:medicine, :inStock, :status) in list)
        {
          'id': medicine.id,
          'name': medicine.displayName,
          'ingredient': medicine.activeIngredient,
          'inStock': inStock,
          'status': _status(status),
        },
    ];
  }

  /// `level` drives the colour in the page: bad (red), warn (yellow), ok.
  static Map<String, Object?> _status(StockStatus s) => {
        'label': s.label,
        'detail': s.detail,
        'level': switch (s) {
          Expired() || OutOfStock() => 'bad',
          LowStock() || ExpiringSoon() => 'warn',
          InStock() => 'ok',
        },
      };

  // -------------------------------------------------------------- helpers --

  static Future<Map<String, Object?>> _readBody(HttpRequest req) async {
    final text = await utf8.decoder.bind(req).join();
    if (text.trim().isEmpty) return {};
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Expected a JSON object.');
    }
    return decoded;
  }

  static String _str(Map<String, Object?> b, String key) {
    final v = (b[key] as String? ?? '').trim();
    if (v.isEmpty) throw FormatException('"$key" is required.');
    return v;
  }

  static int _int(Map<String, Object?> b, String key) => switch (b[key]) {
        final int v => v,
        final String s when int.tryParse(s.trim()) != null =>
          int.parse(s.trim()),
        _ => throw FormatException('"$key" must be a whole number.'),
      };

  static double _num(Map<String, Object?> b, String key) => switch (b[key]) {
        final num v => v.toDouble(),
        final String s when double.tryParse(s.trim()) != null =>
          double.parse(s.trim()),
        _ => throw FormatException('"$key" must be a number.'),
      };

  void _json(HttpResponse res, Object? data) {
    res.headers.contentType = ContentType.json;
    res.write(jsonEncode(data));
  }

  void _error(HttpResponse res, String message) {
    res.statusCode = HttpStatus.badRequest;
    _json(res, {'error': message});
  }
}
