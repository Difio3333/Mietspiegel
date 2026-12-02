import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:mietspiegel_engine/mietspiegel_engine.dart';

import 'answers.dart';
import 'pdf_document.dart';
import 'steps.dart';

/// Lets the user save the calculation. Returns false if they cancelled.
Future<bool> savePdf({
  required MietspiegelResult result,
  required Answers answers,
  required List<StepDef> steps,
}) async {
  final now = DateTime.now();
  final bytes = await buildPdf(
    result: result,
    answers: answers,
    steps: steps,
    regularFont: await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
    boldFont: await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
    created: now,
  );
  // Date and time in the name, so an edited copy doesn't replace the original.
  final stamp = now.toIso8601String().substring(0, 19).replaceAll(':', '-').replaceAll('T', '_');
  final saved = await FilePicker.saveFile(
      fileName: 'mietcheck_$stamp.pdf', bytes: bytes, mimeType: 'application/pdf');
  return saved != null;
}

/// Lets the user pick a saved PDF and loads it into [answers]. Returns false
/// if they cancelled; throws a [FormatException] if the file doesn't fit, in
/// which case [answers] is unchanged.
Future<bool> openPdf(Answers answers) async {
  final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['pdf']);
  if (file == null) return false;
  answers.loadJson(readAnswers(await file.readAsBytes()));
  return true;
}
