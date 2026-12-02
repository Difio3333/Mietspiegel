/// Description of a flat, as collected by the questionnaire.
library;

class FlatInput {
  const FlatInput({
    required this.areaM2,
    required this.constructionPeriodId,
    this.selectedOptions = const {},
    this.flags = const {},
    this.inclusiveOperatingCosts = const {},
    this.justifiedDeviationsCents = const {},
  });

  /// Living area in m². Up to two decimals are significant.
  final double areaM2;

  /// Id of the construction period (Baualtersklasse), see
  /// `MietspiegelData.periods` / `periodForYear`.
  final int constructionPeriodId;

  /// Ids of all chosen Table 3 options (Wohnlage, Haustyp, Fußboden, ...).
  final Set<String> selectedOptions;

  /// Preconditions that are not themselves surcharges, e.g.
  /// `kuechengrundausstattung` (sink + fitted cupboards provided by landlord).
  final Set<String> flags;

  /// Table 1: ids of operating-cost items that are included in the rent
  /// (Inklusivmiete). Leave empty for a normal net rent (Nettomiete).
  final Set<String> inclusiveOperatingCosts;

  /// Table 5: optional justified deviations, signed cents per m².
  final Map<String, int> justifiedDeviationsCents;

  FlatInput copyWith({
    double? areaM2,
    int? constructionPeriodId,
    Set<String>? selectedOptions,
    Set<String>? flags,
    Set<String>? inclusiveOperatingCosts,
    Map<String, int>? justifiedDeviationsCents,
  }) =>
      FlatInput(
        areaM2: areaM2 ?? this.areaM2,
        constructionPeriodId: constructionPeriodId ?? this.constructionPeriodId,
        selectedOptions: selectedOptions ?? this.selectedOptions,
        flags: flags ?? this.flags,
        inclusiveOperatingCosts:
            inclusiveOperatingCosts ?? this.inclusiveOperatingCosts,
        justifiedDeviationsCents:
            justifiedDeviationsCents ?? this.justifiedDeviationsCents,
      );
}
