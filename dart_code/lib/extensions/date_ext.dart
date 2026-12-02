// Owner: Member 2 (Language Features)
//
// Dart feature: EXTENSION METHODS.
// We add domain-specific methods to the built-in DateTime class without
// subclassing it or writing a static helper class. Call sites read naturally:
//   batch.expiry.daysUntil(today)      instead of  DateUtils.daysUntil(...)
//   batch.expiry.isExpiringSoon(...)

extension PharmacyDate on DateTime {
  /// The same calendar day at 00:00 UTC. All expiry maths works on whole
  /// days in UTC, so daylight-saving changes can never shift a result by one.
  DateTime get dateOnly => DateTime.utc(year, month, day);

  /// Whole days from [from] (default: today) until this date.
  /// Negative when this date is in the past.
  int daysUntil([DateTime? from]) => dateOnly.difference((from ?? DateTime.now()).dateOnly).inDays;

  /// True when this date has passed. A product expiring *today* is still
  /// usable today and becomes expired tomorrow.
  bool isExpiredOn([DateTime? today]) => daysUntil(today) < 0;

  /// True when the date is today or within the next [withinDays] days.
  bool isExpiringSoon({int withinDays = 30, DateTime? from}) {
    final days = daysUntil(from);
    return days >= 0 && days <= withinDays;
  }

  /// `2027-03-31` style string used in the CLI and JSON file.
  String get isoDate => dateOnly.toIso8601String().substring(0, 10);
}

/// Parses a strict `YYYY-MM-DD` date into a UTC calendar date.
/// Returns null instead of throwing, so the CLI can re-prompt.
/// Impossible dates such as 2027-13-01 or 2027-02-30 are rejected (the
/// built-in DateTime.parse would silently roll them over to another day).
DateTime? tryParseDate(String? input) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(input?.trim() ?? '');
  if (match == null) return null;
  final [y, m, d] = [for (var i = 1; i <= 3; i++) int.parse(match[i]!)];
  final date = DateTime.utc(y, m, d);
  return (date.year, date.month, date.day) == (y, m, d) ? date : null;
}
