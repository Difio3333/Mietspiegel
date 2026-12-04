import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mietcheck/src/app.dart';
import 'package:mietcheck/src/widgets/reference_gallery.dart';
import 'package:mietspiegel_engine/mietspiegel_engine.dart';

final data = MietspiegelData.fromJsonString(
    File('assets/data/mietspiegel_2025.json').readAsStringSync());

Future<void> startApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
      MietcheckApp(preloaded: AppData(data, ReferenceImages.empty())));
  await tester.tap(find.byKey(const ValueKey('start')));
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(ValueKey(key));
  expect(f, findsOneWidget, reason: 'no widget with key "$key"');
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> next(WidgetTester tester) => tapKey(tester, 'next');

/// Answers one step by tapping [keys], then "Weiter".
Future<void> step(WidgetTester tester, List<String> keys) async {
  for (final k in keys) {
    await tapKey(tester, k);
  }
  await next(tester);
}

/// Walks the whole questionnaire. Each entry is one step's taps.
Future<void> answerAll(WidgetTester tester,
    {required String area, required List<List<String>> steps}) async {
  await tester.enterText(find.byKey(const ValueKey('area-field')), area);
  await tester.pumpAndSettle();
  await next(tester);
  for (final s in steps) {
    await step(tester, s);
  }
}

void main() {
  test('app asset is an exact copy of the repository data', () {
    expect(File('assets/data/mietspiegel_2025.json').readAsStringSync(),
        File('../data/mietspiegel_2025.json').readAsStringSync(),
        reason: 'run: dart run tool/sync_assets.dart');
  });

  testWidgets('F01: Altbau, gute Lage (golden flat)', (tester) async {
    await startApp(tester);
    await answerAll(tester, area: '80,3', steps: [
      ['period-0'],
      ['opt-gut'],
      ['opt-none'], // Anderer Gebäudetyp
      ['opt-guter_altbau'],
      ['no-unvollstaendige_beheizung'],
      ['no-fussbodenheizung'],
      ['opt-none'], // keine Sanitärausstattung
      ['yes-offene_kueche'],
      ['no-kuechengrundausstattung'],
      [], // Elektrogeräte entfällt
      ['opt-guter_boden'],
      ['no-modernisierter_boden'],
      ['yes-terrasse_balkon'],
      ['no-besondere_ausstattung'],
      ['no-modernisierte_fenster'],
      [], // keine Abweichungen
      ['net-rent'],
    ]);
    expect(find.text('14,25 €/m²'), findsOneWidget);
    expect(find.text('1.144,28 € im Monat'), findsOneWidget);
    expect(find.text('11,44 €/m²'), findsOneWidget);
    expect(find.text('17,02 €/m²'), findsOneWidget);
    expect(find.text('918,63 €'), findsOneWidget);
    expect(find.text('1.366,71 €'), findsOneWidget);
  });

  testWidgets('F23: Inklusivmiete mit Kabelfernsehen (golden flat)', (tester) async {
    await startApp(tester);
    await answerAll(tester, area: '50', steps: [
      ['period-5'],
      ['opt-durchschnittlich'],
      ['opt-none'],
      ['opt-anderer_haustyp'],
      ['no-unvollstaendige_beheizung'],
      ['no-fussbodenheizung'],
      ['opt-none'],
      ['no-offene_kueche'],
      ['no-kuechengrundausstattung'],
      [],
      ['opt-weder_noch'],
      ['no-modernisierter_boden'],
      ['no-terrasse_balkon'],
      ['no-besondere_ausstattung'],
      [], // Modernisierte Fenster entfällt (Baujahr ab 1949)
      [],
      ['gross-rent', 'cost-heizung_warmwasser', 'cost-kabelfernsehen'],
    ]);
    expect(find.text('14,59 €/m²'), findsOneWidget);
    expect(find.text('729,67 € im Monat'), findsOneWidget);
    expect(find.text('589,17 €'), findsOneWidget);
    expect(find.text('868,17 €'), findsOneWidget);
  });

  testWidgets('F26: Abweichungen werden auf die Spanne begrenzt (golden flat)',
      (tester) async {
    await startApp(tester);
    await tester.enterText(find.byKey(const ValueKey('area-field')), '70');
    await tester.pumpAndSettle();
    await next(tester);
    for (final s in [
      ['period-4'],
      ['opt-durchschnittlich'],
      ['opt-none'],
      ['opt-anderer_haustyp'],
      ['no-unvollstaendige_beheizung'],
      ['no-fussbodenheizung'],
      ['opt-none'],
      ['no-offene_kueche'],
      ['no-kuechengrundausstattung'],
      <String>[],
      ['opt-guter_boden'],
      ['no-modernisierter_boden'],
      ['no-terrasse_balkon'],
      ['no-besondere_ausstattung'],
      <String>[], // Modernisierte Fenster entfällt (Baujahr ab 1949)
    ]) {
      await step(tester, s);
    }
    for (final (id, value) in [('rueckgebaeude', '0,70'), ('waermedaemmung', '0,90'), ('zusatz', '2')]) {
      final f = find.byKey(ValueKey('dev-$id'));
      await tester.ensureVisible(f);
      await tester.enterText(f, value);
      await tester.pumpAndSettle();
    }
    await next(tester);
    await step(tester, ['net-rent']);
    expect(find.text('12,99 €/m²'), findsOneWidget);
    expect(find.text('909,30 € im Monat'), findsOneWidget);
    // Official: 15,76 €/m² / 1.103,20 € with deviations (capped at +2,77).
    final withDev = find.byKey(const ValueKey('with-deviations'));
    await tester.ensureVisible(withDev);
    expect(find.descendant(of: withDev, matching: find.text('15,76 €/m²')), findsOneWidget);
    expect(find.descendant(of: withDev, matching: find.text('1.103,20 €')), findsOneWidget);
    expect(find.textContaining('begrenzt'), findsOneWidget);

    // "Zurück zum Start" clears the answers and shows the start page again.
    final restart = find.byKey(const ValueKey('restart'));
    await tester.scrollUntilVisible(restart, 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(restart);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('open-pdf')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('start')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Schritt 1 von'), findsOneWidget);
    expect(find.byKey(const ValueKey('next')).evaluate().single.widget,
        isA<FilledButton>().having((b) => b.onPressed, 'onPressed', isNull));
  });

  Future<void> openSummary(WidgetTester tester) async {
    final button = find.byKey(const ValueKey('show-summary'));
    await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  void expectIn(String key, List<String> texts) {
    for (final t in texts) {
      expect(find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(t)),
          findsWidgets, reason: '"$t" in $key');
    }
  }

  testWidgets('summary page matches the official Details printout', (tester) async {
    await startApp(tester);
    await answerAll(tester, area: '80', steps: [
      ['period-0'],
      ['opt-zentral_durchschnittlich'],
      ['opt-wohnblock'],
      ['opt-guter_altbau'],
      ['yes-unvollstaendige_beheizung'],
      ['no-fussbodenheizung'],
      ['opt-bodengleiche_dusche'],
      ['no-offene_kueche'],
      ['yes-kuechengrundausstattung'],
      ['opt-geschirrspueler'],
      ['opt-weder_noch'],
      ['no-modernisierter_boden'],
      ['yes-terrasse_balkon'],
      ['no-besondere_ausstattung'],
      ['no-modernisierte_fenster'],
      [],
      ['net-rent'],
    ]);
    await openSummary(tester);
    expectIn('summary-wohnflaeche', ['80 m²']);
    expectIn('summary-baujahr', [data.periods[0].label]);
    expectIn('summary-wohnlage', ['Zentrale durchschnittliche Lage', '0,80', '64,00']);
    expectIn('summary-gebaeudetyp', ['Wohnblock', '-1,13', '-90,40']);
    expectIn('summary-haustyp', ['Guter Altbau', '0,36', '28,80']);
    expectIn('summary-unvollstaendige_beheizung', ['Ja', '-2,21', '-176,80']);
    expectIn('summary-fussbodenheizung', ['Nein', '0,00']);
    expectIn('summary-sanitaerbereich', ['Separate bodengleiche Dusche', '0,62', '49,60']);
    expectIn('summary-offene_kueche', ['Anderer Küchentyp', '0,00']);
    expectIn('summary-kuechengrundausstattung', ['Ja']);
    expectIn('summary-elektrogeraete', ['Geschirrspülmaschine', '0,53', '42,40']);
    expectIn('summary-fussboden', ['0,00']);
    expectIn('summary-terrasse_balkon', ['Ja', '0,55', '44,00']);
    expectIn('sum-surcharges', ['2,86', '228,80']);
    expectIn('sum-deductions', ['-3,34', '-267,20']);
    expectIn('sum-deviations', ['0,00']);
    expect(find.text('Nettomiete (ohne Betriebskosten)'), findsOneWidget);
  });

  testWidgets('summary page: none-answers, skipped steps and included costs', (tester) async {
    await startApp(tester);
    await answerAll(tester, area: '50', steps: [
      ['period-5'],
      ['opt-durchschnittlich'],
      ['opt-none'],
      ['opt-anderer_haustyp'],
      ['no-unvollstaendige_beheizung'],
      ['no-fussbodenheizung'],
      ['opt-handtuchheizkoerper', 'opt-bodengleiche_dusche'],
      ['no-offene_kueche'],
      ['no-kuechengrundausstattung'],
      [],
      ['opt-weder_noch'],
      ['no-modernisierter_boden'],
      ['no-terrasse_balkon'],
      ['no-besondere_ausstattung'],
      [],
      [],
      ['gross-rent', 'cost-heizung_warmwasser', 'cost-kabelfernsehen'],
    ]);
    await openSummary(tester);
    expectIn('summary-gebaeudetyp', ['Anderer Gebäudetyp', '0,00']);
    expectIn('summary-elektrogeraete', ['Entfällt', '0,00']);
    expectIn('summary-modernisierte_fenster', ['Nein', '0,00']);
    expectIn('summary-sanitaerbereich', [
      'Handtuchheizkörper (nicht mit Strom betrieben)',
      'Separate bodengleiche Dusche',
      '31,00',
    ]);
    expectIn('sum-surcharges', ['1,24', '62,00']);
    expect(find.text('1,60'), findsOneWidget);
    expect(find.text('80,00'), findsOneWidget);
    expect(find.text('0,16'), findsOneWidget); // 8,17 € / 50 m²
    expect(find.text('8,17'), findsOneWidget);
  });

  testWidgets('tapping a summary row edits that answer and returns to the result',
      (tester) async {
    await startApp(tester);
    await answerAll(tester, area: '80,3', steps: [
      ['period-0'],
      ['opt-gut'],
      ['opt-none'],
      ['opt-guter_altbau'],
      ['no-unvollstaendige_beheizung'],
      ['no-fussbodenheizung'],
      ['opt-none'],
      ['yes-offene_kueche'],
      ['no-kuechengrundausstattung'],
      [],
      ['opt-guter_boden'],
      ['no-modernisierter_boden'],
      ['yes-terrasse_balkon'],
      ['no-besondere_ausstattung'],
      ['no-modernisierte_fenster'],
      [],
      ['net-rent'],
    ]);
    expect(find.text('14,25 €/m²'), findsOneWidget);

    // One answer: straight back to the result, 1,37 €/m² lower.
    await openSummary(tester);
    await tapKey(tester, 'summary-fussboden');
    expect(find.text('Zum Ergebnis'), findsOneWidget);
    await step(tester, ['opt-weder_noch']);
    expect(find.text('12,88 €/m²'), findsOneWidget);

    // A new build year rules out the Altbau type: that is asked again first.
    await openSummary(tester);
    await tapKey(tester, 'summary-baujahr');
    await tapKey(tester, 'period-5');
    expect(find.text('Zum Ergebnis'), findsNothing);
    await next(tester);
    expect(find.textContaining('Haustyp'), findsWidgets);
    await tapKey(tester, 'opt-anderer_haustyp');
    expect(find.text('Zum Ergebnis'), findsOneWidget);
    await next(tester);
    expect(find.byKey(const ValueKey('result-per-m2')), findsOneWidget);

    // The sections below the table can be tapped too.
    await openSummary(tester);
    await tapKey(tester, 'summary-betriebskosten');
    expect(find.byKey(const ValueKey('net-rent')), findsOneWidget);
    await next(tester);
    await openSummary(tester);
    await tapKey(tester, 'summary-abweichungen');
    expect(find.byKey(const ValueKey('dev-zusatz')), findsOneWidget);
  });

  testWidgets('build-year rules disable options and skip steps', (tester) async {
    await startApp(tester);
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('next'))).onPressed, isNull,
        reason: 'Weiter is disabled until the area is valid');
    await tester.enterText(find.byKey(const ValueKey('area-field')), '161');
    await tester.pumpAndSettle();
    expect(find.textContaining('nur für 20 bis 160'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('area-field')), '60');
    await tester.pumpAndSettle();
    await next(tester);

    // Typing a year picks the class; 2024 has none.
    await tester.enterText(find.byKey(const ValueKey('year-field')), '2024');
    await tester.pumpAndSettle();
    expect(find.textContaining('keine Baualtersklasse'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('year-field')), '2005');
    await tester.pumpAndSettle();
    await next(tester); // period 1999-2008 selected

    await step(tester, ['opt-gut']);
    // Hochhaus is only for 1949-1998.
    expect(find.text('Nur für Baujahr 1949–1998'), findsOneWidget);
    await step(tester, ['opt-none']);
    // Altbau types are disabled; tapping one changes nothing.
    expect(find.text('Nur für Baujahr vor 1949'), findsNWidgets(3));
    await tester.tap(find.byKey(const ValueKey('opt-guter_altbau')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('next'))).onPressed, isNull);
    await step(tester, ['opt-anderer_haustyp']);
    await step(tester, ['no-unvollstaendige_beheizung']);
    // Fußbodenheizung (before 1999) does not apply: info instead of a question.
    expect(find.textContaining('mit „Nein“ bewertet'), findsOneWidget);
  });
}
