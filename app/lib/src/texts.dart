/// German UI texts. Definitions are short paraphrases of the Mietspiegel 2025
/// brochure (Tabelle 3/5); the brochure stays the authoritative source.
library;

const officialCalculatorUrl = 'https://2025.mietspiegel-muenchen.de/berechnung.html';
const wohnlagenkarteUrl = 'https://geoportal-karten-2025.muenchen.de/mietspiegel_wohnlage/';
const brochureUrl =
    'https://2025.mietspiegel-muenchen.de/broschueren/Mietspiegel_2025_Broschuere.pdf';

const disclaimer =
    'Nur zur Information, nicht rechtsverbindlich. Die offizielle Berechnung '
    'finden Sie unter mietspiegel-muenchen.de.';

/// Option labels as the official calculator shows them.
const optionLabels = <String, String>{
  'durchschnittlich': 'Durchschnittliche Lage',
  'gut': 'Gute Lage',
  'beste': 'Beste Lage',
  'zentral_durchschnittlich': 'Zentrale durchschnittliche Lage',
  'zentral_gut': 'Zentrale gute Lage',
  'zentral_beste': 'Zentrale beste Lage',
  'hochhaus': 'Hochhaus oder höheres Gebäude',
  'wohnblock': 'Wohnblock',
  'sehr_einfacher_altbau': 'Sehr einfacher Altbau',
  'einfacher_altbau': 'Einfacher Altbau',
  'guter_altbau': 'Guter Altbau',
  'einfacher_nachkriegsbau': 'Einfacher Nachkriegsbau',
  'anderer_haustyp': 'Anderer Haustyp',
  'bad_zusatzausstattung': 'Besondere Zusatzausstattung im Bad',
  'handtuchheizkoerper': 'Handtuchheizkörper (nicht mit Strom betrieben)',
  'bodengleiche_dusche': 'Separate bodengleiche Dusche',
  'grosses_oder_zweites_bad': 'Bad mindestens 6 m² und/oder zweites Bad',
  'modernisiertes_bad': 'Modernisiertes Bad',
  'kochfeld': 'Glaskeramik-Kochmulde (Ceranfeld) oder Induktionskochfeld',
  'kuehlschrank': 'Kühlschrank oder Kühl-/Gefrierkombination',
  'geschirrspueler': 'Geschirrspülmaschine',
  'ohne_belag': 'Ohne Fußbodenbelag',
  'einfacher_boden': 'Einfacher Boden',
  'guter_boden': 'Guter Boden',
  'weder_noch': 'Weder „ohne Belag“ noch „einfach“ noch „gut“',
};

/// Approximate colours of the Wohnlagenkarte, as ARGB, for a small swatch.
const wohnlageColors = <String, int>{
  'durchschnittlich': 0xFF9CCFEA, // hellblau
  'gut': 0xFFF5D94A, // gelb
  'beste': 0xFFF2A3A3, // hellrot
  'zentral_durchschnittlich': 0xFF1F4E9C, // dunkelblau
  'zentral_gut': 0xFFF0962E, // orange
  'zentral_beste': 0xFF9E1B1B, // dunkelrot
};

/// One-paragraph explanations shown under an option.
const optionHelp = <String, String>{
  'durchschnittlich': 'Im Stadtplan hellblau. Weder besonders gut noch besonders schlecht.',
  'gut': 'Im Stadtplan gelb. Gefragte Innenstadtrandlagen, größere Neubaugebiete, '
      'ruhige Gegenden mit Gartenstadtcharakter.',
  'beste': 'Im Stadtplan hellrot. Besonders imageträchtige Lagen und traditionelle Villengegenden.',
  'zentral_durchschnittlich': 'Im Stadtplan dunkelblau.',
  'zentral_gut': 'Im Stadtplan orange. Zum Beispiel gewachsene, gefragte innenstadtnahe Viertel.',
  'zentral_beste': 'Im Stadtplan dunkelrot.',
  'hochhaus': 'Fertiggestellt 1949–1998, mindestens sechs Stockwerke über dem '
      'Erdgeschoss (ein teilweise ausgebauter Dachboden zählt mit).',
  'wohnblock': 'Ohne Aufzug, höchstens fünf Stockwerke über dem Erdgeschoss, mit '
      'größerer Grün- oder Gartenfläche (nicht nur ein schmaler Streifen). Freistehend '
      'mit mehr als zwei Hausnummern, oder angebaut mit mehr als fünf Wohnungen im Haus.',
  'sehr_einfacher_altbau': 'Baujahr vor 1949, Dachboden nicht oder nur teilweise ausgebaut, '
      'und keines der Altbau-Merkmale (Stuck, Raumhöhe über 2,90 m, größter Raum über 20 m²).',
  'einfacher_altbau': 'Baujahr vor 1949, und entweder: Dachboden nicht/teilweise ausgebaut '
      'mit mindestens einem Altbau-Merkmal – oder: Dachboden voll ausgebaut bzw. keiner '
      'vorhanden, ohne Altbau-Merkmal.',
  'guter_altbau': 'Baujahr vor 1949, Dachboden voll ausgebaut oder keiner vorhanden, und '
      'mindestens ein Altbau-Merkmal (Stuck, Raumhöhe über 2,90 m, größter Raum über 20 m²).',
  'einfacher_nachkriegsbau': 'Baujahr 1949–1977, Dachboden vorhanden, aber nicht oder nur '
      'teilweise zu Wohnzwecken ausgebaut.',
  'anderer_haustyp': 'Baujahr ab 1949, wenn „Einfacher Nachkriegsbau“ nicht zutrifft.',
  'bad_zusatzausstattung': 'Badewanne und zusätzlich separate Dusche, dazu ein zweites '
      'Waschbecken (oder Doppelwaschbecken) und/oder ein Bidet.',
  'grosses_oder_zweites_bad': 'Ein zweites Bad zählt, wenn es ein abgeschlossener Raum mit '
      'Badewanne oder Dusche ist.',
  'modernisiertes_bad': 'Baujahr vor 1999; das Bad wurde 2019 oder später erneuert, '
      'mindestens Wanne/Dusche sowie Wand- und Bodenbeläge.',
  'ohne_belag': 'Mindestens ein Wohnraum hat keinen vom Vermieter gestellten Bodenbelag.',
  'einfacher_boden': 'Alle Wohnräume haben einen Belag vom Vermieter, in mehr als der Hälfte '
      'davon Teppich oder PVC/Vinyl.',
  'guter_boden': 'Jeder Wohnraum hat Parkett, Laminat, hochwertige Holzdielen, Naturstein '
      'oder Fliesen vom Vermieter.',
  'weder_noch': 'Keine der drei anderen Beschreibungen passt.',
};

/// Explanations for the Ja/Nein questions, keyed by option or flag id.
const yesNoHelp = <String, String>{
  'unvollstaendige_beheizung': 'Mindestens ein Wohnraum hat keine vom Vermieter gestellte '
      'Heizmöglichkeit. Bad, WC, Flur und Küche zählen nicht; bei mehr als vier Wohnräumen '
      'nur die vier größten.',
  'fussbodenheizung': 'Gilt nur für Gebäude mit Baujahr vor 1999.',
  'offene_kueche': 'Eine zum Ess-/Wohnraum offene Küche, die optisch und funktional '
      'erkennbar abgegrenzt ist. Eine Kochnische im Wohnraum zählt nicht.',
  'kuechengrundausstattung': 'Der Vermieter stellt eine Spülmöglichkeit und Einbauschränke '
      '(auch als Kücheninsel/Küchenblock). Nur dann zählen Elektrogeräte.',
  'modernisierter_boden': 'Baujahr vor 2019; in allen Wohnräumen wurde der Bodenbelag 2019 '
      'oder später vom Vermieter erneuert. Die Art des Belags spielt keine Rolle.',
  'terrasse_balkon': 'Baujahr vor 1999; mindestens eine Terrasse, Dachterrasse, ein Balkon '
      'oder eine Loggia mit jeweils mindestens 1 m².',
  'besondere_ausstattung': 'Mindestens ein elektrischer Rollladen bzw. eine elektrische '
      'Jalousie, oder eine Videogegensprechanlage – vom Vermieter gestellt.',
  'modernisierte_fenster': 'Baujahr vor 1949; alle Fenster 1995 oder später eingebaut und '
      'mindestens die Hälfte 2019 oder später vom Vermieter erneuert.',
};

const deviationHelp = <String, String>{
  'warmwasser': 'Warmwasser in Küche und Bad auf unterschiedliche Art (z. B. Boiler und '
      'Zentralheizung), oder nur in einem der beiden Räume.',
  'rueckgebaeude': 'Eigenständiges Gebäude mit eigenem Eingang, erschlossen über das '
      'Hauptgebäude. Nur Baujahr ab 1949.',
  'waermedaemmung': 'Seit 2019 wurden einzelne oder alle Außenwände gedämmt. Nur Baujahr 1949–1998.',
  'fassade_besonders': 'Zum Beispiel Stilfassade. Nur Baujahr vor 1949.',
  'fassade_nicht_besonders': 'Nur Baujahr vor 1949.',
  'zusatz': 'Wenn die Wohnung deutlich vom Standard der Zu- und Abschläge abweicht. '
      'Höchstens bis zur Höhe der entsprechenden Beträge.',
};
