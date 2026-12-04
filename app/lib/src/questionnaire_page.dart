import 'package:material_ui/material_ui.dart';

import 'answers.dart';
import 'result_page.dart';
import 'steps.dart';
import 'widgets/reference_gallery.dart';

class QuestionnairePage extends StatefulWidget {
  const QuestionnairePage(
      {super.key, required this.answers, required this.steps, this.startAtResult = false});

  final Answers answers;
  final List<StepDef> steps;

  /// Open the result right away, for answers loaded from a PDF.
  final bool startAtResult;

  @override
  State<QuestionnairePage> createState() => _QuestionnairePageState();
}

class _QuestionnairePageState extends State<QuestionnairePage> {
  late int index = widget.startAtResult ? widget.steps.length - 1 : 0;

  /// Changing a single answer from the result: "next" leads back there.
  bool editing = false;

  @override
  void initState() {
    super.initState();
    if (widget.startAtResult) {
      WidgetsBinding.instance.addPostFrameCallback((_) => next());
    }
  }

  Answers get a => widget.answers;
  List<StepDef> get steps => widget.steps;

  /// Users may jump to any step up to the first unanswered one.
  int get furthestReachable {
    for (var i = 0; i < steps.length; i++) {
      if (!steps[i].isComplete(a)) return i;
    }
    return steps.length;
  }

  void goTo(int i) => setState(() => index = i);

  Future<void> next() async {
    if (editing) {
      // The change may have removed another answer; ask for that first.
      final open = furthestReachable;
      if (open < steps.length) {
        goTo(open);
        return;
      }
      editing = false;
    } else if (index < steps.length - 1) {
      goTo(index + 1);
      return;
    }
    final jumpTo = await Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => ResultPage(answers: a, steps: steps),
    ));
    if (!mounted) return;
    if (jumpTo == ResultPage.restart) {
      // Back to the start page, which also offers opening a saved PDF.
      a.reset();
      Navigator.of(context).pop();
    } else if (jumpTo != null) {
      final i = steps.indexWhere((s) => s.id == jumpTo);
      if (i >= 0) {
        editing = true;
        goTo(i);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) {
        final step = steps[index];
        final complete = step.isComplete(a);
        final text = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(
            title: Text('Schritt ${index + 1} von ${steps.length}: ${step.title}'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4),
              child: LinearProgressIndicator(value: (index + 1) / (steps.length + 1)),
            ),
          ),
          drawer: _StepDrawer(
            steps: steps,
            answers: a,
            current: index,
            furthest: furthestReachable,
            onSelect: (i) {
              Navigator.of(context).pop();
              goTo(i);
            },
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  key: ValueKey('step-${step.id}'),
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(step.question, style: text.headlineSmall),
                    if (step.help != null) ...[
                      const SizedBox(height: 8),
                      _HelpBox(text: step.help!),
                    ],
                    ReferenceGallery(imageKey: step.id),
                    const SizedBox(height: 16),
                    step.build(context, a),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(children: [
                if (index > 0)
                  OutlinedButton(
                    key: const ValueKey('back'),
                    onPressed: () => goTo(index - 1),
                    child: const Text('Zurück'),
                  ),
                const Spacer(),
                FilledButton(
                  key: const ValueKey('next'),
                  onPressed: complete ? next : null,
                  child: Text(editing && furthestReachable == steps.length
                      ? 'Zum Ergebnis'
                      : !editing && index == steps.length - 1
                          ? 'Miete berechnen'
                          : 'Weiter'),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class _HelpBox extends StatelessWidget {
  const _HelpBox({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          leading: const Icon(Icons.help_outline),
          title: const Text('Was bedeutet das?'),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedAlignment: Alignment.centerLeft,
          children: [Text(text)],
        ),
      );
}

class _StepDrawer extends StatelessWidget {
  const _StepDrawer({
    required this.steps,
    required this.answers,
    required this.current,
    required this.furthest,
    required this.onSelect,
  });

  final List<StepDef> steps;
  final Answers answers;
  final int current;
  final int furthest;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Drawer(
        child: SafeArea(
          child: ListView(children: [
            const ListTile(title: Text('Berechnungsschritte')),
            for (var i = 0; i < steps.length; i++)
              ListTile(
                selected: i == current,
                enabled: i <= furthest,
                leading: Icon(steps[i].isComplete(answers)
                    ? Icons.check_circle_outline
                    : Icons.radio_button_unchecked),
                title: Text(steps[i].title),
                onTap: () => onSelect(i),
              ),
          ]),
        ),
      );
}
