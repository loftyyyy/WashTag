# WashTag Staff

WashTag Staff is the Flutter + Firebase app for laundry shop staff and admins in
Davao City. Staff create orders, price by load, finalize a drying fee, take
cash, and manage detergent, bleach, and softener inventory.

Customers use the separate **WashTag Customer** app in `../customer`.
This app contains no customer screens or routes.

## Stack

- Flutter (Android first), Dart
- Firebase Authentication (email/password and Google), Cloud Firestore, Security Rules
- `provider`, `go_router`
- `mobile_scanner`, `image_picker`, `qr_flutter`, `pdf`, `printing`, `share_plus`, `intl`
- No Cloud Functions, no push notifications, no online payments.

## Design

- Brand typography is bundled with the app: **Manrope** for headings and KPI
  metrics, **Hanken Grotesk** for UI text, **Source Code Pro** for order IDs.
  No runtime font downloads.
- `lib/app/theme.dart` owns the shared palette, type hierarchy, cards, inputs,
  buttons, and status-pill styling. Metrics use tabular figures for alignment.
- `lib/app/icons.dart` centralizes **Material Symbols Outlined** icon tokens.

## Project layout

```
lib/
  app/          theme, router
  core/         models, services, utils, shared widgets
  features/
    auth/       staff login only
    orders/     list, new order, softener picker, QR slip, details, fees
    inventory/  list, item details, restock
    reports/    summary (daily, weekly, monthly, custom range)
    admin/      dashboard, staff accounts, add staff, settings, inventory audit
test/           unit and widget tests
firebase/       rules, indexes source, rules tests, seed script
```

## Firebase project

The app is configured for the Firebase project **`washtag-b1212`**
(`android/app/google-services.json` and `lib/firebase_options.dart` are
committed). The customer app uses the same project with its own
`com.example.washtag.customer` app registrations, so both apps can be installed
side by side.

To use another project:

```bash
firebase login
flutterfire configure --project=<your-project-id> --platforms=android
```

Then enable these sign-in providers in Firebase Console → Authentication:

1. Email/Password (for the seeded demo accounts and accounts you create in the
   Firebase Console or with the Firebase Admin SDK).
2. Google (the OAuth web client is set in `lib/core/services/auth_service.dart`;
   override with `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` if you use another
   project).

The Android debug SHA-1 and SHA-256 are already registered on the project. If
you use a different signing key, add its fingerprints:

```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
firebase apps:android:sha:create <appId> <SHA-1>
```

## Run locally with the Firebase Emulator Suite

Requirements: Flutter, Node, Java, Firebase CLI, FlutterFire CLI.

```bash
flutter pub get
cd firebase && npm install && cd ..

# terminal 1
firebase emulators:start --only auth,firestore

# terminal 2 - first run only (creates admin, staff, settings, inventory)
npm --prefix firebase run seed

# terminal 3
flutter run
```

Debug builds pick their backend automatically:

- Android emulator: `10.0.2.2:9099` (Auth) and `10.0.2.2:8080` (Firestore)
- iOS simulator, desktop, web: `localhost`
- Physical phone: the real Firebase project, because emulator host addresses do
  not reach your computer. To test against host emulators from a phone, pass
  your computer's LAN IP:
  `flutter run --dart-define=EMULATOR_HOST=192.168.1.20`

A physical device using the real project needs the real project seeded and the
Firestore rules deployed (see below).

Emulator UI: <http://localhost:4000>

The app opens on the staff login screen. There is no customer interface here;
customer tracking lives in the separate customer app.

Chrome is supported with `flutter run -d chrome`. Web uses email/password only;
Google sign-in remains mobile-only. Staff added through **Add staff** have no
Firebase Auth account: they sign in with Google on mobile, and cannot use web
until an email/password account exists for their email in Firebase Auth (create
it in the Firebase Console or with the Firebase Admin SDK).

Seeded demo accounts:

| Role | Email | Password |
|---|---|---|
| Admin | `admin@washtag.app` | `admin12345` |
| Staff | `staff@washtag.app` | `staff12345` |

Change these passwords before using a real project. Admin-created staff sign in
with Google on mobile; **Add staff** does not create a Firebase Auth account, so
email/password sign-in only works for accounts that already exist in Firebase
Auth (the seed script creates the demo ones).

## Where data lives

There is no local database. All app data is in Cloud Firestore:

- `orders/{orderId}` — full private order, staff/admin only.
- `orders/{orderId}/statusHistory` — status changes.
- `tracking/{token}` — public customer copy read by the separate customer app,
  readable only by exact token.
- `inventoryItems` and `inventoryItems/{id}/stockMovements` — each movement
  stores reason, delta, item context, staff name/email/role, and timestamp.
- `users`, `settings/shop`, `counters/orders`, and `public/shop`.

Debug builds on a physical device use the real Firebase project. Debug builds
on an emulator/simulator use the Firebase Emulator Suite, whose data is separate
from the Firebase Console and is lost when the emulator stops. The console looks
empty if orders were created against the emulator.

To see emulator data, open <http://localhost:4000/firestore> while the emulator
runs. To create real data, make sure the real project is seeded and the rules
are deployed, install the app on a physical device, and create an order. No
migration is needed; the code already writes to Firestore.

## Seed a real Firebase project

Download a service account JSON (Project settings → Service accounts), then:

```bash
$env:GOOGLE_APPLICATION_CREDENTIALS = "C:\path\service-account.json"   # PowerShell
npm --prefix firebase run seed:prod
firebase deploy --only firestore:rules,firestore:indexes
```

The seed script only creates `settings/shop`, the public shop card, the first
admin, a demo staff account, and inventory items that do not already exist. It
also creates the auth accounts for the demo users.

## Tests

```bash
flutter analyze
flutter test                 # all unit + widget tests
flutter test test/unit
flutter test test/widget

# Firestore rules tests (starts and stops its own emulator;
# stop a running emulator:start first to avoid the port clash)
firebase emulators:exec --only firestore "npm --prefix firebase test"
```

See `TEST_TRACEABILITY.md` for the staff-side mapping. Customer flow tests live
in `../customer`. Integration-level checks that need a physical device
or the emulator network toggle are listed there as manual.

Rules tests prove:

- a visitor can `get` one `tracking/{token}` document but cannot list the collection,
- expired tokens cannot be read,
- visitors cannot read `orders`,
- active staff can read/write orders and inventory, deactivated staff cannot,
- staff cannot write settings or users; admin can,
- orders cannot be created without a 32-char tracking token and cannot change it.

## Demo script

1. **Start** the emulators and seed data, then `flutter run`.
2. Sign in as admin (`admin@washtag.app` / `admin12345`). The admin dashboard opens.
3. Open **Orders → New order**. Enter a name and contact number, set weight to
   **4.5 kg** (pill shows 1 load), choose **Downy x1**, tap
   **Create order and QR slip**. The estimated total is **₱145**.
4. On the QR slip, tap **Share as image** or **Print slip**. Tap **Done**.
5. Open **Order details**. Tap **Add extra fee**, select
   **Thick items drying fee ₱30**, and tap **Save and finalize price**.
   The total becomes **₱175** and is locked.
6. Tap **Mark as paid (cash)**, then move the order through
   **Washing → Drying → Ready for pickup → Mark claimed**. Every status change
   asks for confirmation before it reaches the customer app.
7. **Inventory**: the 4.5 kg order deducted 100 ml detergent and 1 Downy pack.
   Open **Inventory → Laundry detergent → Restock**, add 1000 ml, and check the
   stock history. Use **Adjust count** to set an absolute count; both write a
   stock movement.
8. **Inventory audit log**: admin opens it from the history icon on Inventory
   or the **Inventory audit log** button on the Dashboard. Every restock,
   adjustment, and order deduction shows the item, delta, reason, staff
   name/email/role, timestamp, and note.
9. **Dashboard / Summary**: admin sees orders, cash collected, cash due, low
   stock, and orders by status. The summary supports **Daily**, **Weekly**,
   **Monthly**, and **Custom** ranges; custom has a date-range picker plus
   **Last 30 days**, **Last 90 days**, and **This year** presets. Revenue
   buckets adapt to the range, and admin can **Export** a range-aware CSV.
   Staff can open the same summary from the bar-chart icon in the Orders header
   (export stays admin-only).
10. **Settings**: edit the shop name, prices, softener brand prices, usage
    rules/turnaround, and fee presets using the pencil icons.
11. **Staff accounts**: add a staff email, deactivate/reactivate it. A
    deactivated account is signed out and cannot read orders.
12. **Customer app**: open `../customer`, scan or upload the QR slip,
    and watch each confirmed status change appear live.

## Business rules enforced in code

- `loads = ceil(weightKg / maxKgPerLoad)`, minimum 1 when weight > 0. A partly
  filled extra load is charged in full. Defaults ₱135 per load, 7 kg per load.
- The total is final only after staff finalize it; afterwards fees and totals are
  locked.
- Claiming requires `priceFinal == true` and `paymentStatus == 'paid'`.
- Cash only: `paymentNote` is always `cash_at_pickup`; there is no payment UI.
- The customer app reads `tracking/{token}` without an account. That collection
  is readable only by exact token and cannot be listed.
- Every order/tracking change is written in one transaction; order creation also
  writes the counter, inventory deductions, and stock movements in that same
  transaction.
- Every order status transition requires explicit staff confirmation before the
  transaction runs.
- Inventory quantities change only through restock/adjust/order transactions
  that also write a `stockMovements` document with the actor and timestamp. The
  admin inventory audit log reads these records across all items.
- Only pre-registered, active users can use staff/admin screens.

## iOS

An `ios/` project is included and FlutterFire generated iOS options for the
same Firebase project. On macOS:

```bash
cd ios && pod install && cd ..
flutter run -d <iphone>
```

The Google URL scheme and camera/photo usage descriptions are set in
`ios/Runner/Info.plist`. iOS was not built or tested in this Windows
environment; Android is the verified target.

## Notes

- The QR URL uses the placeholder domain `https://washtag.app/t/<token>`; it does
  not need to resolve. The app extracts the token from the URL or a bare
  32-char hex string.
- `settings/shop` is staff-only. A sanitized `public/shop` document (name and
  phone) powers the separate customer app.
- Google sign-in requires the Google provider enabled plus the signing SHA-1.
  Email/password works without Google.
