import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mietspiegel_engine/mietspiegel_engine.dart';
import 'package:url_launcher/url_launcher.dart';

import 'answers.dart';
import 'pdf_files.dart';
import 'questionnaire_page.dart';
import 'steps.dart';
import 'texts.dart';
import 'widgets/reference_gallery.dart';

const dataAsset = 'assets/data/mietspiegel_2025.json';

/// Everything loaded at start-up.
class AppData {
  AppData(this.data, this.images);
  final MietspiegelData data;
  final ReferenceImages images;

  static Future<AppData> load(AssetBundle bundle) async => AppData(
        MietspiegelData.fromJsonString(await bundle.loadString(dataAsset)),
        await ReferenceImages.load(bundle),
      );
}

class MietcheckApp extends StatelessWidget {
  const MietcheckApp({super.key, this.preloaded});

  /// For tests: skip asset loading.
  final AppData? preloaded;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Mietspiegel Check München',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF005A9F), useMaterial3: true),
        darkTheme: ThemeData(
            colorSchemeSeed: const Color(0xFF005A9F),
            brightness: Brightness.dark,
            useMaterial3: true),
        home: preloaded != null
            ? _Loaded(app: preloaded!)
            : FutureBuilder(
                future: AppData.load(rootBundle),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Scaffold(body: Center(child: Text('Fehler: ${snap.error}')));
                  }
                  if (!snap.hasData) {
                    return const Scaffold(body: Center(child: CircularProgressIndicator()));
                  }
                  return _Loaded(app: snap.data!);
                },
              ),
      );
}

class _Loaded extends StatefulWidget {
  const _Loaded({required this.app});
  final AppData app;

  @override
  State<_Loaded> createState() => _LoadedState();
}

class _LoadedState extends State<_Loaded> {
  late final answers = Answers(widget.app.data);
  late final steps = buildSteps(widget.app.data);

  @override
  void dispose() {
    answers.dispose();
    super.dispose();
  }

  void _openQuestionnaire({bool startAtResult = false}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ReferenceImagesScope(
          images: widget.app.images,
          child: QuestionnairePage(
              answers: answers, steps: steps, startAtResult: startAtResult),
        ),
      ));

  Future<void> _openPdf() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final opened = await openPdf(answers);
      if (opened && mounted) _openQuestionnaire(startAtResult: true);
    } on FormatException {
      messenger.showSnackBar(const SnackBar(
          content: Text('Diese Datei wurde nicht mit dieser Version von Mietspiegel Check erstellt '
              'oder ist beschädigt.')));
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Die Datei konnte nicht geöffnet werden.')));
    }
  }

  @override
  Widget build(BuildContext context) => ReferenceImagesScope(
        images: widget.app.images,
        child: _StartPage(
          title: widget.app.data.title,
          onStart: _openQuestionnaire,
          onOpenPdf: _openPdf,
        ),
      );
}

class _StartPage extends StatelessWidget {
  const _StartPage({required this.title, required this.onStart, required this.onOpenPdf});
  final String title;
  final VoidCallback onStart;
  final VoidCallback onOpenPdf;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(padding: const EdgeInsets.all(24), children: [
              const SizedBox(height: 24),
              Text('Mietspiegel Check München', style: text.headlineMedium),
              const SizedBox(height: 4),
              Text('Ortsübliche Vergleichsmiete nach dem $title', style: text.titleMedium),
              const SizedBox(height: 24),
              const Text(
                  'Beantworten Sie 18 kurze Fragen zu Ihrer Wohnung. Die Berechnung folgt '
                  'Schritt für Schritt dem offiziellen Online-Rechner der Stadt München. '
                  'Ihre Angaben bleiben auf diesem Gerät.'),
              const SizedBox(height: 16),
              Text('Halten Sie bereit: Wohnfläche, Baujahr des Gebäudes und Ihre Adresse '
                  '(für die Wohnlage).', style: text.bodyMedium),
              const SizedBox(height: 32),
              FilledButton.icon(
                key: const ValueKey('start'),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Berechnung starten'),
                onPressed: onStart,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('open-pdf'),
                icon: const Icon(Icons.file_open_outlined),
                label: const Text('Gespeichertes PDF öffnen'),
                onPressed: onOpenPdf,
              ),
              const SizedBox(height: 32),
              Text(disclaimer, style: text.bodySmall),
              TextButton(
                onPressed: () => launchUrl(Uri.parse(brochureUrl)),
                child: const Text('Mietspiegel-Broschüre 2025 (PDF)'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
