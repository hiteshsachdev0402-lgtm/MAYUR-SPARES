# MAYUR SPARES Android App

Flutter source project for a wholesale product catalogue with product photos, categories, prices, admin management, WhatsApp/system sharing and PDF catalogue export.

## Included
- Product catalogue with search and category filters
- Add, edit and delete products in Admin
- Add product photos from the phone gallery
- Wholesale price, product code, category and description
- Select multiple products
- Share selected product photos and details using Android's share sheet (choose WhatsApp)
- Generate and share a PDF catalogue of selected products
- Local on-device storage

## Create the Android project and run
This ZIP contains the Flutter app source. To generate the Android/Gradle wrapper files, you need Flutter installed:

1. Install Flutter SDK and Android Studio.
2. Extract this ZIP and open a terminal in the extracted `mayur_spares_app` folder.
3. Generate the native Android project files:
   ```bash
   flutter create --platforms=android .
   ```
4. Fetch packages and run:
   ```bash
   flutter pub get
   flutter run
   ```
5. Build the installable APK:
   ```bash
   flutter build apk --release
   ```
   APK output: `build/app/outputs/flutter-apk/app-release.apk`

## Admin PIN
The starter PIN is `1234`. Change the comparison in `lib/main.dart` before distributing the app.

## Important notes
- This starter stores catalogue data and images on this device only. It does not yet synchronize products between multiple phones.
- Sharing uses Android's share sheet. Select WhatsApp and then choose the customer/chat.
- Replace the text logo with the official MAYUR SPARES logo asset when available.
- The APK has not been compiled in this environment because Flutter/Android build tools are not installed here.


## Build APK automatically with GitHub Actions
The ZIP includes `.github/workflows/build-apk.yml`.
1. Create a GitHub repository and upload the extracted project files.
2. Open the repository's **Actions** tab.
3. Run **Build MAYUR SPARES APK** (or push to `main`).
4. When the workflow finishes, open its run and download the artifact named `mayur-spares-android-apk`.
5. Extract the artifact and install `app-release.apk` on Android devices. On each device, allow installation from the browser/file manager if Android asks.

This workflow compiles the APK on GitHub's Android build environment. It does not publish the app to Google Play.
