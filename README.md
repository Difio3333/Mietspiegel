<img src="store/android/de-DE/images/icon.png" alt="App icon" width="96" align="right">

# Mietspiegel Check München

A free app without ads for Android, iPhone and iPad. It calculates the local reference rent (*ortsübliche Vergleichsmiete*) for a flat under the **Mietspiegel für München 2025**: 18 short questions in the same order as the City of Munich's official online calculator, then the average rent per m² and per month, the range, and a line-by-line breakdown. Calculations can be saved as PDF and reopened to edit them.

The app works offline and sends no data; everything stays on the device.

<p>
<img src="store/ios/screenshots/iphone-6.9/01-start.png" alt="Start page" width="180">
<img src="store/ios/screenshots/iphone-6.9/03-wohnlage.png" alt="Question about the location" width="180">
<img src="store/ios/screenshots/iphone-6.9/05-ergebnis.png" alt="Result" width="180">
</p>

> This is not an app of the Landeshauptstadt München. The Mietspiegel data is used with the city's permission. Results are for information only and are not legally binding; the official calculation is at [mietspiegel-muenchen.de](https://mietspiegel-muenchen.de).

## Accuracy

The calculation engine was checked against the official online calculator on 32 sample flats ([`docs/golden_results_2025.json`](docs/golden_results_2025.json)); all results match to the cent. The engine tests run every one of them.

## Project layout

| Folder | What it holds |
|---|---|
| [`packages/mietspiegel_engine/`](packages/mietspiegel_engine/) | Pure-Dart calculation engine with its tests. No Flutter dependency. |
| [`app/`](app/) | The Flutter app: questionnaire, result, summary, PDF save and open. |
| [`data/`](data/) | The Mietspiegel 2025 tables as JSON, transcribed from the city's brochure. |
| [`docs/`](docs/) | Research notes, the golden test flats, release signing. |
| [`store/`](store/) | Texts, graphics and screenshots for Google Play and the App Store; privacy and support page. |

The current state and the to-do list are in [`STATUS.md`](STATUS.md).

## Build and test

Requires Flutter 3.47 or newer (Dart 3.14).

```sh
# Engine tests
cd packages/mietspiegel_engine
dart test

# App
cd app
flutter pub get
flutter test
flutter run                          # Android emulator, iOS simulator or Chrome
dart run tool/sync_assets.dart       # after editing data/mietspiegel_2025.json

# Release builds
flutter build appbundle              # Google Play (needs the upload key, see docs/release-signing.md)
flutter build ipa                    # App Store (Mac with Xcode)
```

On Windows, `build_apk.ps1` (or double-clicking `build_apk.cmd` / `build_aab.cmd`) syncs the data and builds the APK or the bundle.

More detail: [`app/README.md`](app/README.md) and [`packages/mietspiegel_engine/README.md`](packages/mietspiegel_engine/README.md).

## License

The project's own code and documentation are under the [PolyForm Noncommercial License 1.0.0](LICENSE.md): free to use, change and share for any noncommercial purpose.

The Mietspiegel content is **not** covered by that license: the tables, values and labels, the question and help texts taken or paraphrased from the brochure, and the results recorded from the official calculator. All rights in it remain with the Landeshauptstadt München; reusing it elsewhere needs the city's permission. [`NOTICE.md`](NOTICE.md) lists exactly which files contain city content. Third-party packages and the Roboto font keep their own licenses.

This project is not affiliated with or endorsed by the Landeshauptstadt München.

Copyright 2026 Fridolin Kerner.
