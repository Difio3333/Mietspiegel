import 'package:material_ui/material_ui.dart';
import 'package:mietspiegel_engine/mietspiegel_engine.dart';

import 'answers.dart';
import 'steps.dart';

/// Every answer with its effect on the rent, like the "Details" printout of
/// the official calculator. Tapping an answer pops with its step id.
class SummaryPage extends StatelessWidget {
  const SummaryPage(
      {super.key, required this.result, required this.answers, required this.steps});

  final MietspiegelResult result;
  final Answers answers;
  final List<StepDef> steps;

  @override
  Widget build(BuildContext context) {
    final r = result;
    List<AnswerLine> linesOf(String id) => steps.firstWhere((s) => s.id == id).answer(answers);
    return Scaffold(
      appBar: AppBar(title: const Text('Ihre Angaben')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(answers.data.title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                const Text('Tippen Sie auf eine Angabe, um sie zu ändern.'),
                _header(context, 'Benutzereingaben'),
                for (final s in steps)
                  if (!ownSectionSteps.contains(s.id))
                    _entry(context, s.id, s.title, s.answer(answers)),
                const Divider(),
                _sum('sum-surcharges', 'Summe Zuschläge', r.surchargesCents),
                _sum('sum-deductions', 'Summe Abschläge', -r.deductionsCents),
                _header(context, 'Begründete Abweichungen'),
                _entry(context, 'abweichungen', null, linesOf('abweichungen')),
                const Divider(),
                _sum('sum-deviations', 'Summe der begründeten Abweichungen',
                    r.deviationsRequestedCents),
                if (r.deviationsClamped)
                  _sum('sum-deviations-applied', 'Auf die Spanne begrenzt',
                      r.deviationsAppliedCents),
                _header(context, 'Betriebskosten'),
                _entry(context, 'betriebskosten', null, linesOf('betriebskosten')),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, String title) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        _columns(const SizedBox(), Text('€/m²', style: small), Text('€/Monat', style: small)),
        const Divider(),
      ]),
    );
  }

  Widget _entry(BuildContext context, String id, String? title, List<AnswerLine> lines) => InkWell(
        key: ValueKey('summary-$id'),
        onTap: () => Navigator.of(context).pop(id),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (title != null) Text(title, style: Theme.of(context).textTheme.bodySmall),
            for (final line in lines) _amounts(line),
          ]),
        ),
      );

  Widget _amounts(AnswerLine line, {TextStyle? style}) {
    final perM2 = line.perM2Cents;
    final monthly = line.monthly(result.areaHundredths);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: _columns(
        Text(line.label, style: style),
        Text(perM2 == null ? '' : formatCents(perM2), style: style),
        Text(monthly == null ? '' : formatCents(monthly), style: style),
      ),
    );
  }

  Widget _sum(String key, String label, int cents) => KeyedSubtree(
        key: ValueKey(key),
        child: _amounts(AnswerLine(label, cents),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      );

  Widget _columns(Widget label, Widget perM2, Widget monthly) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 5, child: label),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: Align(alignment: Alignment.topRight, child: perM2)),
          const SizedBox(width: 8),
          Expanded(flex: 3, child: Align(alignment: Alignment.topRight, child: monthly)),
        ],
      );
}
