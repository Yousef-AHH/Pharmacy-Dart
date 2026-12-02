// Owner: Member 2 (Language Features)
//
// Dart feature: EXTENSION METHODS on String, used by substitute search.

/// International (INN) names, keyed by common regional synonyms. A Lebanese
/// pharmacist may be handed a US prescription for "acetaminophen" while the
/// shelf says "paracetamol".
const _ingredientSynonyms = <String, String>{
  'acetaminophen': 'paracetamol',
  'apap': 'paracetamol',
  'salbutamol sulphate': 'salbutamol',
  'albuterol': 'salbutamol',
  'co-amoxiclav': 'amoxicillin clavulanic acid',
  'amoxicillin/clavulanic acid': 'amoxicillin clavulanic acid',
  'amoxicillin + clavulanic acid': 'amoxicillin clavulanic acid',
};

const _accents = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ï': 'i',
  'î': 'i',
  'ó': 'o',
  'ô': 'o',
  'ö': 'o',
  'ú': 'u',
  'ü': 'u',
  'û': 'u',
  'ç': 'c',
};

extension PharmacyString on String {
  /// Lower-case, accents removed, punctuation and repeated spaces collapsed.
  /// "  Doliprane®  500 " -> "doliprane 500".
  String get normalized {
    final buffer = StringBuffer();
    for (final ch in toLowerCase().split('')) {
      buffer.write(_accents[ch] ?? ch);
    }
    return buffer
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9/+\- ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// [normalized] and then mapped to the international ingredient name.
  String get canonicalIngredient {
    final n = normalized;
    return _ingredientSynonyms[n] ?? n;
  }

  /// Case- and accent-insensitive "contains".
  bool looselyContains(String query) => normalized.contains(query.normalized);

  /// Pads to exactly [width] characters, or cuts and ends with '~' if longer.
  /// Keeps CLI table columns aligned.
  String fit(int width) => length <= width ? padRight(width) : '${substring(0, width - 1)}~';

  /// `"panadol"` -> `"Panadol"`. Empty strings are returned unchanged.
  String get capitalized => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}
