# WashTag Staff Test Traceability

Source: `WashTag_Test_Cases.md`. This file covers the staff/admin app and the
shared Firestore rules. Customer-screen tests moved to `../WashTag-customer`.

No production Firebase is touched. Services use `fake_cloud_firestore`; auth is
mocked with `mocktail`; camera/gallery use widget seams.

## How to run

```bash
flutter pub get
flutter analyze
flutter test
flutter test test/unit
flutter test test/widget
```

Firestore Rules tests (starts its own emulator):

```bash
firebase emulators:exec --only firestore \
  "npm --prefix firebase test"
```

Integration tests are not committed. They need an Android/iOS device plus the
Auth/Firestore emulators, which are not available in this environment.

## Test cases

| ID | Level | File(s) | Test(s) | Reason / notes |
|---|---|---|---|---|
| WB-CUST001 | Rules | `firebase/rules_test.js` | exact-token get, list denial, expired token denial, visitor order denial | Shared backend rules; customer UI tests live in the customer repo. |
| WB-STF001 | Unit | `test/order_creation_test.dart` | `creates order, tracking, number, and inventory movements atomically`, `clamps stock at zero and still creates the order` | Fake transaction verifies all writes. Forced-failure rollback needs emulator/device. |
| WB-STF002 | Unit | `test/order_creation_test.dart`, `test/unit/inventory_service_test.dart` | stock clamp, restock movement, adjustment delta | Movement-backed stock. Offline sync is manual. |
| BB-STF001 | Unit + widget | `test/unit/auth_service_test.dart`, `test/widget/login_screen_test.dart` | active/unregistered/deactivated auth, login validation, credential submit | Auth service and login UI. Router redirect after Google sign-in is manual. |
| BB-STF002 | Unit + widget | `test/pricing_service_test.dart`, `test/order_creation_test.dart`, `test/widget/new_order_test.dart`, `test/widget/qr_slip_test.dart` | load math, ₱145 estimate, 8 kg/2 loads, QR slip render | Print/share platform dialogs are manual. |
| BB-STF003 | Unit + widget | `test/order_creation_test.dart`, `test/widget/order_details_test.dart`, `test/widget/add_fee_test.dart`, `test/date_validation_test.dart` | fee lock, claim gate, claimed notice, fee presets, pickup validation | Status confirmation is covered in `orders_list_test.dart`. |
| BB-STF004 | Unit + widget | `test/unit/inventory_service_test.dart`, `test/widget/inventory_test.dart` | restock, adjust, audit attribution, low-stock UI | Item-details/restock interactions are not separately widget-tested. |
| WB-ADM001 | Rules | `firebase/rules_test.js` | staff cannot write settings/users; admin can | Role separation in rules. |
| WB-ADM002 | Unit | `test/unit/settings_propagation_test.dart` | saved settings drive new orders; old totals stay fixed | Settings propagation. |
| BB-ADM001 | Unit + widget | `test/unit/report_service_test.dart`, `test/widget/admin_reports_test.dart` | daily/weekly/monthly/custom aggregation, dashboard, export entry | CSV share itself is manual. |
| BB-ADM002 | Unit + widget | `test/unit/staff_service_test.dart`, `test/unit/auth_service_test.dart`, `test/widget/staff_list_test.dart` | add/duplicate/deactivate staff, role list | Add-staff form submit is manual. |
| BB-ADM003 | Unit + widget | `test/unit/settings_propagation_test.dart`, `test/widget/settings_test.dart` | persistence, shop/pricing/brand/usage display | Bottom-sheet editors are manual. |
| FN-001 | Unit + widget | `test/pricing_service_test.dart`, `test/order_creation_test.dart`, `test/widget/new_order_test.dart`, `test/widget/qr_slip_test.dart` | pricing, creation, QR slip | Printing/sharing is manual. |
| FN-003 | Unit + widget | `test/order_creation_test.dart`, `test/unit/inventory_service_test.dart`, `test/widget/inventory_test.dart` | deduction, movement, low-stock UI | Inventory audit screen also covered. |
| FN-004 | Unit + widget | `test/widget/orders_list_test.dart`, `test/widget/add_fee_test.dart`, `test/order_creation_test.dart` | filters, fee UI, claim/payment gates, confirmation dialog | Cash aggregation is unit-tested. |
| FN-005 | Unit + widget | `test/unit/report_service_test.dart`, `test/widget/admin_reports_test.dart`, `test/widget/settings_test.dart`, `test/widget/staff_list_test.dart` | summary/dashboard/settings/staff surfaces | Full admin end-to-end remains manual. |
| NFN-003 | Widget | `test/widget/orders_list_test.dart` | filters and status confirmation | Pagination beyond the 200-order query is not implemented. |
| NFN-005 | Widget | `test/widget/qr_slip_test.dart` | QR render/actions | Printing and real devices are manual. |

## Manual / not automatable

- **Google sign-in** with a real account, SHA fingerprints, and provider setup.
- **Printing and sharing** and PDF visual output.
- **Firestore transaction rollback on forced failure**.
- **Offline persistence and reconnect**.
- **Live customer sync**: verify in the customer app against the same emulator.
- **Pagination**: app limits to 200 orders; cursor pagination is not implemented.
- **Add-staff form, settings editors, item details/restock screens**.
- **Android/iOS visual and device checks**.
