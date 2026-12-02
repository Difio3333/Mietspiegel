import 'package:mietspiegel_engine/mietspiegel_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('calculation (hand-computed from the brochure)', () {
    test('Altbau, good location, non-central', () {
      // 80.3 m² -> row 81-82; bis 1918 -> 10,99
      // + gut 0,43 + guter Altbau 0,36 + guter Boden 1,37
      // + Balkon 0,55 + offene Küche 0,55 = 14,25
      final r = calc2025.calculate(const FlatInput(
        areaM2: 80.3,
        constructionPeriodId: 0,
        selectedOptions: {
          'gut', 'guter_altbau', 'guter_boden', 'terrasse_balkon', 'offene_kueche'
        },
      ));
      expect(r.basePriceCents, 1099);
      expect(r.surchargesCents, 326);
      expect(r.deductionsCents, 0);
      expect(r.averageCents, 1425);
      expect(r.isCentral, isFalse);
      expect(r.rangeLowCents, 1144); // 14,25 - 2,81
      expect(r.rangeHighCents, 1702); // 14,25 + 2,77
      expect(r.averageMonthlyCents, 114428); // 14,25 * 80,3 = 1144,275 -> half-up
      expect(r.rangeLowMonthlyCents, 91863); // 11,44 * 80,3 = 918,632
      expect(r.rangeHighMonthlyCents, 136671); // 17,02 * 80,3 = 1366,706
    });

    test('post-war, central location, deductions', () {
      // 55 m² -> row 55-56; 1949-1966 -> 12,22
      // + zentral gut 2,29 - Wohnblock 1,13 - einfacher Boden 1,12
      // - unvollständige Beheizung 2,21 = 10,05
      final r = calc2025.calculate(const FlatInput(
        areaM2: 55,
        constructionPeriodId: 3,
        selectedOptions: {
          'zentral_gut', 'anderer_haustyp', 'wohnblock', 'einfacher_boden',
          'unvollstaendige_beheizung'
        },
      ));
      expect(r.basePriceCents, 1222);
      expect(r.surchargesCents, 229);
      expect(r.deductionsCents, 446);
      expect(r.averageCents, 1005);
      expect(r.isCentral, isTrue);
      expect(r.rangeLowCents, 634); // 10,05 - 3,71
      expect(r.rangeHighCents, 1385); // 10,05 + 3,80
      expect(r.averageMonthlyCents, 55275);
    });

    test('kitchen appliances need the basic kitchen flag', () {
      final input = neutralFlat(extra: {'kochfeld', 'kuehlschrank', 'geschirrspueler'});
      expect(
          calc2025.validate(input).map((i) => i.code),
          everyElement(IssueCode.missingPrecondition));
      final r = calc2025.calculate(
          input.copyWith(flags: {'kuechengrundausstattung'}));
      expect(r.surchargesCents, 159);
    });

    test('all five sanitary surcharges stack', () {
      final r = calc2025.calculate(neutralFlat(period: 4, extra: {
        'bad_zusatzausstattung', 'handtuchheizkoerper', 'bodengleiche_dusche',
        'grosses_oder_zweites_bad', 'modernisiertes_bad'
      }));
      expect(r.surchargesCents, 5 * 62);
    });
  });

  group('area lookup', () {
    int baseFor(double area) =>
        calc2025.calculate(neutralFlat(area: area, period: 0)).basePriceCents;

    test('intermediate values round up to the next category', () {
      expect(baseFor(80.3), 1099); // 81-82
      expect(baseFor(80.0), 1107); // 79-80
      expect(baseFor(22.01), 1857); // 23-24
    });

    test('scope edges', () {
      expect(baseFor(20), 1936);
      expect(baseFor(160), 1091);
      for (final a in [19.99, 160.01, 0.0, 250.0]) {
        expect(
            calc2025.validate(neutralFlat(area: a)).map((i) => i.code),
            contains(IssueCode.areaOutOfScope),
            reason: '$a m²');
      }
    });
  });

  group('validation', () {
    List<IssueCode> codes(FlatInput i) =>
        calc2025.validate(i).map((e) => e.code).toList();

    test('neutral flat is valid', () {
      expect(calc2025.validate(neutralFlat()), isEmpty);
    });

    test('required groups must be answered', () {
      final issues = calc2025.validate(
          const FlatInput(areaM2: 60, constructionPeriodId: 5));
      expect(issues.where((i) => i.code == IssueCode.missingChoice)
          .map((i) => i.subject),
          unorderedEquals(['wohnlage', 'haustyp', 'fussboden']));
    });

    test('single-choice groups reject several answers', () {
      expect(codes(neutralFlat(extra: {'gut'})), [IssueCode.tooManyChoices]);
      expect(codes(neutralFlat(period: 4, extra: {'hochhaus', 'wohnblock'})),
          [IssueCode.tooManyChoices]);
    });

    test('construction-period rules', () {
      // Altbau types only before 1949.
      final altbauIn1980 = neutralFlat(period: 5)
          .copyWith(selectedOptions: {'durchschnittlich', 'guter_altbau', 'weder_noch'});
      expect(codes(altbauIn1980), [IssueCode.periodNotAllowed]);
      // Floor heating only before 1999.
      expect(codes(neutralFlat(period: 7, extra: {'fussbodenheizung'})),
          [IssueCode.periodNotAllowed]);
      // Modernised floor only before 2019.
      expect(codes(neutralFlat(period: 9, extra: {'modernisierter_boden'})),
          [IssueCode.periodNotAllowed]);
      expect(codes(neutralFlat(period: 8, extra: {'modernisierter_boden'})), isEmpty);
      // Modernised windows only before 1949.
      expect(codes(neutralFlat(period: 3, extra: {'modernisierte_fenster'})),
          [IssueCode.periodNotAllowed]);
      // Einfacher Nachkriegsbau only 1949-1977.
      final nachkrieg = neutralFlat(period: 5).copyWith(selectedOptions: {
        'durchschnittlich', 'einfacher_nachkriegsbau', 'weder_noch'
      });
      expect(codes(nachkrieg), [IssueCode.periodNotAllowed]);
      expect(codes(nachkrieg.copyWith(constructionPeriodId: 4)), isEmpty);
    });

    test('unknown ids and periods', () {
      expect(codes(neutralFlat(extra: {'aufzug'})), [IssueCode.unknownId]);
      expect(codes(neutralFlat().copyWith(constructionPeriodId: 11)),
          contains(IssueCode.unknownPeriod));
    });

    test('calculate throws with all issues', () {
      expect(
          () => calc2025.calculate(
              const FlatInput(areaM2: 10, constructionPeriodId: 0)),
          throwsA(isA<MietspiegelValidationException>()
              .having((e) => e.issues.length, 'issue count', 4)));
    });
  });

  group('operating costs (Inklusivmiete)', () {
    test('per-m² and per-flat items', () {
      // Heizung 1,60 + Kabel 8,17 € / 50 m² = 0,1634 -> 0,16
      final r = calc2025.calculate(neutralFlat(area: 50).copyWith(
          inclusiveOperatingCosts: {'heizung_warmwasser', 'kabelfernsehen'}));
      expect(r.operatingCostsCents, 176);
      expect(r.averageCents, r.basePriceCents + 176);
      // Per-flat amounts are added to the monthly rent exactly, not via the
      // rounded €/m² (confirmed by golden flat F23):
      // (12,83 + 1,60) * 50 + 8,17 = 729,67, not 14,59 * 50 = 729,50.
      expect(r.averageMonthlyCents, 72967);
    });

    test('net rent has none', () {
      expect(calc2025.calculate(neutralFlat()).operatingCostsCents, 0);
    });
  });

  group('justified deviations (Tabelle 5)', () {
    test('within limits are applied', () {
      final r = calc2025.calculate(neutralFlat(period: 4)
          .copyWith(justifiedDeviationsCents: {'waermedaemmung': 50}));
      expect(r.deviationsAppliedCents, 50);
      expect(r.withDeviationsCents, r.averageCents + 50);
    });

    test('sum is clamped to the range', () {
      final r = calc2025.calculate(neutralFlat(period: 4).copyWith(
          justifiedDeviationsCents: {
            'rueckgebaeude': 70, 'waermedaemmung': 90, 'zusatz': 200
          }));
      expect(r.deviationsRequestedCents, 360);
      expect(r.deviationsAppliedCents, 277);
      expect(r.deviationsClamped, isTrue);
      expect(r.withDeviationsCents, r.rangeHighCents);
    });

    test('limits, signs and exclusions are enforced', () {
      List<IssueCode> codes(Map<String, int> devs, {int period = 4}) => calc2025
          .validate(neutralFlat(period: period)
              .copyWith(justifiedDeviationsCents: devs))
          .map((e) => e.code)
          .toList();
      expect(codes({'waermedaemmung': 91}), [IssueCode.deviationOutOfBounds]);
      expect(codes({'warmwasser': 10}), [IssueCode.deviationOutOfBounds]);
      expect(codes({'warmwasser': -70}), isEmpty);
      expect(codes({'rueckgebaeude': 50}, period: 2), [IssueCode.periodNotAllowed]);
      expect(codes({'fassade_besonders': 40, 'fassade_nicht_besonders': -25}, period: 1),
          [IssueCode.conflictingDeviations]);
    });
  });

  test('breakdown lines add up to the average', () {
    final r = calc2025.calculate(const FlatInput(
      areaM2: 80.3,
      constructionPeriodId: 0,
      selectedOptions: {'gut', 'guter_altbau', 'guter_boden', 'unvollstaendige_beheizung'},
      inclusiveOperatingCosts: {'grundsteuer'},
    ));
    final sum = r.lines
        .where((l) => l.kind != LineKind.deviation)
        .fold<int>(0, (s, l) => s + l.amountCents);
    expect(sum, r.averageCents);
  });

  test('formatCents', () {
    expect(formatCents(114428), '1.144,28');
    expect(formatCents(5), '0,05');
    expect(formatCents(-221), '-2,21');
    expect(formatCents(123456789), '1.234.567,89');
  });
}
