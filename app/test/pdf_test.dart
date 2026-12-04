import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mietcheck/src/answers.dart';
import 'package:mietcheck/src/app.dart';
import 'package:mietcheck/src/pdf_document.dart';
import 'package:mietcheck/src/steps.dart';
import 'package:mietcheck/src/widgets/reference_gallery.dart';
import 'package:mietspiegel_engine/mietspiegel_engine.dart';

final data = MietspiegelData.fromJsonString(
    File('assets/data/mietspiegel_2025.json').readAsStringSync());

ByteData font(String name) =>
    ByteData.sublistView(File('assets/fonts/$name.ttf').readAsBytesSync());

/// Uses every kind of answer, including deviations beyond the range and a cost
/// that is fixed per flat.
Answers sample() => Answers(data)
  ..loadJson({
    'version': 1,
    'edition': data.id,
    'area': '70,5',
    'period': 4,
    'single': {
      'wohnlage': 'durchschnittlich',
      'gebaeudetyp': Answers.noBuildingType,
      'haustyp': 'anderer_haustyp',
      'fussboden': 'guter_boden',
    },
    'yesNo': {
      'unvollstaendige_beheizung': false,
      'fussbodenheizung': true,
      'offene_kueche': false,
      'kuechengrundausstattung': true,
      'modernisierter_boden': false,
      'terrasse_balkon': true,
      'besondere_ausstattung': false,
    },
    'multi': {
      'sanitaer': ['handtuchheizkoerper', 'bodengleiche_dusche'],
      'elektro': <String>[],
    },
    'multiNone': ['elektro'],
    'netRent': false,
    'costs': ['heizung_warmwasser', 'kabelfernsehen'],
    'deviations': {'rueckgebaeude': '0,70', 'zusatz': '3'},
  });

Future<Uint8List> pdfOf(Answers a) => buildPdf(
      result: MietspiegelCalculator(data).calculate(a.toFlatInput()),
      answers: a,
      steps: buildSteps(data),
      regularFont: font('Roboto-Regular'),
      boldFont: font('Roboto-Bold'),
      created: DateTime(2026, 12, 2, 16, 33),
    );

base class _MemoryFile extends PlatformFile {
  _MemoryFile(this.bytes);
  final Uint8List bytes;
  @override
  String get name => 'test.pdf';
  @override
  Uri get uri => Uri.parse('memory:test.pdf');
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePicker extends FilePickerPlatform {
  Uint8List? toOpen;
  Uint8List? saved;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async =>
      toOpen == null ? null : _MemoryFile(toOpen!);

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    Function(FilePickerStatus)? onFileSaving,
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    saved = bytes;
    return Uri.parse('memory:$fileName');
  }
}

void main() {
  test('answers survive the round trip through a PDF', () async {
    final a = sample();
    final bytes = await pdfOf(a);
    expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
    final b = Answers(data)..loadJson(readAnswers(bytes));
    expect(b.toJson(), a.toJson());
    // For looking at the pages: flutter test --dart-define=PDF_OUT=some/path.pdf
    const out = String.fromEnvironment('PDF_OUT');
    if (out.isNotEmpty) File(out).writeAsBytesSync(bytes);
  });

  test('foreign or damaged files are refused and change nothing', () {
    Uint8List file(Object? json) => latin1.encode(
        '%PDF-1.5 (mietcheck-answers:${base64Url.encode(utf8.encode(jsonEncode(json)))})');
    expect(() => readAnswers(latin1.encode('%PDF-1.5 something else')), throwsFormatException);
    expect(() => readAnswers(latin1.encode('(mietcheck-answers:abc)')), throwsFormatException);

    final a = sample();
    final before = a.toJson();
    for (final change in <Map<String, Object?>>[
      {'edition': 'muenchen-1999'},
      {'version': 99},
      {'area': 80},
      {'period': 99},
      {'single': {'haustyp': 'wohnblock'}},
      {'yesNo': {'unbekannt': true}},
      {'multi': {'sanitaer': ['kochfeld']}},
      {'costs': ['unbekannt']},
      {'deviations': {'zusatz': 3}},
      {'multiNone': null},
    ]) {
      expect(() => a.loadJson(readAnswers(file({...before, ...change}))), throwsFormatException,
          reason: '$change');
    }
    expect(() => a.loadJson(['x']), throwsFormatException);
    expect(a.toJson(), before);
  });

  testWidgets('open a PDF, edit an answer, save a new PDF', (tester) async {
    final picker = _FakePicker();
    FilePickerPlatform.instance = picker;
    picker.toOpen = await tester.runAsync(() => pdfOf(sample()));

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MietcheckApp(preloaded: AppData(data, ReferenceImages.empty())));
    await tester.tap(find.byKey(const ValueKey('open-pdf')));
    await tester.pumpAndSettle();
    expect(find.text('Ergebnis'), findsWidgets);

    Future<void> tapInList(String key) async {
      final f = find.byKey(ValueKey(key));
      await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    // Edit: switch to Nettomiete on the last step, then back to the result.
    await tester.scrollUntilVisible(find.text('Angaben ändern'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Angaben ändern'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('net-rent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('next')));
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      await tapInList('save-pdf');
      for (var i = 0; i < 100 && picker.saved == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();
    expect(picker.saved, isNotNull);
    expect(find.text('PDF gespeichert.'), findsOneWidget);
    final edited = Answers(data)..loadJson(readAnswers(picker.saved!));
    expect(edited.netRent, isTrue);
    expect({...edited.toJson(), 'netRent': false}, sample().toJson());
  });

  testWidgets('opening a foreign PDF shows a message and stays on the start page',
      (tester) async {
    FilePickerPlatform.instance = _FakePicker()..toOpen = latin1.encode('%PDF-1.5 other');
    await tester.pumpWidget(MietcheckApp(preloaded: AppData(data, ReferenceImages.empty())));
    final open = find.byKey(const ValueKey('open-pdf'));
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(find.textContaining('nicht mit dieser Version von Mietspiegel Check'), findsOneWidget);
    expect(find.byKey(const ValueKey('start')), findsOneWidget);
  });
}
