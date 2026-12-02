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
