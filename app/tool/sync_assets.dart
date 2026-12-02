// Copies the Mietspiegel data into the app's assets and makes sure the
// reference-image manifest has a slot for every step and option.
//
//   dart run tool/sync_assets.dart        (from the app/ folder)
//
// Existing manifest entries (your images and captions) are never removed.
import 'dart:convert';
import 'dart:io';

import 'package:mietspiegel_engine/mietspiegel_engine.dart';

const stepIds = [
  'wohnflaeche', 'baujahr', 'wohnlage', 'gebaeudetyp', 'haustyp',
  'unvollstaendige_beheizung', 'fussbodenheizung', 'sanitaerbereich',
  'offene_kueche', 'kuechengrundausstattung', 'elektrogeraete', 'fussboden',
  'modernisierter_boden', 'terrasse_balkon', 'besondere_ausstattung',
  'modernisierte_fenster', 'abweichungen', 'betriebskosten',
];

void main() {
  final source = File('../data/mietspiegel_2025.json');
  final target = File('assets/data/mietspiegel_2025.json');
  target.parent.createSync(recursive: true);
  source.copySync(target.path);
  final data = MietspiegelData.fromJsonString(source.readAsStringSync());

  final manifestFile = File('assets/reference/manifest.json');
  manifestFile.parent.createSync(recursive: true);
  final manifest = manifestFile.existsSync()
      ? (jsonDecode(manifestFile.readAsStringSync()) as Map<String, Object?>)
      : <String, Object?>{};

  manifest[r'$comment'] =
      'Reference images per questionnaire step or option id. Files are relative '
      'to assets/reference/. Entry format: {"file": "fussboden/parkett_1.jpg", '
      '"caption_de": "...", "caption_en": "..."}. Empty lists are fine. Run '
      'tool/sync_assets.dart after changing the Mietspiegel data.';
  final keys = <String>{
    ...stepIds,
    for (final g in data.groups)
      for (final o in g.options) o.id,
  };
  var added = 0;
  for (final k in keys) {
    if (!manifest.containsKey(k)) {
      manifest[k] = <Object?>[];
      added++;
    }
  }
  manifestFile.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(manifest)}\n');
  stdout.writeln('Copied data; manifest has ${keys.length} slots ($added new).');
}
