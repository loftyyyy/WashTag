# WashTag build plan

Source of truth: `context.md`. Build order follows section 11.

## Phase 0 — Foundation setup

- [x] Read `context.md`, copy it into the repository root.
- [x] Start from the existing Flutter scaffold (`washtag`).
- [x] Add packages from section 2; configure FlutterFire for project `washtag-b1212`.
- [x] Add Firebase config (`firebase.json`, `.firebaserc`, emulator ports), debug SHA-1/SHA-256, Google provider confirmed.
- [x] `lib/app/theme.dart` (Inter, tokens from section 9) and shared widgets.
- [x] Router with customer/staff/admin route guards.
- [x] `AuthService` + `AuthProvider`: email/password, Google, pre-registration check, deactivation handling.
- [x] `users` model, `ShopSettings` model/service, seed script (first admin, demo staff, settings, inventory).
- [x] Staff accounts list, Add staff, admin route protection.
- [x] Tests + `flutter analyze` clean.

## Phase 1 — Orders core

- [x] Pure `PricingService`: loads, wash price, add-ons, softener, estimated/final total.
- [x] `TrackingTokenService` (32 hex chars, `Random.secure()`).
- [x] `Masking` and `Formatters` (peso, dates).
- [x] `OrderService.createOrder` transaction: counter, order, tracking doc, inventory deduction + movements.
- [x] Softener picker, New order, QR slip (print/share), Orders list, Order details, status history.
- [x] Tests: weight conversions (0.1/7.0/7.1/8/14.0/14.1), pricing, token, masking, creation transaction with `fake_cloud_firestore`.
- [x] `flutter analyze`, `flutter test`.

## Phase 2 — Customer flow & security

- [x] Home, scan (`mobile_scanner`), upload (`image_picker` + `analyzeImage`), tracking (live), not found.
- [x] `firestore.rules` exactly per section 8, `firebase/firestore.indexes.json`.
- [x] Emulator rules tests: tracking get-by-token allowed, list denied, expired denied, visitor cannot read orders, staff can, non-admin cannot write settings/users.
- [x] Seed script verified against Auth + Firestore emulators.

## Phase 3 — Price, payment, claim

- [x] Extra fees (presets/custom), save vs save+finalize, lock after final.
- [x] Mark cash paid (only after final), claim gate (final + paid).
- [x] Pickup estimate edit, customer price tags.
- [x] Tests for finalization, lock, payment gate, claim gate, tracking expiry.

## Phase 4 — Inventory & reports

- [x] Inventory list/grouping, low stock, item details + history.
- [x] Restock existing/new, adjust count (movement-backed).
- [x] Daily summary (7-day bars, supplies used, CSV export for admin).
- [x] Admin dashboard and Settings editors (shop, prices, brands, usage/turnaround, fee presets).
- [x] Inventory transaction sides tested through order creation (deduction + movement, clamp at zero).

## Phase 5 — Polish & delivery

- [x] Empty/loading/error states on all data screens.
- [x] README setup + demo script; demo seed data.
- [x] Full acceptance pass; `flutter analyze` clean; `flutter test` 29 passing.
- [x] Rules tests 18 passing.
- [x] On-device smoke run (headless Android emulator): customer home, admin
  login, 4.5 kg + Downy order (₱145), fixed fee finalization (₱175), cash
  payment, claimed, QR upload tracking by token, inventory deduction, restock,
  daily summary, staff login with staff-only navigation.
- [x] iOS platform folder and Firebase options added (not built on Windows).
- [x] Final commits made; see `git log --oneline`.

## Notes

- Firebase project `washtag-b1212` is configured; debug SHA-1/SHA-256 added via Firebase CLI; Google provider is enabled.
- An Android AVD `washtag` was created locally for verification (not committed).
- Emulator Suite auth/firestore are running locally for the smoke test.
- iOS was generated but cannot be built on Windows; Android is verified.

## Post-build fixes

- Physical-device debug builds now use real Firebase; only simulators use host
  emulators unless `EMULATOR_HOST` is set. This fixes Google sign-in reporting a
  false network error.
- Unregistered Google accounts are signed out of both Firebase and Google and
  get a message naming the rejected email. `flutter test` now has 38 tests.
- Staff screens have a log-out action in the app bar.
- Inventory streams are cached per screen so softener quantity steppers and
  weight changes do not reload the list.
- Past pickup estimates are rejected in both UI and `OrderService`.
- Adjust-count dialog owns its controllers; inventory adjustment no longer
  disposes text controllers while the dialog is still mounted.
- Page headings and app-bar titles are larger through the shared theme.
- Order filtering keeps one Firestore stream; changing chips no longer resets
  the list to a full-screen loading state.
- New Order weight is directly editable (0.1–100 kg, one decimal) with the +/-
  buttons kept for fine steps.
- README documents Firestore paths and the emulator/real-project data split;
  no local orders database exists.
- Performance pass: orders list uses lazy `ListView.builder`; details, fee,
  restock, settings, and QR-slip screens cache their Firestore streams; daily
  summary and dashboard queries run in parallel. `flutter test` has 39 tests.
