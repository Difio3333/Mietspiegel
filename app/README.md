# Mietcheck München (app)

Flutter questionnaire for the Munich Mietspiegel 2025. All calculation happens in `../packages/mietspiegel_engine`. This app only collects answers and shows the result.

## Run

```sh
flutter pub get
flutter run            # pick a device (Android emulator, iOS simulator, or Chrome)
flutter test           # widget tests, including 3 golden flats driven through the UI
```

## Structure

| File | What it does |
|---|---|
| `lib/src/steps.dart` | The 18 steps, in the official calculator's order. Each step has a question, a help text, a completion rule and its widgets. |
| `lib/src/answers.dart` | The answer state. Clears answers that stop applying when the build year or the kitchen basics change. |
| `lib/src/texts.dart` | German labels and help texts (paraphrased from the brochure), plus links. |
| `lib/src/result_page.dart` | The result, the range, deviations and the line-by-line breakdown. Validation issues link back to their step. |
| `lib/src/summary_page.dart` | Every answer with its €/m² and €/month, opened from the result page. Tapping an answer opens its step, and "Zum Ergebnis" leads back. Each step supplies its own lines (`StepDef.answer`). |
| `lib/src/pdf_document.dart` | Builds the PDF and reads the answers back. They are stored as JSON in the PDF's Keywords field; the visible pages are never parsed. |
| `lib/src/pdf_files.dart` | Save and open dialogs (`file_picker`). |
| `lib/src/widgets/reference_gallery.dart` | Reference-image slots, driven by `assets/reference/manifest.json`. |
| `tool/sync_assets.dart` | Copies `../data/mietspiegel_*.json` into `assets/data/` and adds manifest slots. A test fails if the copy is stale. |

## PDFs

A PDF can be reopened only with the same Mietspiegel edition. If you change the answer format in `answers.dart` (`toJson`/`loadJson`), raise `_jsonVersion`. A PDF that another program has re-saved may lose the stored answers and then can't be reopened.

## Reference images

1. Put the image in a subfolder, e.g. `assets/reference/fussboden/parkett_1.jpg`.
2. Add it to `assets/reference/manifest.json` under the step or option id:
   ```json
   "guter_boden": [
     { "file": "fussboden/parkett_1.jpg", "caption_de": "Parkett", "caption_en": "Parquet" }
   ]
   ```
3. Step ids show the images under the question. Option ids show them inside that option's tile.

No code changes are needed. Slots with an empty list show nothing.

## Rules mirrored from the official calculator

- Options that can't apply to the chosen build year (or without kitchen basics) are shown disabled, with the reason. The official tool shows a "Konflikt" for these and won't continue.
- Ja/Nein questions that can't apply are replaced by an info card and count as "Nein".
- Justified deviations are optional and range-checked. Their sum is capped at the range on the result page.
