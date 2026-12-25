# WashTag Monorepo

WashTag is a laundry-shop system with two Flutter apps sharing one Firebase
backend.

Staff create orders and print a QR claim slip. Customers scan that slip to
follow the order live, with no account. The customer app reads one public
`tracking/{token}` document. The staff app writes orders, inventory, settings,
and that public tracking copy in Firestore transactions.

## Repository layout

```
apps/
  staff/      Staff and admin Flutter app
  customer/   Customer QR tracking Flutter app
firebase/     Firestore rules, indexes, rules tests, seed script
firebase.json
```

## Apps

| App | Folder | Android package | Launcher label |
|---|---|---|---|
| Staff | `apps/staff` | `com.example.washtag` | `WashTag - Staff` |
| Customer | `apps/customer` | `com.example.washtag.customer` | `WashTag - Customer` |

- **Staff** covers orders, pricing, payments, inventory, reports, settings,
  and staff accounts.
- **Customer** scans or uploads a claim slip QR and follows the order live.
  Invalid or unknown codes open an Order not found screen.

Both apps share the WashTag design tokens and bundled Manrope, Hanken Grotesk,
and Source Code Pro fonts. They use the Firebase project `washtag-b1212` and
can be installed side by side on one device.

## Run

Each app is its own Flutter package. Run commands from inside its folder.

### Android device or emulator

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

### Chrome (web)

```powershell
cd apps/staff
flutter run -d chrome
```

```powershell
cd apps/customer
flutter run -d chrome
```

Web defaults to the real Firebase project. Staff web signs in with
email/password only; Google sign-in stays mobile-only. Staff added in the app
sign in with Google on mobile and need a Firebase Auth email/password account
to use web.

Build static web output with `flutter build web` inside either app.

## Firebase emulators

Start the emulators and seed demo data from the repository root:

```powershell
firebase emulators:start --only auth,firestore
npm --prefix firebase run seed
```

Physical devices use the real Firebase project by default. To point one at
host emulators, pass the computer's LAN IP:

```powershell
flutter run -d <device-id> --dart-define=EMULATOR_HOST=192.168.1.20
```

- Android emulators reach the host at `10.0.2.2`.
- Firestore uses port `8080`; staff authentication uses port `9099`.
- Web can use host emulators with `--dart-define=EMULATOR_HOST=localhost`.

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

Firestore rules tests start and stop their own emulator:

```powershell
firebase emulators:exec --only firestore "npm --prefix firebase test"
```

See `apps/staff/README.md`, `apps/customer/README.md`, and
`TEST_TRACEABILITY.md` for details.

## Dependencies beyond core stack

`context.md` section 2 lists the core packages. These extras are still needed:

- `device_info_plus` (both apps): debug builds use it to detect a physical
  phone so emulator hosts only apply on simulators/emulators.
- `material_symbols_icons` (staff): backs the centralized `AppIcons` tokens.
- `path_provider` (staff): temporary CSV and PNG files for sharing on mobile.
- `url_launcher` (both apps): **Call shop** in customer tracking and **Call
  customer** on staff order details.
- `cupertino_icons` (both apps): Flutter template default icon font.
- Dev/test only: `fake_cloud_firestore`, `mocktail`, `flutter_lints`.

## Project docs

| File | Contents |
|---|---|
| `PRESENTATION_OUTLINE.md` | 14-slide deck outline |
| `VIDEO_PRESENTATION_SCRIPT.md` | Spoken script with screen and demo cues |
| `WashTag_Architecture.png` | App, Firestore, and security boundary diagram |
| `WashTag_Firestore_Rules_Flow.png` | Rules flow derived from `firebase/firestore.rules` |
| `WashTag_Test_Cases.md` | Test case inventory |
| `TEST_TRACEABILITY.md` | Requirement-to-test mapping |
| `DECISIONS.md` | Design and implementation decisions |
