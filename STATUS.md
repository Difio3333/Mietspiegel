# Mietcheck München: project status

As of 2026-12-02, app version 0.1.0+1. The pitch is in `sd.txt`.

## Where it stands

The app is free and without ads, and will stay so. Own code: PolyForm Noncommercial 1.0.0 (`LICENSE.md`); city content is excluded (`NOTICE.md`).

The Phase 1 calculation and questionnaire work. The "30 test flats to the cent" criterion is met: the engine matches the official calculator on 32 flats. **Publishing is blocked** until the city answers the rights question. The app has not been confirmed on a real phone yet.

| Part | State | Where |
|---|---|---|
| §3 research | Done, except rights, Wohnlage access and the methodology report | `docs/phase0-findings.md` |
| Mietspiegel 2025 data | Transcribed from the brochure | `data/mietspiegel_2025.json` |
| Calculation engine | Done: 59 tests pass, analyzer clean | `packages/mietspiegel_engine/` |
| Golden flats | 32 recorded from the official calculator, plus 2 blocked cases | `docs/golden_results_2025.json` |
| Questionnaire, result and summary page | 18 steps, German: 7 tests pass, analyzer clean | `app/` |
| PDF save, reopen, edit | Done: 4 tests pass. Save/open dialogs not tried on a real device | `app/lib/src/pdf_document.dart` |
| Reference images | Slots ready (43), all empty. Display not tested with real images | `app/assets/reference/manifest.json` |
| Android | Release APKs built 2026-12-02 (with the summary page and PDFs), signed with the debug key | `app/build/app/outputs/flutter-apk/` |
| iOS | Project folder exists, never built | `app/ios/` |

Tests and analyzers were last run on 2026-12-02. The app tests put 3 golden flats through the UI; the engine tests cover all 32. A manual walkthrough was also done in Chrome.

## To do

### Before publishing

- [ ] **Ask the city for permission** to reuse the tables and texts, and for access to the Wohnlage data or address search. Sent by email on 2026-12-02, waiting for a reply. Text and recipients are in `docs/email-stadt-muenchen.md`. The brochure reserves all rights.
- [ ] **Test on a real Android phone:** install, complete a questionnaire, save and reopen a PDF, open the links, check large font sizes.
- [ ] **Review the German texts** in `app/lib/src/texts.dart` against the brochure. They are paraphrases.
- [ ] **Check the app id** `de.mietcheck.mietcheck` (a placeholder) and the displayed name (`mietcheck`). The id can't be changed after a store release.
- [ ] **Create a release signing key** and replace the debug one in `app/android/app/build.gradle*`. Back it up.
- [ ] **iOS build and test:** needs a Mac or a cloud CI such as Codemagic.
- [ ] **Store material:** privacy statement, icon, screenshots, developer accounts (Google 25 USD once, Apple 99 USD/year).

### Content

- [ ] **Photograph the reference images** and add them to the manifest (steps in `app/README.md`). Then check the gallery with real images.

### Proposed improvements (not decided)

- [ ] Altbau helper: two questions (attic, stuck/ceiling/room size) instead of three long definitions.
- [ ] Help text: say that surcharges are per m² of the whole flat.
- [ ] Help text: how to check whether windows were renewed (date on the glass spacer, landlord's documents, older street photos).

### Verification gaps

- [ ] **Bathroom surcharges one by one.** The golden flats test the towel rail only together with the floor-level shower (F11, F30). They confirm the sum, not each 0,62. Add a flat with the towel rail alone, and one with each other bath feature that is never tested alone (only the modernised bath is, in F16).
- [ ] **Rounding per step or at the end** is unverified. With two-decimal table values it only matters for per-flat operating costs, which F23 and F24 cover.
- [ ] **Read the methodology report** ("Statistik, Dokumentation und Analysen"). The mirror had a broken TLS certificate.

### Housekeeping

- [ ] **Set up a remote backup.** The project has been in a local git repository since 2026-12-02, but has no remote. Keep it private until the city answers (it contains the Mietspiegel tables).

## Open decisions

- **Wohnlage:** picked manually, with a link to the official map. This stays the plan unless the city grants access. Don't call the city's internal backend (`/api/backend-service/…`) without permission.
- **Buildings from 2024 on:** the Mietspiegel has no class for them. The app explains this and stops.
- **Rights answer is no:** what can still be published?

## Later phases (from `sd.txt`)

- Saving and comparing flats
- Mietpreisbremse check
- Kappungsgrenze check
- English UI
- Links to advice services
- Mietspiegel 2027 as a new data file

Get legal advice (RDG) before any feature that tells users what they are owed.

## Commands

Flutter is in `C:\Users\frido\flutter`.

```sh
# in packages/mietspiegel_engine
dart test

# in app
flutter test
flutter run
dart run tool/sync_assets.dart              # after editing data/mietspiegel_2025.json
flutter build apk --release --split-per-abi

# in the project folder (PowerShell): sync data and build the APKs; add -Install for a USB phone
.\build_apk.ps1
```

More detail: `packages/mietspiegel_engine/README.md`, `app/README.md`.
