# WashTag Monorepo

One repository for the WashTag laundry apps and shared Firebase backend.

```
apps/
  staff/      staff and admin Flutter app
  customer/   customer QR tracking Flutter app
firebase/      Firestore rules, indexes, rules tests, seed script
firebase.json
```

Customers scan the QR slip printed by staff. The customer app reads a single
public `tracking/{token}` document and never needs an account. Staff run the
shop from the staff app, which writes orders, inventory, settings, and the
public tracking copy in Firestore transactions.

## Apps

- **Staff** — `apps/staff`, Android package `com.example.washtag`, launcher
  label `WashTag - Staff`. Orders, pricing, payments, inventory, reports,
  settings, staff accounts.
- **Customer** — `apps/customer`, Android package
  `com.example.washtag.customer`, launcher label `WashTag - Customer`. Scan or
  upload a claim slip QR, live order tracking, no account. Invalid or unknown
  codes open an Order not found screen.

Both apps share the WashTag design tokens and bundled Manrope, Hanken Grotesk,
and Source Code Pro fonts. They use the Firebase project `washtag-b1212` and
can be installed side by side on one device.

### Extra packages beyond the core stack

`context.md` section 2 lists the core packages. These extras are still needed:

- `device_info_plus` (both apps): debug builds use it to detect a physical phone
  so emulator hosts only apply on simulators/emulators.
- `material_symbols_icons` (staff): backs the centralized `AppIcons` tokens.
- `path_provider` (staff): temporary CSV and PNG files for sharing on mobile.
- `url_launcher` (both apps): **Call shop** in customer tracking and **Call
  customer** on staff order details.
- `cupertino_icons` (both apps): Flutter template default icon font.
- Dev/test only: `fake_cloud_firestore`, `mocktail`, `flutter_lints`.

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

Web defaults to the real Firebase project. Staff web signs in with email and
password only; Google sign-in stays mobile-only. Staff added in the app sign in
with Google on mobile and need a Firebase Auth email/password account to use
web. To use host emulators from web, pass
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

## Project docs

- `PRESENTATION_OUTLINE.md` — 14-slide deck outline.
- `VIDEO_PRESENTATION_SCRIPT.md` — spoken script with screen and demo cues.
- `WashTag_Architecture.png` — app, Firestore, and security boundary diagram.
- `WashTag_Firestore_Rules_Flow.png` — rules flow derived from
  `firebase/firestore.rules`.
- `WashTag_Test_Cases.md` and `TEST_TRACEABILITY.md` — test inventory and
  requirement mapping.
- `DECISIONS.md` — design and implementation decisions.

