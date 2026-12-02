import 'package:flutter/foundation.dart';
import 'package:mietspiegel_engine/mietspiegel_engine.dart';

import 'format.dart';

/// Everything the user has answered so far. Unanswered questions are null, so
/// the questionnaire can tell "Nein" apart from "not answered yet", like the
/// official calculator does.
class Answers extends ChangeNotifier {
  Answers(this.data);

  final MietspiegelData data;

  String areaText = '';
  int? periodId;

  /// Single-choice groups: group id -> option id. For `gebaeudetyp` the
  /// value [noBuildingType] means "Anderer Gebäudetyp".
  final Map<String, String?> single = {};
  static const noBuildingType = '';

  /// Ja/Nein questions, keyed by option id (or flag id).
  final Map<String, bool?> yesNo = {};

  /// Multi-choice steps: chosen option ids, or empty with [multiNone] set.
  final Map<String, Set<String>> multi = {};
  final Set<String> multiNone = {};

  /// Betriebskosten: null = not answered, true = Nettomiete.
  bool? netRent;
  final Set<String> includedCosts = {};

  /// Table 5 deviations as typed (German decimal), keyed by deviation id.
  final Map<String, String> deviationText = {};

  double? get area => parseGermanDecimal(areaText);

  bool get hasKitchenBasics => yesNo['kuechengrundausstattung'] == true;

  Set<String> get flags => {if (hasKitchenBasics) 'kuechengrundausstattung'};

  /// Whether option [id] may be chosen with the current answers.
  bool allowed(String id) {
    final req = data.option(id)?.requires;
    return req == null || req.isSatisfied(periodId: periodId, flags: flags);
  }

  void update(void Function() change) {
    change();
    _dropInvalid();
    notifyListeners();
  }

  /// After the build year or the kitchen basics change, choices that no
  /// longer apply are removed, so the flat never holds a "Konflikt".
  void _dropInvalid() {
    single.updateAll((group, id) =>
        id != null && id != noBuildingType && !allowed(id) ? null : id);
    for (final entry in yesNo.entries.toList()) {
      if (entry.value == true && data.option(entry.key) != null && !allowed(entry.key)) {
        yesNo[entry.key] = false;
      }
    }
    for (final set in multi.values) {
      set.removeWhere((id) => !allowed(id));
    }
    for (final dev in data.deviations) {
      final req = dev.requires;
      if (req != null && !req.isSatisfied(periodId: periodId)) {
        deviationText.remove(dev.id);
      }
    }
  }

  void reset() {
    areaText = '';
    periodId = null;
    single.clear();
    yesNo.clear();
    multi.clear();
    multiNone.clear();
    netRent = null;
    includedCosts.clear();
    deviationText.clear();
    notifyListeners();
  }

  static const _jsonVersion = 1;

  Map<String, Object?> toJson() => {
        'version': _jsonVersion,
        'edition': data.id,
        'area': areaText,
        'period': periodId,
        'single': single,
        'yesNo': yesNo,
        'multi': {for (final e in multi.entries) e.key: e.value.toList()},
        'multiNone': multiNone.toList(),
        'netRent': netRent,
        'costs': includedCosts.toList(),
        'deviations': deviationText,
      };

  /// Replaces all answers with those from [toJson]. Throws a [FormatException]
  /// and changes nothing if [json] doesn't fit this Mietspiegel edition.
  void loadJson(Object? json) {
    if (json is! Map<String, Object?>) throw const FormatException('Not an answer object');
    if (json['version'] != _jsonVersion) throw const FormatException('Unknown version');
    if (json['edition'] != data.id) throw const FormatException('Other Mietspiegel edition');

    T read<T>(Map<String, Object?> map, String key) {
      final v = map[key];
      if (v is! T) throw FormatException('Bad value for "$key"');
      return v;
    }

    Set<String> ids(Object? list, bool Function(String id) known) {
      if (list is! List<Object?>) throw const FormatException('Expected a list');
      return {
        for (final id in list)
          if (id is String && known(id)) id else throw FormatException('Unknown id "$id"'),
      };
    }

    bool inGroup(String id, String group) => data.option(id)?.groupId == group;
    bool multiKnown(String key, String id) => switch (key) {
          'sanitaer' => inGroup(id, 'sanitaer'),
          'elektro' => inGroup(id, 'kueche') && id != 'offene_kueche',
          _ => false,
        };

    final newArea = read<String>(json, 'area');
    final newPeriod = read<int?>(json, 'period');
    if (newPeriod != null && (newPeriod < 0 || newPeriod >= data.periods.length)) {
      throw const FormatException('Unknown construction period');
    }
    final newSingle = <String, String?>{};
    for (final MapEntry(:key, :value) in read<Map<String, Object?>>(json, 'single').entries) {
      final ok = value == null ||
          value is String &&
              (inGroup(value, key) || key == 'gebaeudetyp' && value == noBuildingType);
      if (!ok) throw FormatException('Unknown id "$value"');
      newSingle[key] = value as String?;
    }
    final newYesNo = <String, bool?>{};
    final yesNoJson = read<Map<String, Object?>>(json, 'yesNo');
    for (final key in yesNoJson.keys) {
      if (data.option(key) == null && key != 'kuechengrundausstattung') {
        throw FormatException('Unknown id "$key"');
      }
      newYesNo[key] = read<bool?>(yesNoJson, key);
    }
    final newMulti = {
      for (final MapEntry(:key, :value) in read<Map<String, Object?>>(json, 'multi').entries)
        key: ids(value, (id) => multiKnown(key, id)),
    };
    final newMultiNone =
        ids(json['multiNone'], (id) => id == 'sanitaer' || id == 'elektro');
    final newNetRent = read<bool?>(json, 'netRent');
    final newCosts = ids(json['costs'], (id) => data.operatingCosts.any((c) => c.id == id));
    final newDeviations = <String, String>{};
    final deviationsJson = read<Map<String, Object?>>(json, 'deviations');
    for (final key in deviationsJson.keys) {
      if (!data.deviations.any((d) => d.id == key)) throw FormatException('Unknown id "$key"');
      newDeviations[key] = read<String>(deviationsJson, key);
    }

    update(() {
      areaText = newArea;
      periodId = newPeriod;
      single
        ..clear()
        ..addAll(newSingle);
      yesNo
        ..clear()
        ..addAll(newYesNo);
      multi
        ..clear()
        ..addAll(newMulti);
      multiNone
        ..clear()
        ..addAll(newMultiNone);
      netRent = newNetRent;
      includedCosts
        ..clear()
        ..addAll(newCosts);
      deviationText
        ..clear()
        ..addAll(newDeviations);
    });
  }

  /// Parsed deviations in cents; unparsable entries are reported separately
  /// by [invalidDeviationIds].
  Map<String, int> get deviationsCents => {
        for (final e in deviationText.entries)
          if (parseGermanDecimal(e.value) case final v? when v != 0)
            e.key: eurosToCents(v),
      };

  Set<String> get invalidDeviationIds => {
        for (final e in deviationText.entries)
          if (e.value.trim().isNotEmpty && parseGermanDecimal(e.value) == null) e.key,
      };

  FlatInput toFlatInput() => FlatInput(
        areaM2: area ?? 0,
        constructionPeriodId: periodId ?? -1,
        selectedOptions: {
          for (final id in single.values)
            if (id != null && id != noBuildingType) id,
          for (final e in yesNo.entries)
            if (e.value == true && data.option(e.key) != null) e.key,
          for (final set in multi.values) ...set,
        },
        flags: flags,
        inclusiveOperatingCosts: netRent == false ? {...includedCosts} : const {},
        justifiedDeviationsCents: deviationsCents,
      );
}
