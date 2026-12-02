import 'package:mietspiegel_engine/mietspiegel_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final d = muenchen2025;

  test('base table covers 20-160 m² contiguously with 11 periods', () {
    expect(d.periods, hasLength(11));
    expect(d.baseRows.first.fromM2, 20);
    expect(d.baseRows.last.toM2, 160);
    for (var i = 1; i < d.baseRows.length; i++) {
      expect(d.baseRows[i].fromM2, d.baseRows[i - 1].toM2 + 1);
    }
    for (final r in d.baseRows) {
      expect(r.pricesCents, hasLength(11));
    }
  });

  // Spot checks typed directly from the brochure (Tabelle 2, pp. 10-11) to
  // catch transcription or parsing errors.
  test('base table spot values match brochure', () {
    int price(int m2, int period) => d.baseRows
        .firstWhere((r) => m2 >= r.fromM2 && m2 <= r.toM2)
        .pricesCents[period];
    expect(price(20, 0), 1936);
    expect(price(22, 10), 2361);
    expect(price(81, 0), 1099);
    expect(price(100, 2), 998);
    expect(price(114, 2), 979);
    expect(price(160, 0), 1091);
    expect(price(160, 10), 1516);
  });

  // Tabelle 3 (pp. 14-18), checked against the rendered pages.
  test('Table 3 amounts match brochure', () {
    const expected = {
      'durchschnittlich': 0, 'gut': 43, 'beste': 210,
      'zentral_durchschnittlich': 80, 'zentral_gut': 229, 'zentral_beste': 270,
      'hochhaus': -96, 'wohnblock': -113,
      'sehr_einfacher_altbau': -258, 'einfacher_altbau': -121,
      'guter_altbau': 36, 'einfacher_nachkriegsbau': -114, 'anderer_haustyp': 0,
      'unvollstaendige_beheizung': -221, 'fussbodenheizung': 100,
      'bad_zusatzausstattung': 62, 'handtuchheizkoerper': 62,
      'bodengleiche_dusche': 62, 'grosses_oder_zweites_bad': 62,
      'modernisiertes_bad': 62,
      'offene_kueche': 55, 'kochfeld': 53, 'kuehlschrank': 53,
      'geschirrspueler': 53,
      'ohne_belag': -154, 'einfacher_boden': -112, 'guter_boden': 137,
      'weder_noch': 0, 'modernisierter_boden': 186,
      'terrasse_balkon': 55, 'besondere_ausstattung': 77,
      'modernisierte_fenster': 210,
    };
    final actual = {
      for (final g in d.groups)
        for (final o in g.options) o.id: o.amountCents
    };
    expect(actual, expected);
  });

  test('Table 4 ranges match brochure', () {
    expect(d.nonCentralRange.downCents, 281);
    expect(d.nonCentralRange.upCents, 277);
    expect(d.centralRange.downCents, 371);
    expect(d.centralRange.upCents, 380);
  });

  test('Requirement.isSatisfied', () {
    final altbau = d.option('guter_altbau')!.requires!;
    expect(altbau.isSatisfied(periodId: 0), isTrue);
    expect(altbau.isSatisfied(periodId: 3), isFalse);
    expect(altbau.isSatisfied(), isTrue, reason: 'period not answered yet');
    final hob = d.option('kochfeld')!.requires!;
    expect(hob.isSatisfied(periodId: 5), isFalse);
    expect(hob.isSatisfied(periodId: 5, flags: {'kuechengrundausstattung'}), isTrue);
  });

  test('periodForYear', () {
    expect(d.periodForYear(1900)!.label, 'bis 1918');
    expect(d.periodForYear(1918)!.id, 0);
    expect(d.periodForYear(1919)!.id, 1);
    expect(d.periodForYear(1948)!.id, 2);
    expect(d.periodForYear(1949)!.id, 3);
    expect(d.periodForYear(2023)!.id, 10);
    expect(d.periodForYear(2024), isNull,
        reason: 'Mietspiegel 2025 has no class for buildings after 2023');
  });

  test('rejects malformed data', () {
    expect(
        () => MietspiegelData.fromJsonString(
            '{"id":"x","title":"x","scope":{"area_min_m2":20,"area_max_m2":160},'
            '"base_price":{"construction_periods":[{"id":0,"label":"a","to":1}],'
            '"rows":[{"from":20,"to":22,"prices":[1,2]}]},'
            '"adjustments":[],"operating_costs":{"items":[]},'
            '"range":{"non_central":{"down":1,"up":1},"central":{"down":1,"up":1}},'
            '"justified_deviations":[]}'),
        throwsFormatException);
  });
}
