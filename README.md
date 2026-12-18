# WashTag Monorepo

One repository for the WashTag laundry apps and shared Firebase backend.


```
apps/
  staff/      staff and admin Flutter app
  customer/   customer QR tracking Flutter app
firebase/      Firestore rules, indexes, rules tests, seed script
firebase.json
```

## Apps

- **Staff** — `apps/staff`, Android package `com.example.washtag`. Orders,
  pricing, payments, inventory, reports, settings, staff accounts.
- **Customer** — `apps/customer`, Android package
  `com.example.washtag.customer`. Scan or upload a claim slip QR, live order
  tracking, no account.

Both apps share the Firebase project `washtag-b1212` and can be installed side
by side on one device.

## Run

Each app is its own Flutter package. Run from its folder.

```powershell
cd apps/staff
flutter pub get
flutter run
```

```powershell
cd apps/customer
flutter pub get
flutter run
```

`flutter run` builds, installs, and launches on the selected Android device.
List devices with `flutter devices`, then target one with `-d <device-id>`.

## Web

Both apps support Chrome:

```powershell
cd apps/staff
flutter run -d chrome
```

```powershell
cd apps/customer
flutter run -d chrome
```

Web defaults to the real Firebase project. Staff web supports email/password
sign-in; Google sign-in stays mobile-only. To use host emulators from web, pass
`--dart-define=EMULATOR_HOST=localhost`.

Build static web output with `flutter build web` inside either app.

Physical devices use the real Firebase project. To use host emulators:

```powershell
flutter run -d <device-id> --dart-define=EMULATOR_HOST=192.168.1.20
```

## Firebase emulators

Start emulators and seed from the repository root:

```powershell
firebase emulators:start --only auth,firestore
npm --prefix firebase run seed
```

Debug apps on an Android emulator use `10.0.2.2`. Physical phones need the
computer LAN IP. Firestore uses port `8080`; staff authentication uses `9099`.

## Tests

```powershell
cd apps/staff
flutter analyze
flutter test
```

```powershell
cd apps/customer
flutter analyze
flutter test
```

See `apps/staff/README.md`, `apps/customer/README.md`, and
`TEST_TRACEABILITY.md` for details.
