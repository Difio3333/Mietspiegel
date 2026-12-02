/// Money and area helpers. All money is held as integer cents and all areas as
/// integer hundredths of a square metre, so the engine never accumulates
/// floating-point error.
library;

/// Converts a euro amount with at most two decimals (as found in the data
/// file) to cents.
int eurosToCents(num euros) => (euros * 100).round();

/// Converts a living area in m² to hundredths of a m² (e.g. 80.3 -> 8030).
int areaToHundredths(num areaM2) => (areaM2 * 100).round();

/// Divides [numerator] by [denominator] and rounds half away from zero.
///
/// ASSUMPTION: the official calculator computes on its server, so its rounding
/// mode is unknown. Commercial half-up rounding is the usual choice in German
/// administrative software; the golden tests will confirm or refute this.
int divRoundHalfUp(int numerator, int denominator) {
  assert(denominator > 0);
  final sign = numerator < 0 ? -1 : 1;
  final abs = numerator.abs();
  return sign * ((abs * 2 + denominator) ~/ (denominator * 2));
}

/// Formats cents as a German euro string, e.g. 114428 -> "1.144,28".
String formatCents(int cents) {
  final negative = cents < 0;
  final abs = cents.abs();
  final euros = (abs ~/ 100).toString();
  final rest = (abs % 100).toString().padLeft(2, '0');
  final grouped = StringBuffer();
  for (var i = 0; i < euros.length; i++) {
    if (i > 0 && (euros.length - i) % 3 == 0) grouped.write('.');
    grouped.write(euros[i]);
  }
  return '${negative ? '-' : ''}$grouped,$rest';
}
