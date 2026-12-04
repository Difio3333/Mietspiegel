# Release signing: create the upload key

Google Play only accepts app bundles signed with your own key. With **Play App Signing** (the default for new apps) there are two keys:

- **App signing key:** Google creates and keeps it, and signs the app that users download.
- **Upload key:** you create it here. You sign every bundle you upload with it, so Google knows it comes from you.

If you lose the upload key, Google can reset it, but that takes a few days and you can't publish updates until then. So back it up (step 4).

The build is already set up: `app/android/app/build.gradle.kts` reads `app/android/key.properties`. You only need to create two files.

## 1. Create the key file

Open PowerShell and run:

```powershell
New-Item -ItemType Directory -Force "$HOME\keys"
keytool -genkeypair -v -keystore "$HOME\keys\mietcheck-upload.jks" -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

`keytool` comes with Java (already installed: Eclipse Adoptium JDK 21).

It asks:

1. **Keystore password:** choose a long password and type it twice. Use a password manager.
2. **First and last name, organizational unit, organization, city, state, country code:** these go into the certificate. Nobody sees them in the Play Store. Name, `München`, `Bayern` and `DE` are enough; you can press Enter for the rest.
3. **"Is CN=… correct?":** type `ja` (or `yes`, depending on the language keytool uses).

With PKCS12 there is no separate key password; the key uses the keystore password.

The key file is **outside** the project folder on purpose, so it can never end up in git.

## 2. Create key.properties

Create the file `app\android\key.properties` with this content (use your password, and forward slashes in the path):

```properties
storeFile=C:/Users/frido/keys/mietcheck-upload.jks
storePassword=YOUR_PASSWORD
keyAlias=upload
keyPassword=YOUR_PASSWORD
```

Both passwords are the same (see step 1). This file is ignored by git (`app/android/.gitignore`). Never commit it or send it to anyone.

## 3. Check it

Double-click `build_aab.cmd` in the project folder. It builds `app\build\app\outputs\bundle\release\app-release.aab` and opens the folder. This is the file you upload to Play.

To confirm it is signed with your key and not the debug key:

```powershell
keytool -printcert -jarfile app\build\app\outputs\bundle\release\app-release.aab
```

The owner should show your name, not `CN=Android Debug`.

`build_apk.cmd` now also signs with the upload key. Because the debug-signed app on your phone has a different signature, uninstall it once before installing the newly signed APK.

## 4. Back up

Keep copies of **both** in at least two places other than this PC, such as a password manager that stores files, or an encrypted USB stick:

- `C:\Users\frido\keys\mietcheck-upload.jks`
- the password

Do not put them in the (future public) GitHub repository or an unencrypted cloud folder.

## 5. In the Play Console

When you create the app and upload the first bundle to a testing track, Play offers **Play App Signing**. Accept the default ("Let Google create and manage my app signing key"). Nothing else is needed.

The app ID is `pt.lottiscry.mietcheck`. It is fixed after the first upload.

## Each new release

1. Raise the version in `app/pubspec.yaml`, e.g. `0.1.0+1` → `0.1.1+2`. The number after `+` (the version code) must be higher than every earlier upload.
2. Double-click `build_aab.cmd`.
3. Upload the `.aab` in the Play Console.
