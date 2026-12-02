# mietspiegel_engine

Pure-Dart calculation engine for the Munich Mietspiegel. It has no Flutter or IO dependencies, so the app supplies the JSON (for example from bundled assets).

```dart
final data = MietspiegelData.fromJsonString(json); // data/mietspiegel_2025.json
final calc = MietspiegelCalculator(data);

final input = FlatInput(
  areaM2: 80.3,
  constructionPeriodId: data.periodForYear(1905)!.id,
  selectedOptions: {'gut', 'guter_altbau', 'guter_boden', 'terrasse_balkon'},
);

final issues = calc.validate(input);   // all problems at once, for the UI
final r = calc.calculate(input);       // throws MietspiegelValidationException
print('${formatCents(r.averageCents)} €/m² '
      '(${formatCents(r.rangeLowCents)}–${formatCents(r.rangeHighCents)})');
```

## Design

- **Integer cents everywhere.** Amounts are cents and areas are 1/100 m². No floating-point drift.
- **Data-driven.** Every amount, range, eligibility rule and group constraint is in the JSON. A new Mietspiegel edition means a new data file, not new code.
- **Validation collects every issue** (`IssueCode` plus the subject id), so the questionnaire can highlight the right step.
- **Full breakdown.** `result.lines` mirrors the brochure's Tabelle 6a/7, which the result screen can show.

## Behaviour confirmed against the official calculator (2026-12-01, 32 golden flats)

1. **Rounding:** €/month = €/m² × area, rounded **half-up** to the cent in exact arithmetic. Flats F01–F04 and F29 include 7 exact half-cent cases. Banker's rounding and binary-float rounding both fail on them.
2. **Per-flat operating costs** (antenna, satellite, cable) are added to the monthly rent as exact euro amounts, not as a rounded €/m² share. The €/m² figure shown is (per-m² sum × area + per-flat amounts) ÷ area, rounded. Confirmed by F23 and F24.
3. **Sum of justified deviations** is clamped to the Table 4 range. Confirmed by F26, where the calculator says the deviations are *"auf den maximal zulässigen Wert von 2,77 Euro/m²/Monat gekappt"*.
4. **Out-of-period inputs are rejected** by both tools. The official calculator shows a "Warnung" while a field is empty, but a blocking "Konflikt" once a value is entered. This applies to appliances without a basic kitchen (W1) and a Wärmedämmung deviation on a pre-1949 building (W2). See `warning_cases` in `docs/golden_results_2025.json`.

Still unverified: whether €/m² is rounded per step or only at the end. Every table value has two decimals, so the two are indistinguishable except for per-flat operating costs, which F23 and F24 cover.

## Tests

```sh
dart test
```

`test/golden/flats_2025.json` holds 32 flats recorded from the official calculator (see the README in that folder). To add more: put the definition in `flats_2025.pending.json`, record the official result in `docs/golden_results_2025.json`, then run `dart run tool/import_results.dart`.
