# WashTag Test Traceability

Source: `WashTag_Test_Cases.md`. Levels used: unit, widget, Firestore Rules.
No production Firebase is touched. Services use `fake_cloud_firestore`; auth is
mocked with `mocktail`; camera/gallery use widget seams.

## How to run

```bash
flutter pub get
flutter analyze
flutter test                 # all unit + widget tests
flutter test test/unit
flutter test test/widget
```

Firestore Rules tests (starts its own emulator):

```bash
firebase emulators:exec --only firestore \
  "npm --prefix firebase test"
```

Integration tests are not committed. They need an Android/iOS device plus the
Auth/Firestore emulators, which are not available in this environment. The
automatable lower-level parts are covered by the unit/widget tests below; the
remaining end-to-end checks are listed under **Manual / not automatable**.

## Test cases

| ID | Level | File(s) | Test(s) | Reason / notes |
|---|---|---|---|---|
| WB-CUST001 | Rules + unit | `firebase/rules_test.js`, `test/order_lookup_test.dart`, `test/unit/tracking_privacy_test.dart` | `lets a visitor get one tracking doc by exact token`, `denies listing the tracking collection`, `denies an expired tracking token`, `returns the order matching the tracking token`, `public model exposes only minimal customer fields` | Rules prove exact-token/no-list; unit proves lookup and minimal public fields. |
| WB-CUST002 | Widget | `test/widget/tracking_screen_test.dart` | `shows live status and final price, then cancels listener` | Stream-driven update and `hasListener == false` after dispose. Full rebuild counting needs a device/DevTools; see manual. |
| BB-CUST001 | Widget | `test/widget/customer_and_login_test.dart`, `test/widget/customer_scan_upload_test.dart` | `renders without auth and navigates to scan/upload/login`, `valid scan navigates without auth` | Customer home has no auth provider; scanner is mocked via `scannerBuilder`. Real camera is manual. |
| BB-CUST002 | Widget | `test/widget/customer_scan_upload_test.dart` | `valid image shows confirmation and opens tracking`, `image without QR shows inline error` | `image_picker` and token decode are injected; real gallery picker is manual. |
| BB-CUST003 | Widget | `test/widget/customer_and_login_test.dart`, `test/widget/tracking_screen_test.dart` | `not-found screen offers scan and upload recovery`, `invalid token does not open tracking` | Covers invalid token and both recovery actions. Expired document is covered by rules. |
| BB-CUST004 | Widget | `test/widget/tracking_screen_test.dart` | `shows live status and final price, then cancels listener` | Fake stream emits washing then claimed/final; asserts cash note and final price. Real Firestore live update is manual/integration. |
| WB-STF001 | Unit | `test/order_creation_test.dart` | `creates order, tracking, number, and inventory movements atomically`, `clamps stock at zero and still creates the order` | Fake transaction verifies all writes. Forced-failure rollback cannot be proven with `fake_cloud_firestore`; manual/emulator only. |
| WB-STF002 | Unit | `test/order_creation_test.dart`, `test/unit/inventory_service_test.dart` | `clamps stock at zero and still creates the order`, `restock adds quantity and writes a restock movement`, `adjust count writes an adjustment movement with exact delta` | Non-negative deduction and movement-backed stock. Offline sync is manual. |
| BB-STF001 | Unit + widget | `test/unit/auth_service_test.dart`, `test/widget/customer_and_login_test.dart` | `active pre-registered staff is accepted`, `unregistered account is signed out with a clear error`, `deactivated account is denied`, `shows validation and auth errors`, `submits valid credentials to AuthProvider` | Auth checks are tested at service and login UI. Router redirect after Google sign-in is manual. |
| BB-STF002 | Unit + widget | `test/pricing_service_test.dart`, `test/order_creation_test.dart`, `test/widget/new_order_test.dart`, `test/widget/qr_slip_test.dart` | `8 kg is 2 load(s)`, `4.5 kg with one Downy pack estimates 145`, `8 kg shows 2 loads and ₱270...`, `renders order, QR code, print and share actions` | Calculation, form, creation, and QR widget. Print/share platform dialogs are manual. |
| BB-STF003 | Unit + widget | `test/order_creation_test.dart`, `test/widget/order_details_test.dart`, `test/widget/add_fee_test.dart`, `test/date_validation_test.dart` | `fees finalize the total and lock it`, `cannot claim until final and paid, then sets expiry`, `claimed order shows notice and hides fee editing`, `preset updates total and exposes finalize actions`, `past and equal timestamps are not valid pickups` | Finalization lock, claim gate, status history count, claimed notice, fee UI. Timestamp value assertions are not included; status entries are counted. |
| BB-STF004 | Unit + widget | `test/unit/inventory_service_test.dart`, `test/widget/inventory_test.dart` | `restock adds quantity and writes a restock movement`, `adjust count writes an adjustment movement with exact delta`, `shows low-stock badge and grouped items` | Stock math/history and low-stock UI. Item-details/restock screens are not separately widget-tested. |
| WB-ADM001 | Rules | `firebase/rules_test.js` | `lets staff read settings but not write them`, `lets admin write settings`, `does not let staff write users`, `lets admin add and deactivate staff` | Rules enforce role separation. Admin route guard is covered by production redirect logic only; no widget test. |
| WB-ADM002 | Unit | `test/unit/settings_propagation_test.dart` | `saved settings persist and drive new orders`, `historical order total is not mutated by settings changes` | New settings change new order totals/deduction; old order unchanged. |
| BB-ADM001 | Unit + widget | `test/unit/report_service_test.dart`, `test/widget/admin_reports_test.dart` | `sums orders, loads, paid cash, unpaid cash and supplies`, `dashboard counts stages and low-stock items`, `daily summary shows metrics and export entry`, `admin dashboard shows today metrics and low stock` | Aggregation and both screens; CSV share itself is manual. |
| BB-ADM002 | Unit + widget | `test/unit/staff_service_test.dart`, `test/unit/auth_service_test.dart`, `test/widget/staff_list_test.dart` | `adds a staff account keyed by lowercase email`, `rejects duplicate emails`, `deactivate and reactivate update active status`, `deactivated account is denied`, `shows staff, admin roles and inactive state` | Add/deactivate logic and list. Add-staff form submit is not separately widget-tested. |
| BB-ADM003 | Unit + widget | `test/unit/settings_propagation_test.dart`, `test/widget/settings_test.dart` | `saved settings persist and drive new orders`, `shows shop, pricing, brands, usage and presets` | Persistence/effect and display. Bottom-sheet editor interactions are not widget-tested. |
| FN-001 | Unit + widget | `test/pricing_service_test.dart`, `test/order_creation_test.dart`, `test/widget/new_order_test.dart`, `test/widget/qr_slip_test.dart` | `4.5 kg with one Downy pack estimates 145`, `8 kg shows 2 loads and ₱270...`, `renders order, QR code, print and share actions` | End-to-end through QR widget with fake backend. Printing/sharing is manual. |
| FN-002 | Widget | `test/widget/customer_and_login_test.dart`, `test/widget/customer_scan_upload_test.dart`, `test/widget/tracking_screen_test.dart` | `valid scan navigates without auth`, `valid image shows confirmation and opens tracking`, `shows live status and final price, then cancels listener` | No-login entry and live fake stream. Real camera + two-device live sync is manual/integration. |
| FN-003 | Unit + widget | `test/order_creation_test.dart`, `test/unit/inventory_service_test.dart`, `test/widget/inventory_test.dart` | `creates order, tracking, number, and inventory movements atomically`, `restock adds quantity and writes a restock movement`, `shows low-stock badge and grouped items` | Deduction, movement, low-stock UI. |
| FN-004 | Unit + widget | `test/widget/orders_list_test.dart`, `test/widget/add_fee_test.dart`, `test/order_creation_test.dart` | `All, Washing, Ready and Unpaid filters show matching orders`, `preset updates total and exposes finalize actions`, `cannot mark paid before the price is final`, `fees finalize the total and lock it` | Filters, fee UI and claim/payment gates. Cash metrics aggregation is unit-tested in `report_service_test.dart`. |
| FN-005 | Unit + widget | `test/unit/report_service_test.dart`, `test/widget/admin_reports_test.dart`, `test/widget/settings_test.dart`, `test/widget/staff_list_test.dart` | daily summary/dashboard tests, `shows shop, pricing, brands, usage and presets`, `shows staff, admin roles and inactive state` | Admin surfaces. Full admin end-to-end flow is manual. |
| NFN-001 | Rules + unit + widget | `firebase/rules_test.js`, `test/unit/tracking_privacy_test.dart`, `test/widget/tracking_screen_test.dart` | tracking get/list/expiry, `public model exposes only minimal customer fields`, `valid token...`, `shows live status...` | Public/private separation and masked fields. |
| NFN-002 | Manual | — | — | Offline persistence/reconnect cannot be automated without a device/emulator network toggle. Firestore offline cache is not enabled explicitly in app config beyond SDK defaults. |
| NFN-003 | Widget | `test/widget/orders_list_test.dart` | `All, Washing, Ready and Unpaid filters show matching orders` | Lazy list + cached stream are implemented. **Pagination beyond the 200-order query is not implemented**, so the pagination part of this case is not satisfied. Real-time latency is manual. |
| NFN-004 | Widget | `test/widget/usability_test.dart`, `test/widget/customer_and_login_test.dart` | `primary customer action has a 44dp+ touch target`, `customer home survives 1.3x text scaling and a small screen`, `renders without auth and navigates...` | Automates touch target, one-tap scan navigation, text scaling and small-screen layout. Real usability testing is manual. |
| NFN-005 | Widget + manual | `test/widget/qr_slip_test.dart`, `test/widget/usability_test.dart` | `renders order, QR code, print and share actions`, small-screen test | QR generation and layout are covered. PDF/printing, camera, gallery, and Android/iOS parity need devices. Lottie is not used by this app/spec. |

## Manual / not automatable

- **Real camera scan** (`mobile_scanner` platform camera) and camera permission denial on device. Widget tests inject a scanner builder.
- **Real gallery picker** and image decoding of a photographed slip. Widget test injects picker/decoder.
- **Google sign-in** with real Google account, SHA-1/SHA-256 and provider configuration.
- **Printing and sharing** (`Printing.layoutPdf`, share sheet) and PDF visual output.
- **Firestore transaction rollback on forced failure**: `fake_cloud_firestore` does not model rollback. Needs emulator/device integration.
- **Offline persistence and reconnect** (NFN-002): needs device/emulator network toggle and emulator restart checks.
- **Live two-device sync / real latency** (BB-CUST004, FN-002, NFN-003): needs emulator + two clients.
- **Pagination** (NFN-003): app currently limits to 200 orders; cursor pagination is not implemented, so this acceptance part is a known gap.
- **Add-staff form submit, settings editor sheets, item-details/restock screens**: service logic is tested; UI interactions remain manual.
- **Android/iOS visual/device checks** and Lottie animations. Lottie is not present in the app/spec.
