import 'package:material_ui/material_ui.dart';
import 'package:mietspiegel_engine/mietspiegel_engine.dart';
import 'package:url_launcher/url_launcher.dart';

import 'answers.dart';
import 'pdf_files.dart';
import 'steps.dart';
import 'summary_page.dart';
import 'texts.dart';

class ResultPage extends StatelessWidget {
  const ResultPage({super.key, required this.answers, required this.steps});

  /// Popped value: clear the answers and go back to the start page.
  static const restart = '__restart__';

  final Answers answers;
  final List<StepDef> steps;

  /// Which step a validation issue belongs to.
  String _stepFor(ValidationIssue issue) {
    final data = answers.data;
    if (issue.subject == 'wohnflaeche' || issue.subject == 'baujahr') return issue.subject;
    if (data.deviations.any((d) => issue.subject.contains(d.id))) return 'abweichungen';
    final option = data.option(issue.subject);
    final group = option?.groupId ?? issue.subject;
    return switch (group) {
      'sanitaer' => 'sanitaerbereich',
      'kueche' => issue.subject == 'offene_kueche' ? 'offene_kueche' : 'elektrogeraete',
      'heizung' => issue.subject,
      'modernisierter_boden' || 'aussenbereich' || 'weitere' => issue.subject,
      _ => group,
    };
  }

  @override
  Widget build(BuildContext context) {
    final calc = MietspiegelCalculator(answers.data);
    final input = answers.toFlatInput();
    final issues = calc.validate(input);
    return Scaffold(
      appBar: AppBar(title: const Text('Ergebnis')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: issues.isNotEmpty
                ? _Issues(issues: issues, stepFor: _stepFor, steps: steps)
                : _Result(result: calc.calculate(input), answers: answers, steps: steps),
          ),
        ),
      ),
    );
  }
}

class _Issues extends StatelessWidget {
  const _Issues({required this.issues, required this.stepFor, required this.steps});
  final List<ValidationIssue> issues;
  final String Function(ValidationIssue) stepFor;
  final List<StepDef> steps;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Die Berechnung ist noch nicht möglich.',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final issue in issues)
            Card(
              child: ListTile(
                leading: const Icon(Icons.warning_amber),
                title: Text(steps
                        .where((s) => s.id == stepFor(issue))
                        .map((s) => s.title)
                        .firstOrNull ??
                    issue.subject),
                subtitle: Text(issue.message),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).pop(stepFor(issue)),
              ),
            ),
        ],
      );
}

class _Result extends StatelessWidget {
  const _Result({required this.result, required this.answers, required this.steps});
  final MietspiegelResult result;
  final Answers answers;
  final List<StepDef> steps;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final hasDeviations = r.deviationsRequestedCents != 0;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Durchschnittliche ortsübliche Miete', style: text.titleMedium),
        const SizedBox(height: 4),
        Text('${formatCents(r.averageCents)} €/m²',
            key: const ValueKey('result-per-m2'),
            style: text.displaySmall?.copyWith(color: scheme.primary)),
        Text('${formatCents(r.averageMonthlyCents)} € im Monat',
            key: const ValueKey('result-monthly'), style: text.titleLarge),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          color: scheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Spanne (noch ortsüblich)', style: text.titleSmall),
              const SizedBox(height: 8),
              _row('Untergrenze', r.rangeLowCents, r.rangeLowMonthlyCents,
                  const ValueKey('range-low')),
              _row('Obergrenze', r.rangeHighCents, r.rangeHighMonthlyCents,
                  const ValueKey('range-high')),
              const SizedBox(height: 4),
              Text(
                  r.isCentral
                      ? 'Zentrale Wohnlage: größere Spanne.'
                      : 'Abweichungen vom Durchschnitt innerhalb der Spanne müssen begründet werden.',
                  style: text.bodySmall),
            ]),
          ),
        ),
        if (hasDeviations) ...[
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: scheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Mit begründeten Abweichungen', style: text.titleSmall),
                const SizedBox(height: 8),
                _row('Ergebnis', r.withDeviationsCents, r.withDeviationsMonthlyCents,
                    const ValueKey('with-deviations')),
                if (r.deviationsClamped)
                  Text(
                      'Die Abweichungen von ${formatCents(r.deviationsRequestedCents)} €/m² '
                      'überschreiten die Spanne und wurden auf '
                      '${formatCents(r.deviationsAppliedCents)} €/m² begrenzt.',
                      style: text.bodySmall),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text('So setzt sich der Betrag zusammen (je m² und Monat)', style: text.titleSmall),
        const SizedBox(height: 4),
        for (final line in r.lines.where((l) => l.kind != LineKind.deviation))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Expanded(child: Text(line.labelDe, style: text.bodySmall)),
              Text(_signed(line), style: text.bodySmall),
            ]),
          ),
        const Divider(),
        Row(children: [
          const Expanded(child: Text('Summe')),
          Text('${formatCents(r.averageCents)} €'),
        ]),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          key: const ValueKey('show-summary'),
          icon: const Icon(Icons.list_alt),
          label: const Text('Alle Angaben anzeigen'),
          onPressed: () async {
            final step = await Navigator.of(context).push<String>(MaterialPageRoute(
              builder: (_) => SummaryPage(result: r, answers: answers, steps: steps),
            ));
            if (step != null && context.mounted) Navigator.of(context).pop(step);
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const ValueKey('save-pdf'),
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text('Als PDF speichern'),
          onPressed: () => _savePdf(context),
        ),
        const SizedBox(height: 24),
        Card(
          elevation: 0,
          color: scheme.tertiaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text(disclaimer),
              TextButton(
                onPressed: () => launchUrl(Uri.parse(officialCalculatorUrl)),
                child: const Text('Zum offiziellen Rechner'),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          overflowAlignment: OverflowBarAlignment.end,
          overflowSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Angaben ändern'),
            ),
            FilledButton(
              key: const ValueKey('restart'),
              onPressed: () => Navigator.of(context).pop(ResultPage.restart),
              child: const Text('Zurück zum Start'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _savePdf(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    String? message;
    try {
      if (await savePdf(result: result, answers: answers, steps: steps)) {
        message = 'PDF gespeichert.';
      }
    } catch (_) {
      message = 'Das PDF konnte nicht gespeichert werden.';
    }
    if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  String _signed(BreakdownLine l) {
    final s = formatCents(l.amountCents);
    return l.kind == LineKind.basePrice || l.amountCents < 0 ? '$s €' : '+$s €';
  }

  Widget _row(String label, int perM2, int monthly, Key key) => Padding(
        key: key,
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(label)),
          Text('${formatCents(perM2)} €/m²'),
          const SizedBox(width: 16),
          SizedBox(width: 110, child: Text('${formatCents(monthly)} €', textAlign: TextAlign.end)),
        ]),
      );
}
