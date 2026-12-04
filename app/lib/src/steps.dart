import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mietspiegel_engine/mietspiegel_engine.dart';
import 'package:url_launcher/url_launcher.dart';

import 'answers.dart';
import 'format.dart';
import 'texts.dart';
import 'widgets/choice_tile.dart';

/// One answer as shown on the summary page. A null amount means the answer has
/// no price of its own (e.g. Wohnfläche).
class AnswerLine {
  const AnswerLine(this.label, [this.perM2Cents, this.monthlyCents]);
  final String label;
  final int? perM2Cents;

  /// Only for amounts fixed per flat; otherwise derived from the area.
  final int? monthlyCents;

  int? monthly(int areaHundredths) =>
      monthlyCents ??
      (perM2Cents == null ? null : divRoundHalfUp(perM2Cents! * areaHundredths, 100));
}

/// Steps that are not Zu-/Abschläge and get their own summary section.
const ownSectionSteps = {'abweichungen', 'betriebskosten'};

/// One screen of the questionnaire.
class StepDef {
  const StepDef({
    required this.id,
    required this.title,
    required this.question,
    required this.isComplete,
    required this.build,
    required this.answer,
    this.help,
  });

  /// Also the reference-image key for the whole step.
  final String id;

  /// Short name for the step list.
  final String title;
  final String question;
  final String? help;
  final bool Function(Answers a) isComplete;
  final Widget Function(BuildContext context, Answers a) build;

  /// The given answer(s), for the summary page.
  final List<AnswerLine> Function(Answers a) answer;
}

/// "Nur Baujahr vor 1949" etc., derived from the data, never hard-coded.
String? requirementText(MietspiegelData data, Requirement? req, Answers a) {
  if (req == null || req.isSatisfied(periodId: a.periodId, flags: a.flags)) return null;
  if (req.flag != null && !a.flags.contains(req.flag)) {
    return 'Nur wenn der Vermieter Spüle und Einbauschränke stellt';
  }
  final ids = req.periodIn!.toList()..sort();
  final first = data.periods[ids.first];
  final last = data.periods[ids.last];
  if (ids.first == 0) return 'Nur für Baujahr vor ${last.to + 1}';
  if (ids.last == data.periods.length - 1) return 'Nur für Baujahr ab ${first.from}';
  return 'Nur für Baujahr ${first.from}–${last.to}';
}

List<StepDef> buildSteps(MietspiegelData data) {
  String label(String id) => optionLabels[id] ?? data.option(id)?.labelDe ?? id;

  AnswerLine optionLine(String id) => AnswerLine(label(id), data.option(id)!.amountCents);

  List<AnswerLine> singleAnswer(String group, Answers a, {String? noneLabel}) {
    final id = a.single[group];
    if (id == null) return const [];
    return [id == Answers.noBuildingType ? AnswerLine(noneLabel!, 0) : optionLine(id)];
  }

  List<AnswerLine> multiAnswer(String key, List<String> ids, String noneLabel, Answers a) {
    final chosen = a.multi[key] ?? const <String>{};
    if (chosen.isEmpty) return [AnswerLine(noneLabel, 0)];
    return [
      for (final id in ids)
        if (chosen.contains(id)) optionLine(id),
    ];
  }

  Widget singleChoice(String group, Answers a, {List<String>? ids, String? noneLabel}) {
    final options = ids ?? data.group(group).options.map((o) => o.id).toList();
    return Column(children: [
      for (final id in options)
        ChoiceTile(
          key: ValueKey('opt-$id'),
          label: label(id),
          description: optionHelp[id],
          selected: a.single[group] == id,
          disabledReason: requirementText(data, data.option(id)?.requires, a),
          imageKey: id,
          leading: wohnlageColors[id] == null
              ? null
              : Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Color(wohnlageColors[id]!),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.black26),
                  ),
                ),
          onTap: () => a.update(() => a.single[group] = id),
        ),
      if (noneLabel != null)
        ChoiceTile(
          key: const ValueKey('opt-none'),
          label: noneLabel,
          selected: a.single[group] == Answers.noBuildingType,
          onTap: () => a.update(() => a.single[group] = Answers.noBuildingType),
        ),
    ]);
  }

  Widget multiChoice(String key, List<String> ids, String noneLabel, Answers a) {
    final chosen = a.multi[key] ?? <String>{};
    return Column(children: [
      for (final id in ids)
        ChoiceTile(
          key: ValueKey('opt-$id'),
          multi: true,
          label: label(id),
          description: optionHelp[id],
          selected: chosen.contains(id),
          disabledReason: requirementText(data, data.option(id)?.requires, a),
          imageKey: id,
          onTap: () => a.update(() {
            final set = a.multi.putIfAbsent(key, () => {});
            set.contains(id) ? set.remove(id) : set.add(id);
            a.multiNone.remove(key);
          }),
        ),
      ChoiceTile(
        key: const ValueKey('opt-none'),
        multi: true,
        label: noneLabel,
        selected: a.multiNone.contains(key),
        onTap: () => a.update(() {
          a.multi[key] = {};
          a.multiNone.add(key);
        }),
      ),
    ]);
  }

  bool multiDone(Answers a, String key) =>
      a.multiNone.contains(key) || (a.multi[key]?.isNotEmpty ?? false);

  /// A Ja/Nein question about option (or flag) [id]. If the option cannot
  /// apply to this flat, the answer is "Nein" and the user is told why.
  StepDef yesNo(String id, String title, String question,
      {String yes = 'Ja', String no = 'Nein'}) {
    String? blocked(Answers a) => data.option(id) == null
        ? null
        : requirementText(data, data.option(id)!.requires, a);
    return StepDef(
      id: id,
      title: title,
      question: question,
      help: yesNoHelp[id],
      isComplete: (a) => a.yesNo[id] != null || blocked(a) != null,
      answer: (a) {
        final chosen = a.yesNo[id] == true;
        final option = data.option(id);
        return [
          AnswerLine(chosen ? yes : no,
              option == null ? null : (chosen ? option.amountCents : 0)),
        ];
      },
      build: (context, a) {
        final reason = blocked(a);
        if (reason != null) {
          return _InfoCard(
              text: '$reason. Für Ihre Wohnung wird dieses Merkmal daher mit „$no“ bewertet.');
        }
        return Column(children: [
          ChoiceTile(
            key: ValueKey('yes-$id'),
            label: yes,
            selected: a.yesNo[id] == true,
            imageKey: id,
            onTap: () => a.update(() => a.yesNo[id] = true),
          ),
          ChoiceTile(
            key: ValueKey('no-$id'),
            label: no,
            selected: a.yesNo[id] == false,
            onTap: () => a.update(() => a.yesNo[id] = false),
          ),
        ]);
      },
    );
  }

  final sanitaerIds = data.group('sanitaer').options.map((o) => o.id).toList();
  const sanitaerNone = 'Keine dieser Ausstattungen';
  const elektroIds = ['kochfeld', 'kuehlschrank', 'geschirrspueler'];
  const elektroNone = 'Keines dieser Elektrogeräte';
  const otherBuilding = 'Anderer Gebäudetyp';

  return [
    StepDef(
      id: 'wohnflaeche',
      title: 'Wohnfläche',
      question: 'Wie groß ist die Wohnung?',
      help: 'Die Wohnfläche laut Mietvertrag. Der Mietspiegel gilt für Wohnungen '
          'von ${data.minAreaM2} bis ${data.maxAreaM2} m².',
      isComplete: (a) =>
          a.area != null && a.area! >= data.minAreaM2 && a.area! <= data.maxAreaM2,
      answer: (a) => [if (a.area != null) AnswerLine('${formatArea(a.area!)} m²')],
      build: (context, a) => _AreaField(answers: a, data: data),
    ),
    StepDef(
      id: 'baujahr',
      title: 'Baujahr',
      question: 'Wann wurde das Gebäude gebaut?',
      help: 'Maßgeblich ist das Baujahr des Gebäudes. Nach einer Kernsanierung oder '
          'bei neu geschaffenem Wohnraum (z. B. Dachgeschossausbau) zählt das Jahr, in '
          'dem die Bauarbeiten abgeschlossen wurden.',
      isComplete: (a) => a.periodId != null,
      answer: (a) => [if (a.periodId != null) AnswerLine(data.periods[a.periodId!].label)],
      build: (context, a) => _PeriodPicker(answers: a, data: data),
    ),
    StepDef(
      id: 'wohnlage',
      title: 'Wohnlage',
      question: 'In welcher Wohnlage liegt die Wohnung?',
      help: 'Die Wohnlage steht in der offiziellen Wohnlagenkarte der Stadt München. '
          'Suchen Sie dort Ihre Adresse und wählen Sie die Farbe. Bei Lärm an stark '
          'befahrenen Straßen sind teilweise Abstufungen eingezeichnet; maßgeblich ist '
          'die tatsächliche Lage (Vorder- oder Rückgebäude).',
      isComplete: (a) => a.single['wohnlage'] != null,
      answer: (a) => singleAnswer('wohnlage', a),
      build: (context, a) => Column(children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.map_outlined),
            label: const Text('Offizielle Wohnlagenkarte öffnen'),
            onPressed: () => launchUrl(Uri.parse(wohnlagenkarteUrl)),
          ),
        ),
        const SizedBox(height: 8),
        singleChoice('wohnlage', a),
      ]),
    ),
    StepDef(
      id: 'gebaeudetyp',
      title: 'Gebäudetyp',
      question: 'Welcher Gebäudetyp trifft zu?',
      help: 'Höchstens einer der beiden Typen kann zutreffen. Ein mindestens teilweise '
          'ausgebauter Dachboden zählt als Stockwerk.',
      isComplete: (a) => a.single['gebaeudetyp'] != null,
      answer: (a) => singleAnswer('gebaeudetyp', a, noneLabel: otherBuilding),
      build: (context, a) =>
          singleChoice('gebaeudetyp', a, noneLabel: otherBuilding),
    ),
    StepDef(
      id: 'haustyp',
      title: 'Haustyp',
      question: 'Welcher Haustyp beschreibt das Gebäude?',
      help: 'Altbau-Merkmale sind: Stuck an Wand oder Decke (an mindestens einer Stelle), '
          'eine Raumhöhe des größten Wohnraums über 2,90 m, oder ein größter Wohnraum über '
          '20 m². Ein Spitzboden spielt für den Dachboden keine Rolle.',
      isComplete: (a) => a.single['haustyp'] != null,
      answer: (a) => singleAnswer('haustyp', a),
      build: (context, a) => singleChoice('haustyp', a),
    ),
    yesNo('unvollstaendige_beheizung', 'Beheizung',
        'Gibt es einen Wohnraum ohne Heizmöglichkeit vom Vermieter?'),
    yesNo('fussbodenheizung', 'Fußbodenheizung', 'Ist eine Fußbodenheizung vorhanden?'),
    StepDef(
      id: 'sanitaerbereich',
      title: 'Sanitärbereich',
      question: 'Was davon gibt es im Bad?',
      help: 'Alle zutreffenden Merkmale auswählen.',
      isComplete: (a) => multiDone(a, 'sanitaer'),
      answer: (a) => multiAnswer('sanitaer', sanitaerIds, sanitaerNone, a),
      build: (context, a) => multiChoice('sanitaer', sanitaerIds, sanitaerNone, a),
    ),
    yesNo('offene_kueche', 'Offene Küche', 'Ist die Küche zum Ess-/Wohnraum offen?',
        yes: 'Offene Küche', no: 'Anderer Küchentyp'),
    yesNo('kuechengrundausstattung', 'Küchengrundausstattung',
        'Stellt der Vermieter Spüle und Einbauschränke?'),
    StepDef(
      id: 'elektrogeraete',
      title: 'Elektrogeräte',
      question: 'Welche Elektrogeräte stellt der Vermieter in der Küche?',
      help: 'Zusätzlich zur Grundausstattung (Spüle und Einbauschränke).',
      isComplete: (a) => !a.hasKitchenBasics || multiDone(a, 'elektro'),
      answer: (a) => a.hasKitchenBasics
          ? multiAnswer('elektro', elektroIds, elektroNone, a)
          : const [AnswerLine('Entfällt', 0)],
      build: (context, a) => !a.hasKitchenBasics
          ? const _InfoCard(
              text: 'Elektrogeräte zählen nur, wenn der Vermieter Spüle und Einbauschränke '
                  'stellt. Dieser Schritt entfällt für Ihre Wohnung.')
          : multiChoice('elektro', elektroIds, elektroNone, a),
    ),
    StepDef(
      id: 'fussboden',
      title: 'Fußboden',
      question: 'Welcher Bodenbelag liegt in den Wohnräumen?',
      help: 'Nur Wohnräume zählen, nicht Bad, WC, Flur oder Küche. Bei mehr als vier '
          'Wohnräumen nur die vier größten. Gezählt wird nur, was der Vermieter gestellt hat.',
      isComplete: (a) => a.single['fussboden'] != null,
      answer: (a) => singleAnswer('fussboden', a),
      build: (context, a) => singleChoice('fussboden', a),
    ),
    yesNo('modernisierter_boden', 'Modernisierter Boden',
        'Wurde der Boden in allen Wohnräumen 2019 oder später erneuert?'),
    yesNo('terrasse_balkon', 'Terrasse/Balkon',
        'Gibt es eine Terrasse, Dachterrasse, einen Balkon oder eine Loggia?'),
    yesNo('besondere_ausstattung', 'Besondere Ausstattung',
        'Gibt es elektrische Rollläden/Jalousien oder eine Videogegensprechanlage?'),
    yesNo('modernisierte_fenster', 'Modernisierte Fenster',
        'Wurden die Fenster modernisiert?'),
    StepDef(
      id: 'abweichungen',
      title: 'Begründete Abweichungen',
      question: 'Gibt es begründete Abweichungen? (optional)',
      help: 'Diese Angaben sind freiwillig. Abweichungen müssen begründet werden und '
          'dürfen insgesamt die Spanne nicht überschreiten. Lassen Sie die Felder leer, '
          'wenn nichts zutrifft.',
      isComplete: (a) =>
          a.invalidDeviationIds.isEmpty &&
          !MietspiegelCalculator(data)
              .validate(a.toFlatInput())
              .any((i) => data.deviations.any((d) => d.id == i.subject) ||
                  i.code == IssueCode.conflictingDeviations),
      answer: (a) => [
        for (final d in data.deviations) AnswerLine(d.labelDe, a.deviationsCents[d.id] ?? 0),
      ],
      build: (context, a) => _DeviationFields(answers: a, data: data),
    ),
    StepDef(
      id: 'betriebskosten',
      title: 'Betriebskosten',
      question: 'Sind Betriebskosten in der Miete enthalten?',
      help: 'Normalerweise ist eine Nettomiete vereinbart und die Betriebskosten werden '
          'extra gezahlt. Nur bei einer (Teil-)Inklusivmiete wählen Sie die enthaltenen '
          'Kosten aus; dafür werden Durchschnittswerte angesetzt.',
      isComplete: (a) => a.netRent != null,
      answer: (a) {
        if (a.netRent != false) return const [AnswerLine('Nettomiete (ohne Betriebskosten)')];
        final area = areaToHundredths(a.area ?? 0);
        return [
          if (a.includedCosts.isEmpty) const AnswerLine('Keine Betriebskosten ausgewählt', 0),
          for (final c in data.operatingCosts)
            if (a.includedCosts.contains(c.id))
              c.perM2Cents != null
                  ? AnswerLine(c.labelDe, c.perM2Cents)
                  : AnswerLine(
                      c.labelDe,
                      area > 0 ? divRoundHalfUp(c.perFlatCents! * 100, area) : null,
                      c.perFlatCents),
        ];
      },
      build: (context, a) => _OperatingCosts(answers: a, data: data),
    ),
  ];
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        color: Theme.of(context).colorScheme.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            const Icon(Icons.info_outline),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ]),
        ),
      );
}

class _AreaField extends StatefulWidget {
  const _AreaField({required this.answers, required this.data});
  final Answers answers;
  final MietspiegelData data;

  @override
  State<_AreaField> createState() => _AreaFieldState();
}

class _AreaFieldState extends State<_AreaField> {
  late final controller = TextEditingController(text: widget.answers.areaText);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.answers;
    final area = a.area;
    String? error;
    if (a.areaText.trim().isNotEmpty) {
      if (area == null) {
        error = 'Bitte eine Zahl eingeben, z. B. 64,5';
      } else if (area < widget.data.minAreaM2 || area > widget.data.maxAreaM2) {
        error = 'Der Mietspiegel gilt nur für ${widget.data.minAreaM2} bis '
            '${widget.data.maxAreaM2} m².';
      }
    }
    return TextField(
      key: const ValueKey('area-field'),
      controller: controller,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: 'Wohnfläche',
        suffixText: 'm²',
        errorText: error,
        border: const OutlineInputBorder(),
      ),
      onChanged: (v) => a.update(() => a.areaText = v),
    );
  }
}

class _PeriodPicker extends StatefulWidget {
  const _PeriodPicker({required this.answers, required this.data});
  final Answers answers;
  final MietspiegelData data;

  @override
  State<_PeriodPicker> createState() => _PeriodPickerState();
}

class _PeriodPickerState extends State<_PeriodPicker> {
  String? yearError;

  @override
  Widget build(BuildContext context) {
    final a = widget.answers;
    final data = widget.data;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(
        key: const ValueKey('year-field'),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: 'Baujahr eingeben (optional)',
          helperText: 'Wählt die passende Baualtersklasse aus',
          errorText: yearError,
          border: const OutlineInputBorder(),
        ),
        onChanged: (v) {
          final year = int.tryParse(v);
          if (year == null || v.length < 4) {
            setState(() => yearError = null);
            return;
          }
          final period = data.periodForYear(year);
          setState(() => yearError = period == null
              ? (year > data.periods.last.to
                  ? 'Für Gebäude ab ${data.periods.last.to + 1} enthält der Mietspiegel 2025 '
                      'keine Baualtersklasse.'
                  : 'Unbekanntes Baujahr')
              : null);
          if (period != null) a.update(() => a.periodId = period.id);
        },
      ),
      const SizedBox(height: 12),
      for (final p in data.periods)
        ChoiceTile(
          key: ValueKey('period-${p.id}'),
          label: p.label,
          selected: a.periodId == p.id,
          onTap: () => a.update(() => a.periodId = p.id),
        ),
    ]);
  }
}

class _DeviationFields extends StatelessWidget {
  const _DeviationFields({required this.answers, required this.data});
  final Answers answers;
  final MietspiegelData data;

  @override
  Widget build(BuildContext context) {
    final a = answers;
    final issues = MietspiegelCalculator(data).validate(a.toFlatInput());
    final helpStyle = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Column(children: [
      for (final d in data.deviations)
        if (d.requires == null || d.requires!.isSatisfied(periodId: a.periodId))
          // No top padding: the first field sits right under the help box.
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              key: ValueKey('dev-${d.id}'),
              initialValue: a.deviationText[d.id] ?? '',
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: InputDecoration(
                labelText: d.labelDe,
                suffixText: '€/m²',
                errorText: a.invalidDeviationIds.contains(d.id)
                    ? 'Bitte eine Zahl eingeben, z. B. 0,50'
                    : issues.where((i) => i.subject == d.id).isNotEmpty
                        ? 'Wert außerhalb des zulässigen Bereichs'
                        : issues.any((i) =>
                                i.code == IssueCode.conflictingDeviations &&
                                i.subject.contains(d.id))
                            ? 'Nur eine der beiden Fassaden-Angaben ist möglich'
                            : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => a.update(() => a.deviationText[d.id] = v),
            ),
            // Below the field rather than its helperText, so the text spans
            // the field's full width instead of being indented.
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                [
                  deviationHelp[d.id],
                  if (d.maxCents != null)
                    d.maxCents! < 0
                        ? 'Von ${formatCents(d.maxCents!)} bis 0,00 €/m²'
                        : 'Von 0,00 bis ${formatCents(d.maxCents!)} €/m²',
                ].whereType<String>().join('\n'),
                style: helpStyle,
              ),
            ),
            ]),
          ),
    ]);
  }
}

class _OperatingCosts extends StatelessWidget {
  const _OperatingCosts({required this.answers, required this.data});
  final Answers answers;
  final MietspiegelData data;

  @override
  Widget build(BuildContext context) {
    final a = answers;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChoiceTile(
        key: const ValueKey('net-rent'),
        label: 'Nettomiete (ohne Betriebskosten)',
        description: 'Der Normalfall: Betriebskosten werden extra gezahlt.',
        selected: a.netRent == true,
        onTap: () => a.update(() => a.netRent = true),
      ),
      ChoiceTile(
        key: const ValueKey('gross-rent'),
        label: 'Betriebskosten ganz oder teilweise in der Miete enthalten',
        selected: a.netRent == false,
        onTap: () => a.update(() => a.netRent = false),
      ),
      if (a.netRent == false) ...[
        const SizedBox(height: 12),
        Text('Welche Betriebskosten sind in der Miete enthalten?',
            style: Theme.of(context).textTheme.titleSmall),
        for (final c in data.operatingCosts)
          CheckboxListTile(
            key: ValueKey('cost-${c.id}'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            value: a.includedCosts.contains(c.id),
            title: Text(c.labelDe),
            subtitle: Text(c.perM2Cents != null
                ? '${formatCents(c.perM2Cents!)} €/m² im Monat'
                : '${formatCents(c.perFlatCents!)} € im Monat pro Wohnung'),
            onChanged: (v) => a.update(() =>
                v == true ? a.includedCosts.add(c.id) : a.includedCosts.remove(c.id)),
          ),
      ],
    ]);
  }
}
