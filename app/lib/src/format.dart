/// Parses user input like "80,3", "80.3" or "1.144,28" (German grouping).
/// Returns null for anything else.
double? parseGermanDecimal(String input) {
  var s = input.trim().replaceAll(' ', '').replaceAll('€', '');
  if (s.isEmpty) return null;
  if (s.contains(',')) {
    s = s.replaceAll('.', '').replaceAll(',', '.');
  }
  if (!RegExp(r'^[+-]?\d+(\.\d+)?$').hasMatch(s)) return null;
  return double.tryParse(s);
}

/// Formats an area for display, e.g. 80.3 -> "80,3", 80.0 -> "80".
String formatArea(double area) {
  var s = area.toStringAsFixed(2).replaceAll('.', ',');
  if (s.endsWith(',00')) return s.substring(0, s.length - 3);
  if (s.endsWith('0')) s = s.substring(0, s.length - 1);
  return s;
}
