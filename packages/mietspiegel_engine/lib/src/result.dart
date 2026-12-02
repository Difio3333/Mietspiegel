/// Calculation result with a full line-by-line breakdown (Tabellen 6a/6b/7).
library;

enum LineKind { operatingCost, basePrice, surcharge, deduction, deviation }

class BreakdownLine {
  const BreakdownLine(this.kind, this.id, this.labelDe, this.amountCents);

  final LineKind kind;
  final String id;
  final String labelDe;

  /// Signed cents per m² and month.
  final int amountCents;
}

class MietspiegelResult {
  const MietspiegelResult({
    required this.areaHundredths,
    required this.lines,
    required this.operatingCostsCents,
    required this.basePriceCents,
    required this.surchargesCents,
    required this.deductionsCents,
    required this.averageCents,
    required this.rangeLowCents,
    required this.rangeHighCents,
    required this.isCentral,
    required this.deviationsRequestedCents,
    required this.deviationsAppliedCents,
    required this.withDeviationsCents,
    required this.averageMonthlyCents,
    required this.rangeLowMonthlyCents,
    required this.rangeHighMonthlyCents,
    required this.withDeviationsMonthlyCents,
  });

  final int areaHundredths;
  final List<BreakdownLine> lines;

  // Per m² and month (Tabelle 6a).
  final int operatingCostsCents;
  final int basePriceCents;

  /// Sum of all positive Table 3 amounts.
  final int surchargesCents;

  /// Sum of all negative Table 3 amounts, as a positive number (as printed).
  final int deductionsCents;

  /// Durchschnittliche ortsübliche Miete per m².
  final int averageCents;

  // Tabelle 6b.
  final int rangeLowCents;
  final int rangeHighCents;
  final bool isCentral;

  // Tabelle 5/7.
  final int deviationsRequestedCents;

  /// Requested deviations, clamped so the result stays inside the range.
  final int deviationsAppliedCents;
  final int withDeviationsCents;
  bool get deviationsClamped =>
      deviationsAppliedCents != deviationsRequestedCents;

  // Per month for the whole flat.
  final int averageMonthlyCents;
  final int rangeLowMonthlyCents;
  final int rangeHighMonthlyCents;
  final int withDeviationsMonthlyCents;
}
