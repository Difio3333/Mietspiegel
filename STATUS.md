# Mietspiegel Check München: project status

As of 2026-12-04, app version 0.1.0+1. The pitch is in `sd.txt`.

## Where it stands

The app is free and without ads, and will stay so. Own code: PolyForm Noncommercial 1.0.0 (`LICENSE.md`); city content is excluded (`NOTICE.md`).

The Phase 1 calculation and questionnaire work. The "30 test flats to the cent" criterion is met: the engine matches the official calculator on 32 flats. **The city has allowed publishing the app as is** (reply received 2026-12-03). It works on a real Android phone.

| Part | State | Where |
|---|---|---|
| §3 research | Done, except rights, Wohnlage access and the methodology report | `docs/phase0-findings.md` |
| Mietspiegel 2025 data | Transcribed from the brochure | `data/mietspiegel_2025.json` |
| Calculation engine | Done: 59 tests pass, analyzer clean | `packages/mietspiegel_engine/` |
| Golden flats | 32 recorded from the official calculator, plus 2 blocked cases | `docs/golden_results_2025.json` |
| Questionnaire, result and summary page | 18 steps, German, answers editable from the summary: 8 tests pass, analyzer clean | `app/` |
| PDF save, reopen, edit | Done: 4 tests pass. Save/open dialogs not tried on a real device | `app/lib/src/pdf_document.dart` |
| Reference images | Slots ready (43), all empty. Display not tested with real images | `app/assets/reference/manifest.json` |
| Android | Release APK built 2026-12-02 (with the summary page and PDFs), signed with the debug key | `app/build/app/outputs/flutter-apk/` |
| iOS | Debug build runs in the iOS simulator (2026-12-04, Mac, Xcode 26.5). Never run on a real device; no signing team set | `app/ios/` |

Tests and analyzers were last run on 2026-12-04 (Mac, Flutter 3.50.1): 59 engine tests, 12 app tests, analyzer clean. The app tests put 3 golden flats through the UI; the engine tests cover all 32. A manual walkthrough was also done in Chrome.

## To do

### Before publishing

- [x] **Permission from the city** to publish the app as is: received 2026-12-03 (request in `docs/email-stadt-muenchen.md`).
- [ ] **File the city's reply** in `docs/`. Its conditions: the app must be **open source**; no specific source credit, the city's rights notice is enough (now in `NOTICE.md`). The Mietspiegel 2027 update is covered. The city can't provide Wohnlage data.
- [ ] **Confirm the license with the city.** They asked for open source; PolyForm Noncommercial is kept by choice (2026-12-03) but is not open source by the usual definition, since it forbids commercial use. The email to the city named PolyForm, so they may accept it; get a short written confirmation. Then publish the code and fill in the link in the store description.
- [x] **Phone test** (Android, 2026-12-03): everything works. Detailed feedback to follow.
- [ ] **Review the German texts** in `app/lib/src/texts.dart` against the brochure. They are paraphrases.
- [x] **App id and name** (2026-12-04): `pt.lottiscry.mietcheck`, "Mietspiegel Check München". The id is fixed after the first upload; the name can change later.
- [x] **App icon** (2026-12-04): house with check mark, drawn by `app/tool/make_icon.py`; Play icon in `store/android/de-DE/images/icon.png`.
- [ ] **Create the upload key**: Gradle is ready, follow `docs/release-signing.md` (keytool, `key.properties`, backup). Then `build_aab.cmd` builds the bundle for Play.
- [ ] **iOS build and test:** simulator build works (2026-12-04). Still to do: walk through the questionnaire and the PDF save/open dialogs in the simulator, run on a real iPhone/iPad. Signing team `NTBBH7Q8KM` is set and `flutter build ipa` builds a signed App Store IPA (2026-12-04). Next: App Store Connect record, upload, TestFlight; forms and texts in `store/README.md` and `store/ios/de-DE/`.
- [ ] **Store material:** texts, icon, feature graphic and the privacy page (`store/datenschutz.html`, for the website) are in `store/`. Google developer account created 2026-12-04. Still needed: screenshots, the privacy policy online; iOS screenshots (iPhone 6.9", iPad 13"), support URL. Apple developer account: available (2026-12-04).

### Content

- [ ] **Photograph the reference images** (postponed 2026-12-03) and add them to the manifest (steps in `app/README.md`). Then check the gallery with real images.

### Proposed improvements (not decided)

- [ ] Altbau helper: two questions (attic, stuck/ceiling/room size) instead of three long definitions.
- [ ] Help text: say that surcharges are per m² of the whole flat.
- [ ] Help text: how to check whether windows were renewed (date on the glass spacer, landlord's documents, older street photos).

### Verification gaps

- [ ] **Bathroom surcharges one by one.** The golden flats test the towel rail only together with the floor-level shower (F11, F30). They confirm the sum, not each 0,62. Add a flat with the towel rail alone, and one with each other bath feature that is never tested alone (only the modernised bath is, in F16).
- [ ] **Rounding per step or at the end** is unverified. With two-decimal table values it only matters for per-flat operating costs, which F23 and F24 cover.
- [ ] **Read the methodology report** ("Statistik, Dokumentation und Analysen"). The mirror had a broken TLS certificate.

### Housekeeping

- [ ] **Set up a remote backup.** The project has been in a local git repository since 2026-12-02, but has no remote. Keep it private unless the city's reply allows publishing the tables with the code.
- [ ] **Xcode 27 before April 2027.** From April 2027, App Store Connect accepts only builds made with the iOS 27 SDK (Xcode 27 or later); App Store Connect warned about this on the first upload (built with Xcode 26.5 / iOS 26.5 SDK, 2026-12-04). Update Xcode (and Flutter if needed), then rebuild with `flutter build ipa` before the next upload after that date, e.g. for the Mietspiegel 2027.

## Open decisions

- **Wohnlage:** picked manually, with a link to the official map. The city can't provide the data (2026-12-03), so this stays. Don't call the city's internal backend (`/api/backend-service/…`) without permission.
- **Buildings from 2024 on:** the Mietspiegel has no class for them. The app explains this and stops.

## Later phases (from `sd.txt`)

- Saving and comparing flats
- Mietpreisbremse check
- Kappungsgrenze check
- English UI
- Links to advice services
- Mietspiegel 2027 as a new data file

Get legal advice (RDG) before any feature that tells users what they are owed.

## Commands

Windows: Flutter is in `C:\Users\frido\flutter`. Mac: Flutter 3.50.1 from Homebrew (`brew install --cask flutter`), Xcode 26.5; CocoaPods is installed but not needed (plugins build through Swift Package Manager). No Android SDK or JDK on the Mac yet, so build the APK/AAB on Windows.

```sh
# in packages/mietspiegel_engine
dart test

# in app
flutter test
flutter run
dart run tool/sync_assets.dart              # after editing data/mietspiegel_2025.json
flutter build apk --release
flutter build ios --simulator --debug        # Mac only; or `flutter run` with a simulator open
flutter run -t test_driver/app.dart          # debug with UI driving for the Dart MCP server (`dart mcp-server`); not in release builds

# in the project folder: sync data, build the APK and open its folder; add -Install for a USB phone.
# Or double-click build_apk.cmd.
.\build_apk.ps1
# The bundle for Google Play (needs the upload key); or double-click build_aab.cmd.
.\build_apk.ps1 -Bundle
```

More detail: `packages/mietspiegel_engine/README.md`, `app/README.md`.
