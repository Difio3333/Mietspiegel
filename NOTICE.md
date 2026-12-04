# Notice

Required Notice: Copyright 2026 Fridolin Kerner
Required Notice: The license does not cover Mietspiegel content, whose rights remain with the Landeshauptstadt München. See NOTICE.md.

## Free and without ads

Mietspiegel Check München is free of charge, shows no ads, and will stay that way.

## What the license covers

`LICENSE.md` (PolyForm Noncommercial 1.0.0) covers the original work in this project: the program code, the author's own documentation and the author's own reference images.

## What belongs to the Landeshauptstadt München

The license grants no rights in the following content of the Mietspiegel für München. All rights in it, so far as they exist, remain with the Landeshauptstadt München.

| File | City content in it |
|---|---|
| `data/mietspiegel_2025.json` | Entirely: all tables and values (base prices, surcharges and deductions, operating costs, ranges, justified deviations) and their labels |
| `app/assets/data/mietspiegel_2025.json` | Entirely: an exact copy of the file above |
| `app/lib/src/texts.dart` | The option labels and explanations, taken or paraphrased from the brochure and the official calculator. The links point to the city's websites. |
| `app/lib/src/steps.dart` | The questions and help texts, paraphrased from the brochure's definitions. The program code is not city content. |
| `docs/phase0-findings.md` | The calculation model, eligibility rules and quotes, taken from the brochure and the official calculator |
| `docs/golden_results_2025.json`, `docs/golden-checklist-filled.md`, `packages/mietspiegel_engine/test/golden/flats_2025.json` | The results recorded from the official calculator |
| `app/test/*.dart`, `packages/mietspiegel_engine/test/*.dart` | Expected results and table values used in the tests |

The Wohnlagenkarte is not part of this project; the app only links to it.

Everything else is the author's own work and is covered by `LICENSE.md`: the program code (including the calculation engine), the remaining documentation, the store texts and the test-flat inputs (`flats_2025.pending.json`, `docs/golden-checklist.md`).

The Landeshauptstadt München allowed this content to be used in Mietspiegel Check (reply of 2026-12-03). Its rights notice reads:

> Vervielfältigungen jeder Art, sowie Verkauf und alle sonstigen Rechte am Mietspiegel, der Dokumentation zum Mietspiegel und der Veröffentlichung im Internet bleiben der Landeshauptstadt München vorbehalten.

Source: https://2025.mietspiegel-muenchen.de/impressum.html

Anyone who wants to reuse this content elsewhere must obtain permission from the Landeshauptstadt München. Third-party packages keep their own licenses, as does the Roboto font (Apache License 2.0, `app/assets/fonts/LICENSE.txt`).

This project is not affiliated with or endorsed by the Landeshauptstadt München.
