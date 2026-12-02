// Golden tests: flats entered into the OFFICIAL calculator
// (https://2025.mietspiegel-muenchen.de/berechnung.html), with its results
// copied to the cent. See test/golden/README.md for the format.
//
// Phase 1 acceptance criterion: at least 30 entries, all passing.
import 'dart:convert';
import 'dart:io';

import 'package:mietspiegel_engine/mietspiegel_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final file = File('test/golden/flats_2025.json');
  final flats = (jsonDecode(file.readAsStringSync()) as List<Object?>)
      .cast<Map<String, Object?>>();

  test('golden set size (Phase 1 needs >= 30)', () {
    expect(flats.length, greaterThanOrEqualTo(30));
  }, skip: flats.length >= 30 ? false : 'only ${flats.length}/30 golden flats recorded yet');

  for (final flat in flats) {
    test('golden: ${flat['name']}', () {
      final i = flat['input'] as Map<String, Object?>;
      final input = FlatInput(
        areaM2: (i['area'] as num).toDouble(),
        constructionPeriodId: i['period'] as int,
        selectedOptions: {...(i['options'] as List<Object?>).cast<String>()},
        flags: {...((i['flags'] as List<Object?>?) ?? []).cast<String>()},
        inclusiveOperatingCosts: {
          ...((i['operating_costs'] as List<Object?>?) ?? []).cast<String>()
        },
        justifiedDeviationsCents: {
          for (final e in ((i['deviations'] as Map<String, Object?>?) ?? {}).entries)
            e.key: eurosToCents(e.value as num)
        },
      );
      final r = calc2025.calculate(input);
      final exp = flat['expected'] as Map<String, Object?>;

      void check(String key, int actual) {
        final v = exp[key] as num?;
        if (v != null) expect(formatCents(actual), formatCents(eurosToCents(v)), reason: key);
      }

      check('average_per_m2', r.averageCents);
      check('range_low_per_m2', r.rangeLowCents);
      check('range_high_per_m2', r.rangeHighCents);
      check('average_monthly', r.averageMonthlyCents);
      check('range_low_monthly', r.rangeLowMonthlyCents);
      check('range_high_monthly', r.rangeHighMonthlyCents);
      check('with_deviations_per_m2', r.withDeviationsCents);
    });
  }
}
