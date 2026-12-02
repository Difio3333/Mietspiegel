/// Typed model of a Mietspiegel edition, parsed from `data/mietspiegel_*.json`.
library;

import 'dart:convert';

import 'money.dart';

/// How many options of an [AdjustmentGroup] may be selected.
enum SelectMode {
  exactlyOne('exactly_one'),
  atMostOne('at_most_one'),
  any('any');

  const SelectMode(this.json);
  final String json;

  static SelectMode parse(String s) => values.firstWhere((m) => m.json == s,
      orElse: () => throw FormatException('Unknown select mode "$s"'));
}

/// Eligibility condition attached to an option or deviation.
class Requirement {
  const Requirement({this.periodIn, this.flag});

  /// Allowed construction period ids, or null for "any period".
  final Set<int>? periodIn;

  /// A flag that must be set on the input (e.g. `kuechengrundausstattung`).
  final String? flag;

  /// Whether this requirement holds for a flat in construction period
  /// [periodId] (null = not answered yet, treated as satisfied) with [flags].
  bool isSatisfied({int? periodId, Set<String> flags = const {}}) {
    if (periodIn != null && periodId != null && !periodIn!.contains(periodId)) {
      return false;
    }
    if (flag != null && !flags.contains(flag)) return false;
    return true;
  }

  static Requirement? fromJson(Object? json) {
    if (json == null) return null;
    final map = json as Map<String, Object?>;
    final periods = map['period_in'] as List<Object?>?;
    return Requirement(
      periodIn: periods?.map((e) => e as int).toSet(),
      flag: map['flag'] as String?,
    );
  }
}

class ConstructionPeriod {
  const ConstructionPeriod(
      {required this.id, required this.label, this.from, required this.to});

  final int id;
  final String label;

  /// First year, or null for the open-ended "bis 1918".
  final int? from;
  final int to;

  bool containsYear(int year) => (from == null || year >= from!) && year <= to;
}

class BasePriceRow {
  const BasePriceRow(
      {required this.fromM2, required this.toM2, required this.pricesCents});

  /// Inclusive whole-m² bounds of this row, e.g. 81..82.
  final int fromM2;
  final int toM2;

  /// Base price per m² in cents, indexed by construction period id.
  final List<int> pricesCents;
}

class AdjustmentOption {
  const AdjustmentOption({
    required this.id,
    required this.labelDe,
    required this.amountCents,
    required this.groupId,
    this.central = false,
    this.requires,
  });

  final String id;
  final String labelDe;

  /// Signed amount per m²: positive = Zuschlag, negative = Abschlag.
  final int amountCents;
  final String groupId;

  /// Only meaningful for Wohnlage options: selects the central range.
  final bool central;
  final Requirement? requires;
}

class AdjustmentGroup {
  const AdjustmentGroup(
      {required this.id, required this.select, required this.options});

  final String id;
  final SelectMode select;
  final List<AdjustmentOption> options;
}

class OperatingCostItem {
  const OperatingCostItem(
      {required this.id,
      required this.labelDe,
      this.perM2Cents,
      this.perFlatCents});

  final String id;
  final String labelDe;

  /// Exactly one of these is set.
  final int? perM2Cents;
  final int? perFlatCents;
}

class RangeWidth {
  const RangeWidth({required this.downCents, required this.upCents});
  final int downCents;
  final int upCents;
}

class JustifiedDeviation {
  const JustifiedDeviation(
      {required this.id, required this.labelDe, this.maxCents, this.requires});

  final String id;
  final String labelDe;

  /// Signed limit ("bis zu"). Negative means the deviation may only lower the
  /// rent, down to this value. Null means unlimited (still clamped to range).
  final int? maxCents;
  final Requirement? requires;
}

/// One edition of the Mietspiegel, e.g. München 2025.
class MietspiegelData {
  MietspiegelData._({
    required this.id,
    required this.title,
    required this.minAreaM2,
    required this.maxAreaM2,
    required this.periods,
    required this.baseRows,
    required this.groups,
    required this.operatingCosts,
    required this.nonCentralRange,
    required this.centralRange,
    required this.deviations,
  }) : _optionsById = {
          for (final g in groups)
            for (final o in g.options) o.id: o
        };

  final String id;
  final String title;
  final int minAreaM2;
  final int maxAreaM2;
  final List<ConstructionPeriod> periods;
  final List<BasePriceRow> baseRows;
  final List<AdjustmentGroup> groups;
  final List<OperatingCostItem> operatingCosts;
  final RangeWidth nonCentralRange;
  final RangeWidth centralRange;
  final List<JustifiedDeviation> deviations;
  final Map<String, AdjustmentOption> _optionsById;

  AdjustmentOption? option(String id) => _optionsById[id];

  AdjustmentGroup group(String id) => groups.firstWhere((g) => g.id == id);

  /// The construction period for a calendar [year], or null if the edition
  /// has no class for it (e.g. buildings finished after the survey).
  ConstructionPeriod? periodForYear(int year) {
    for (final p in periods) {
      if (p.containsYear(year)) return p;
    }
    return null;
  }

  factory MietspiegelData.fromJsonString(String source) =>
      MietspiegelData.fromJson(jsonDecode(source) as Map<String, Object?>);

  factory MietspiegelData.fromJson(Map<String, Object?> json) {
    final scope = json['scope'] as Map<String, Object?>;
    final base = json['base_price'] as Map<String, Object?>;
    final periods = [
      for (final p in base['construction_periods'] as List<Object?>)
        _period(p as Map<String, Object?>)
    ];
    for (var i = 0; i < periods.length; i++) {
      if (periods[i].id != i) {
        throw const FormatException('construction_periods ids must be 0..n-1');
      }
    }

    final rows = [
      for (final r in base['rows'] as List<Object?>)
        _row(r as Map<String, Object?>, periods.length)
    ];

    final groups = [
      for (final g in json['adjustments'] as List<Object?>)
        _group(g as Map<String, Object?>)
    ];
    final seen = <String>{};
    for (final g in groups) {
      for (final o in g.options) {
        if (!seen.add(o.id)) {
          throw FormatException('Duplicate adjustment option id "${o.id}"');
        }
      }
    }

    final range = json['range'] as Map<String, Object?>;
    final costs = json['operating_costs'] as Map<String, Object?>;

    return MietspiegelData._(
      id: json['id'] as String,
      title: json['title'] as String,
      minAreaM2: scope['area_min_m2'] as int,
      maxAreaM2: scope['area_max_m2'] as int,
      periods: periods,
      baseRows: rows,
      groups: groups,
      operatingCosts: [
        for (final c in costs['items'] as List<Object?>)
          _cost(c as Map<String, Object?>)
      ],
      nonCentralRange: _range(range['non_central']),
      centralRange: _range(range['central']),
      deviations: [
        for (final d in json['justified_deviations'] as List<Object?>)
          _deviation(d as Map<String, Object?>)
      ],
    );
  }

  static ConstructionPeriod _period(Map<String, Object?> p) =>
      ConstructionPeriod(
        id: p['id'] as int,
        label: p['label'] as String,
        from: p['from'] as int?,
        to: p['to'] as int,
      );

  static BasePriceRow _row(Map<String, Object?> r, int periodCount) {
    final prices = [
      for (final v in r['prices'] as List<Object?>) eurosToCents(v as num)
    ];
    if (prices.length != periodCount) {
      throw FormatException(
          'Base row ${r['from']}-${r['to']} has ${prices.length} prices, '
          'expected $periodCount');
    }
    return BasePriceRow(
        fromM2: r['from'] as int, toM2: r['to'] as int, pricesCents: prices);
  }

  static AdjustmentGroup _group(Map<String, Object?> g) {
    final id = g['group'] as String;
    return AdjustmentGroup(
      id: id,
      select: SelectMode.parse(g['select'] as String),
      options: [
        for (final o in g['options'] as List<Object?>)
          _option(o as Map<String, Object?>, id)
      ],
    );
  }

  static AdjustmentOption _option(Map<String, Object?> o, String groupId) =>
      AdjustmentOption(
        id: o['id'] as String,
        labelDe: o['label_de'] as String,
        amountCents: eurosToCents(o['amount'] as num),
        groupId: groupId,
        central: (o['central'] as bool?) ?? false,
        requires: Requirement.fromJson(o['requires']),
      );

  static OperatingCostItem _cost(Map<String, Object?> c) {
    final perM2 = c['per_m2'] as num?;
    final perFlat = c['per_flat'] as num?;
    if ((perM2 == null) == (perFlat == null)) {
      throw FormatException(
          'Operating cost "${c['id']}" needs exactly one of per_m2/per_flat');
    }
    return OperatingCostItem(
      id: c['id'] as String,
      labelDe: c['label_de'] as String,
      perM2Cents: perM2 == null ? null : eurosToCents(perM2),
      perFlatCents: perFlat == null ? null : eurosToCents(perFlat),
    );
  }

  static RangeWidth _range(Object? json) {
    final m = json as Map<String, Object?>;
    return RangeWidth(
        downCents: eurosToCents(m['down'] as num),
        upCents: eurosToCents(m['up'] as num));
  }

  static JustifiedDeviation _deviation(Map<String, Object?> d) {
    final max = d['max'] as num?;
    return JustifiedDeviation(
      id: d['id'] as String,
      labelDe: d['label_de'] as String,
      maxCents: max == null ? null : eurosToCents(max),
      requires: Requirement.fromJson(d['requires']),
    );
  }
}
