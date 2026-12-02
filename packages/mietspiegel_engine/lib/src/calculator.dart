/// The calculation itself (Arbeitsschritte 1-6 of the brochure).
library;

import 'data.dart';
import 'input.dart';
import 'money.dart';
import 'result.dart';
import 'validation.dart';

class MietspiegelCalculator {
  const MietspiegelCalculator(this.data);

  final MietspiegelData data;

  /// Table 5 deviations that describe opposite facts and exclude each other.
  static const _exclusiveDeviations = [
    {'fassade_besonders', 'fassade_nicht_besonders'},
  ];

  /// Returns all problems with [input]; empty means it can be calculated.
  List<ValidationIssue> validate(FlatInput input) {
    final issues = <ValidationIssue>[];
    final area = areaToHundredths(input.areaM2);
    if (area < data.minAreaM2 * 100 || area > data.maxAreaM2 * 100) {
      issues.add(ValidationIssue(IssueCode.areaOutOfScope, 'wohnflaeche',
          'Area ${input.areaM2} m² is outside ${data.minAreaM2}-${data.maxAreaM2} m².'));
    }

    final period = input.constructionPeriodId;
    final periodKnown = period >= 0 && period < data.periods.length;
    if (!periodKnown) {
      issues.add(ValidationIssue(IssueCode.unknownPeriod, 'baujahr',
          'Unknown construction period id $period.'));
    }

    void checkRequirement(Requirement? req, String subject) {
      if (req == null) return;
      if (periodKnown && req.periodIn != null && !req.periodIn!.contains(period)) {
        issues.add(ValidationIssue(IssueCode.periodNotAllowed, subject,
            '"$subject" is not allowed for construction period '
            '"${data.periods[period].label}".'));
      }
      if (req.flag != null && !input.flags.contains(req.flag)) {
        issues.add(ValidationIssue(IssueCode.missingPrecondition, subject,
            '"$subject" requires "${req.flag}".'));
      }
    }

    // Table 3.
    for (final id in input.selectedOptions) {
      final option = data.option(id);
      if (option == null) {
        issues.add(ValidationIssue(
            IssueCode.unknownId, id, 'Unknown adjustment option "$id".'));
      } else {
        checkRequirement(option.requires, id);
      }
    }
    for (final group in data.groups) {
      final chosen =
          group.options.where((o) => input.selectedOptions.contains(o.id));
      final count = chosen.length;
      if (group.select == SelectMode.exactlyOne && count == 0) {
        issues.add(ValidationIssue(IssueCode.missingChoice, group.id,
            'Exactly one option of "${group.id}" must be chosen.'));
      }
      if (group.select != SelectMode.any && count > 1) {
        issues.add(ValidationIssue(IssueCode.tooManyChoices, group.id,
            'At most one option of "${group.id}" may be chosen, got '
            '${chosen.map((o) => o.id).join(', ')}.'));
      }
    }

    // Table 1.
    final costIds = {for (final c in data.operatingCosts) c.id};
    for (final id in input.inclusiveOperatingCosts) {
      if (!costIds.contains(id)) {
        issues.add(ValidationIssue(
            IssueCode.unknownId, id, 'Unknown operating cost "$id".'));
      }
    }

    // Table 5.
    for (final entry in input.justifiedDeviationsCents.entries) {
      final dev =
          data.deviations.where((d) => d.id == entry.key).firstOrNull;
      if (dev == null) {
        issues.add(ValidationIssue(IssueCode.unknownId, entry.key,
            'Unknown justified deviation "${entry.key}".'));
        continue;
      }
      checkRequirement(dev.requires, dev.id);
      final max = dev.maxCents;
      final v = entry.value;
      if (max != null && (v * max < 0 || v.abs() > max.abs())) {
        issues.add(ValidationIssue(IssueCode.deviationOutOfBounds, dev.id,
            'Deviation "${dev.id}" must lie between 0 and '
            '${formatCents(max)} €/m², got ${formatCents(v)}.'));
      }
    }
    for (final pair in _exclusiveDeviations) {
      final given = pair.where((id) =>
          (input.justifiedDeviationsCents[id] ?? 0) != 0);
      if (given.length > 1) {
        issues.add(ValidationIssue(IssueCode.conflictingDeviations,
            given.join('+'), 'Deviations ${given.join(' and ')} exclude each other.'));
      }
    }
    return issues;
  }

  /// Calculates the ortsübliche Vergleichsmiete.
  ///
  /// Throws [MietspiegelValidationException] if [validate] reports issues.
  MietspiegelResult calculate(FlatInput input) {
    final issues = validate(input);
    if (issues.isNotEmpty) throw MietspiegelValidationException(issues);

    final area = areaToHundredths(input.areaM2);
    final lines = <BreakdownLine>[];

    // Step 1 - non-apportioned operating costs (only for inclusive rents).
    // Per-m² items are summed per m². Per-flat items (antenna, satellite,
    // cable) are kept as a monthly euro amount for the whole flat and are
    // only spread over the area when a per-m² figure is displayed. This
    // matches the official calculator (golden flats F23, F24).
    var operatingPerM2 = 0;
    var perFlatMonthly = 0;
    for (final item in data.operatingCosts) {
      if (!input.inclusiveOperatingCosts.contains(item.id)) continue;
      if (item.perM2Cents != null) {
        operatingPerM2 += item.perM2Cents!;
        lines.add(BreakdownLine(
            LineKind.operatingCost, item.id, item.labelDe, item.perM2Cents!));
      } else {
        perFlatMonthly += item.perFlatCents!;
        // Display value only; the result uses the exact monthly amount.
        lines.add(BreakdownLine(LineKind.operatingCost, item.id, item.labelDe,
            divRoundHalfUp(item.perFlatCents! * 100, area)));
      }
    }

    // Step 2 - base price: round area UP to the next whole m², pick the row.
    final wholeM2 = (area + 99) ~/ 100;
    final row = data.baseRows
        .firstWhere((r) => wholeM2 >= r.fromM2 && wholeM2 <= r.toM2);
    final base = row.pricesCents[input.constructionPeriodId];
    lines.add(BreakdownLine(LineKind.basePrice, 'grundpreis',
        'Grundpreis (${row.fromM2}-${row.toM2} m², '
        '${data.periods[input.constructionPeriodId].label})', base));

    // Step 3 - Table 3 surcharges and deductions, in data-file order.
    var surcharges = 0;
    var deductions = 0;
    var central = false;
    for (final group in data.groups) {
      for (final o in group.options) {
        if (!input.selectedOptions.contains(o.id)) continue;
        if (o.central) central = true;
        if (o.amountCents >= 0) {
          surcharges += o.amountCents;
        } else {
          deductions += -o.amountCents;
        }
        lines.add(BreakdownLine(
            o.amountCents >= 0 ? LineKind.surcharge : LineKind.deduction,
            o.id, o.labelDe, o.amountCents));
      }
    }

    // Everything that is defined per m² (exact, in cents).
    final perM2 = operatingPerM2 + base + surcharges - deductions;

    // A value per m² (exact cents) -> displayed €/m² and €/month, adding the
    // per-flat amounts exactly before rounding.
    int shownPerM2(int cents) =>
        divRoundHalfUp(cents * area + perFlatMonthly * 100, area);
    int monthly(int cents) =>
        divRoundHalfUp(cents * area + perFlatMonthly * 100, 100);

    final average = shownPerM2(perM2);
    final operating = average - (base + surcharges - deductions);

    // Step 4/6 - range.
    final width = central ? data.centralRange : data.nonCentralRange;
    final low = shownPerM2(perM2 - width.downCents);
    final high = shownPerM2(perM2 + width.upCents);

    // Step 5 - justified deviations; the result must stay within the range.
    var requested = 0;
    for (final dev in data.deviations) {
      final v = input.justifiedDeviationsCents[dev.id] ?? 0;
      if (v == 0) continue;
      requested += v;
      lines.add(BreakdownLine(LineKind.deviation, dev.id, dev.labelDe, v));
    }
    final applied = requested.clamp(-width.downCents, width.upCents);
    final withDeviations = shownPerM2(perM2 + applied);

    return MietspiegelResult(
      areaHundredths: area,
      lines: List.unmodifiable(lines),
      operatingCostsCents: operating,
      basePriceCents: base,
      surchargesCents: surcharges,
      deductionsCents: deductions,
      averageCents: average,
      rangeLowCents: low,
      rangeHighCents: high,
      isCentral: central,
      deviationsRequestedCents: requested,
      deviationsAppliedCents: applied,
      withDeviationsCents: withDeviations,
      averageMonthlyCents: monthly(perM2),
      rangeLowMonthlyCents: monthly(perM2 - width.downCents),
      rangeHighMonthlyCents: monthly(perM2 + width.upCents),
      withDeviationsMonthlyCents: monthly(perM2 + applied),
    );
  }
}
