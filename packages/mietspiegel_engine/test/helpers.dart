import 'dart:io';

import 'package:mietspiegel_engine/mietspiegel_engine.dart';

/// Tests run with the package directory as working directory; the data files
/// live at the repository root (`data/`).
final _dataDir = Directory('../../data');

MietspiegelData loadEdition(String file) =>
    MietspiegelData.fromJsonString(File('${_dataDir.path}/$file').readAsStringSync());

final muenchen2025 = loadEdition('mietspiegel_2025.json');
final calc2025 = MietspiegelCalculator(muenchen2025);

/// A minimal valid input: every "exactly one" group answered neutrally.
FlatInput neutralFlat({double area = 60, int period = 5, Set<String> extra = const {}}) =>
    FlatInput(
      areaM2: area,
      constructionPeriodId: period,
      selectedOptions: {
        'durchschnittlich',
        period <= 2 ? 'einfacher_altbau' : 'anderer_haustyp',
        'weder_noch',
        ...extra,
      },
    );
