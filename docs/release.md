# Release builds

## Upload key

Create the upload key once and keep it outside the repository:

```bash
keytool -genkeypair -v -keystore ~/keys/blink-upload.jks -keyalg RSA \
  -keysize 4096 -validity 10000 -alias upload
```

Then create `android/key.properties` (ignored by git):

```properties
storeFile=/absolute/path/to/blink-upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Enrol the app in Play App Signing; Google holds the app signing key and
this key only signs uploads.

Without `key.properties`, release builds are signed with the debug key:
fine for testing, refused by Play.

## Build

```bash
scripts/check.sh
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

Upload `build/app/outputs/bundle/release/app-release.aab`. Keep
`build/symbols` for each release to symbolise Dart stack traces
(`flutter symbolize`). R8 mapping is in
`build/app/outputs/mapping/release/mapping.txt` and is included in the
bundle for Play to deobfuscate Java and Kotlin traces.
