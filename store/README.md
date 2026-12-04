# Store material

Texts for the Google Play listing, one file per field. The folder layout under `android/` is the one fastlane `supply` uses, so the listing can be uploaded automatically later. The App Store texts are under `ios/de-DE/`, in the layout fastlane `deliver` uses.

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

## App Store (iOS)

| App Store Connect field | File | Limit |
|---|---|---|
| Name | `ios/de-DE/name.txt` | 30 characters |
| Subtitle | `ios/de-DE/subtitle.txt` | 30 characters |
| Promotional text (can change any time) | `ios/de-DE/promotional_text.txt` | 170 characters |
| Description | `ios/de-DE/description.txt` | 4000 characters |
| Keywords, comma-separated | `ios/de-DE/keywords.txt` | 100 characters |
| What's New | `ios/de-DE/release_notes.txt` | 4000 characters |
| Support URL | `ios/de-DE/support_url.txt` | required |
| Privacy policy URL | `ios/de-DE/privacy_url.txt` | required |

Keywords: words already in the name or subtitle count anyway, so they're left out. Don't add "Mietpreisbremse" before the app checks it (misleading keywords are a rejection reason).

Signing: team `NTBBH7Q8KM`, automatic signing. `flutter build ipa` in `app/` builds `build/ios/ipa/*.ipa`; upload it with the Transporter app or Xcode's Organizer. Raise the build number (`version: 0.1.0+N` in `app/pubspec.yaml`) for every upload.

### Answers for the App Store Connect forms

- **New app:** platform iOS, name as above, primary language German, bundle ID `pt.lottiscry.mietcheck`, SKU e.g. `mietcheck`, full access.
- **Category:** Utilities (secondary: Reference).
- **Price:** free; availability: at least Germany.
- **App Privacy:** "Data Not Collected". No tracking.
- **Age rating:** answer "None" everywhere; no web browser built in (links open Safari), no user-generated content. Result: 4+.
- **Content rights:** yes, the app contains third-party content (Mietspiegel data) and you have the right to use it: the city's permission.
- **Export compliance:** answered in the build (`ITSAppUsesNonExemptEncryption` = false in `Info.plist`).
- **EU Digital Services Act:** you must say whether you are a trader. A free app without ads or income, published privately, is usually "not a trader"; a trader's address, phone and email are shown publicly in the EU. Your choice; get advice if unsure.
- **Seller name:** with an individual developer account, the store shows your legal name as the seller.
- **Screenshots:** 6.9" iPhone (1320 × 2868, iPhone 17 Pro Max simulator) is required; 13" iPad (2064 × 2752) too, because the app runs on iPad. 3 to 10 each.

### Notes for App Review

> Mietspiegel Check München calculates the local reference rent ("ortsübliche Vergleichsmiete") under the official 2025 rent index of the City of Munich. No login, no network access, no data collection. The app is not from the city; the rent index data is used with the City of Munich's written permission (available on request). Results are marked as informational and link to the city's official calculator.
