# Store material

Texts for the Google Play listing, one file per field. The folder layout under `android/` is the one fastlane `supply` uses, so the listing can be uploaded automatically later. The App Store (iOS) needs its own texts when that release comes.

Placeholders in `[BRACKETS]` must be filled in before publishing.

| Play Console field | File | Limit |
|---|---|---|
| App name | `android/de-DE/title.txt` | 30 characters |
| Short description | `android/de-DE/short_description.txt` | 80 characters |
| Full description | `android/de-DE/full_description.txt` | 4000 characters |
| Release notes, version code 1 | `android/de-DE/changelogs/1.txt` | 500 characters |
| Privacy policy | `datenschutz.md`, hosted at a public URL | |

The app name can be changed later (in the app and in the listing); the app ID `pt.lottiscry.mietcheck` cannot. If the name changes, also change it in the full description, `datenschutz.md` and the app itself.

## Before publishing

- **Privacy policy URL:** Play needs a public web address. For example, put `datenschutz.md` on GitHub Pages once the code is public.
- **Source code link:** fill in `[LINK ZUM QUELLCODE]` in the full description.
- **Contact email:** shown publicly in the listing. A separate address is better than a personal one.
- **Graphics:** the app icon (`android/de-DE/images/icon.png`, 512 × 512 px, from `app/tool/make_icon.py`) and the feature graphic (`android/de-DE/images/featureGraphic.png`, 1024 × 500 px, from `app/tool/make_feature_graphic.py`) are done. Still needed: at least 2 phone screenshots.

## Answers for the Play Console forms

These match the app as of version 0.1.0. The release build requests no internet or storage permission (checked in the merged manifest on 2026-12-03); files are saved and opened through the system file dialog.

- **Data safety:** no data collected, no data shared.
- **Ads:** no ads.
- **Target audience:** 18 and over.
- **Content rating questionnaire:** category "Utility, Productivity, Communication, or Other". No violence, sexual content, profanity, drugs, gambling or user interaction. No user-generated content, no location sharing, no purchases.
- **Category:** Tools (alternative: House & Home).
- **Government apps:** the app is not from a government body. The description says so, and that the Mietspiegel data is used with the city's permission. Play may ask for proof of that permission, so keep the city's reply.
