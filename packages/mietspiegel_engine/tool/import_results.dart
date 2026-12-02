// Merges recorded official results (docs/golden_results_2025.json) with the
// flat definitions (test/golden/flats_2025.pending.json) into the golden file
// test/golden/flats_2025.json used by golden_test.dart.
//
//   dart run tool/import_results.dart
//
// Re-running is safe: the golden file is rebuilt from both inputs each time.
import 'dart:convert';
import 'dart:io';

void main() {
  final pending = (jsonDecode(
              File('test/golden/flats_2025.pending.json').readAsStringSync())
          as List<Object?>)
      .cast<Map<String, Object?>>();
  final results = jsonDecode(
          File('../../docs/golden_results_2025.json').readAsStringSync())
      as Map<String, Object?>;
  final recorded = results['flats'] as Map<String, Object?>;
  final collected = results['collected'] as String?;

  num parse(Object? v) => num.parse(v as String);

  final golden = <Map<String, Object?>>[];
  for (final flat in pending) {
    final id = flat['id'] as String;
    final rec = recorded[id] as Map<String, Object?>?;
    if (rec == null) continue;

    final input = flat['input'] as Map<String, Object?>;
    final area = parse(rec['wohnflaeche']);
    if (area != input['area']) {
      stderr.writeln('$id: recorded area $area != defined area ${input['area']}');
      exitCode = 1;
      return;
    }

    final r = rec['result'] as Map<String, Object?>;
    Map<String, Object?> part(String k) => r[k] as Map<String, Object?>;
    final expected = <String, Object?>{
      'average_per_m2': parse(part('average')['eur_m2']),
      'range_low_per_m2': parse(part('range_low')['eur_m2']),
      'range_high_per_m2': parse(part('range_high')['eur_m2']),
      'average_monthly': parse(part('average')['eur_month']),
      'range_low_monthly': parse(part('range_low')['eur_month']),
      'range_high_monthly': parse(part('range_high')['eur_month']),
    };
    final dev = rec['mit_begruendeten_abweichungen'] as Map<String, Object?>?;
    if (dev != null) expected['with_deviations_per_m2'] = parse(dev['eur_m2']);

    golden.add({
      'name': '$id: ${flat['purpose']}',
      'recorded': collected,
      'input': input,
      'expected': expected,
      if ((rec['notes'] as String?)?.isNotEmpty ?? false) 'notes': rec['notes'],
    });
  }

  File('test/golden/flats_2025.json').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(golden)}\n');
  stdout.writeln('Imported ${golden.length} golden flats.');
}
