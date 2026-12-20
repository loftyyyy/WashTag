# WashTag Customer

Customer-only Flutter app for WashTag laundry shops. Customers scan or upload
the QR code on a claim slip and follow the order live. There is no account or
login. Invalid or unknown codes open an Order not found screen.

## Stack

- Flutter (Android first), Dart
- Firebase Cloud Firestore only
- `provider`, `go_router`
- `mobile_scanner`, `image_picker`, `url_launcher`, `intl`
- Bundled Manrope, Hanken Grotesk, and Source Code Pro fonts; same WashTag
  tokens as the staff app

## Project layout

```
lib/
  app/          router, theme, splash
  core/         tracking model, services, utils, shared widgets
  features/
    home/       customer home
    scan/       camera QR scan
    upload/     gallery QR upload
    tracking/   live order tracking, not found
test/           unit and widget tests
```

## Firebase project

This app uses the shared WashTag Firebase project, **`washtag-b1212`**,
through its own Firebase app registrations:

- Android package: `com.example.washtag.customer`
- iOS bundle ID: `com.example.washtag.customer`

Both apps can be installed side by side on one device. This app only reads
`public/shop` and `tracking/{token}`.

`android/app/google-services.json` and `lib/firebase_options.dart` are
committed. To point this app at another Firebase project:

```bash
firebase apps:create android "WashTag Customer" \
  --package-name com.example.washtag.customer --project <project-id>
firebase apps:sdkconfig ANDROID <app-id> -o android/app/google-services.json
flutterfire configure --project=<project-id> --platforms=android
```

## Run locally with the Firebase Emulator Suite

The seed script and emulator config live at the monorepo root.

```bash
# monorepo root, terminal 1
firebase emulators:start --only firestore

# monorepo root, terminal 2, first run only
npm --prefix firebase run seed

# monorepo root/apps/customer, terminal 3
flutter pub get
flutter run
```

Debug builds pick the emulator automatically:

- Android emulator: `10.0.2.2:8080`
- iOS simulator/desktop: `localhost`
- Physical phone: real Firebase project. Override with
  `flutter run --dart-define=EMULATOR_HOST=192.168.1.20` to use host emulators.

Emulator data is separate from the Firebase Console.

## Web

Chrome is supported:

```bash
flutter run -d chrome
```

Web uses the real Firebase project by default. Pass
`--dart-define=EMULATOR_HOST=localhost` to use host emulators.

## Tests

```bash
flutter analyze
flutter test
```

Widget tests cover the home entry points, camera scan, gallery upload, live
tracking privacy, and small-screen text scaling. No backend rules test lives
here; the shared Firestore rules are tested from the monorepo root.

## Build

```bash
flutter build apk --debug
```

iOS project is included but was not built on this Windows machine.
