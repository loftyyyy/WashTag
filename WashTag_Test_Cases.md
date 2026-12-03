# WashTag — Test Cases

**System:** WashTag: A QR-Based Laundry Order Tracker and Detergent Inventory System
**Source:** Section XI (Test Case), *Jornadal_3rdWrittenExamination.pdf*
**Course:** CCE106/L – Applications Development and Emerging Technologies
**Total test cases:** 27

> **Actual Result** and **Status** columns in the original document are blank. Every case below is therefore marked `Pending`.

---

## Index

| Group | IDs | Count |
|---|---|---|
| Customer White-Box | WB-CUST001 – WB-CUST002 | 2 |
| Customer Black-Box | BB-CUST001 – BB-CUST004 | 4 |
| Staff White-Box | WB-STF001 – WB-STF002 | 2 |
| Staff Black-Box | BB-STF001 – BB-STF004 | 4 |
| Admin White-Box | WB-ADM001 – WB-ADM002 | 2 |
| Admin Black-Box | BB-ADM001 – BB-ADM003 | 3 |
| Functional | FN-001 – FN-005 | 5 |
| Non-Functional | NFN-001 – NFN-005 | 5 |

---

# 1. Customer White-Box Test Cases

## WB-CUST001 — Public Tracking Token Isolation & Rules

**Objective:** Verify that public tracking reads only by exact non-guessable token and exposes only minimal customer fields.

**Preconditions:**
- Tracking record exists in the separate public tracking collection with a random token.
- Firestore Security Rules / emulator tests are active.

**Steps:**
1. Query the public tracking collection using a valid exact token.
2. Attempt a collection list/enumeration query or query with a guessable order number.
3. Inspect returned document fields.

**Expected Result:**
- Exact-token lookup returns only minimal public tracking data (e.g., first name, order status, estimate, price).
- Listing or guessing order numbers is denied by security rules.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## WB-CUST002 — Real-Time Stream Listener & Rebuild Scope

**Objective:** Verify that Firestore real-time listeners update tracking state cleanly without unnecessary full-screen rebuilds.

**Preconditions:**
- Active real-time listener is attached to the order's tracking document.
- Provider state management is initialized.

**Steps:**
1. Trigger a document status update in Firestore/emulator.
2. Trace Provider notification and widget rebuild behavior.
3. Close the tracking screen and verify listener cleanup.

**Expected Result:**
- Tracking UI reflects the new stage/price immediately.
- Widget rebuilds remain scoped/minimal, and listeners are properly disposed when leaving the screen.

**Actual Result:** _Pending_
**Status:** _Pending_

---

# 2. Customer Black-Box Test Cases

## BB-CUST001 — No-Login QR Camera Scan

**Objective:** Verify that a customer can open a laundry order by scanning a valid QR claim slip without logging in.

**Preconditions:**
- App is launched on the Customer Home screen.
- Customer has a valid claim slip with a QR code.
- Camera access is available.

**Steps:**
1. Tap Scan QR code on the home screen.
2. Align the QR code inside the camera frame.
3. Observe the screen transition.

**Expected Result:**
- No login or account is required.
- App automatically reads the QR code and opens the Order Tracking screen with order details, progress stages, estimated pickup time, and price.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## BB-CUST002 — QR Image Upload from Gallery

**Objective:** Verify that a customer can track an order by uploading a photo or screenshot of a QR claim slip.

**Preconditions:**
- Customer Home or Scan QR screen is open.
- A valid QR image/screenshot is stored in the device gallery.

**Steps:**
1. Tap Upload QR code from gallery (or Upload from gallery).
2. Select the QR image from the gallery.
3. Confirm the detected QR code and tap View my order.

**Expected Result:**
- App detects the QR code and shows a confirmation state.
- Tapping View my order opens the corresponding Order Tracking screen.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## BB-CUST003 — Invalid or Expired QR Handling

**Objective:** Verify that an invalid or expired QR code displays the Order Not Found view and recovery options.

**Preconditions:**
- Customer scans or uploads an invalid or expired QR code (such as an order removed a few days after pickup).

**Steps:**
1. Scan or upload an invalid/expired QR code.
2. Observe the displayed screen.
3. Test Scan again or Upload another image.

**Expected Result:**
- App displays the Order not found screen explaining that the QR code is invalid or expired.
- Customer can retry scanning/uploading or contact the shop.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## BB-CUST004 — Live Order Tracking & Payment Status

**Objective:** Verify that customers see live status updates, estimated/final pricing, and cash-at-pickup notes without refreshing.

**Preconditions:**
- Customer is viewing a valid order on the Order Tracking screen.
- Staff updates the order stage or finalizes price.

**Steps:**
1. Open an active order tracking view.
2. Check progress stages (Received, Washing, Drying, Ready for pickup, Claimed), estimated ready time, and price.
3. Have staff advance status or finalize price and observe the screen.

**Expected Result:**
- Current stage, estimated pickup time, and estimated/final price are shown with minimal privacy-safe details.
- Screen updates automatically without manual refresh and indicates cash payment at pickup.

**Actual Result:** _Pending_
**Status:** _Pending_

---

# 3. Staff White-Box Test Cases

## WB-STF001 — Atomic Order, Tracking & Inventory Transaction

**Objective:** Verify that order creation, public tracking creation, and inventory deduction execute atomically in a batch/transaction.

**Preconditions:**
- Firestore transaction/batch logic is executed during order creation.
- Forced error/failure is simulated mid-operation (e.g., invalid stock or rule failure).

**Steps:**
1. Initiate order creation with valid weight, add-ons, and supply rules.
2. Trigger a failure during inventory deduction or tracking write.
3. Inspect orders, public tracking records, and inventory/stock movement documents.

**Expected Result:**
- On success, order, public tracking record, supply deduction, and stock movement log all commit together.
- On failure, no partial order, orphaned tracking token, or unlogged stock change persists.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## WB-STF002 — Non-Negative Stock & Offline Cache Sync

**Objective:** Verify that stock deduction/adjustments prevent negative stock values and sync cleanly after offline edits.

**Preconditions:**
- Device/emulator has offline capability enabled.
- Supply item has a known current stock quantity.

**Steps:**
1. Attempt to deduct or adjust stock beyond available quantity.
2. Disconnect network, perform an order/status or inventory update, and reconnect.
3. Verify local cache and server state.

**Expected Result:**
- Negative or inaccurate stock values are prevented/handled cleanly.
- Offline changes queue locally via Firestore caching and synchronize upon reconnection.

**Actual Result:** _Pending_
**Status:** _Pending_

---

# 4. Staff Black-Box Test Cases

## BB-STF001 — Staff Login & Role Access

**Objective:** Verify that authorized staff can sign in and access staff screens while unauthorized users cannot.

**Preconditions:**
- Staff account is registered/enabled by an admin.
- Customer Home screen is visible.

**Steps:**
1. Tap Log in on the home screen.
2. Sign in with valid staff email/password or Google account.
3. Repeat with an unapproved or deactivated account.

**Expected Result:**
- Valid staff login redirects to the Orders screen with access to Orders, New order, and Inventory.
- Unapproved/deactivated accounts are denied access.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## BB-STF002 — Create Order, Load Calculation & QR Slip

**Objective:** Verify that staff can create an order with weight-to-load conversion, add-ons, supply preview, and QR slip generation.

**Preconditions:**
- Staff is logged in and on the New order screen.
- Shop rates and supply rules are configured.

**Steps:**
1. Enter customer name and contact number.
2. Set weight (e.g., 4.5 kg for 1 load or 8.0 kg for 2 loads at up to 7 kg/load).
3. Select services/softener packs, review supply deduction & estimated total, and tap Create order & QR slip.

**Expected Result:**
- Loads compute automatically (7 kg max per load) with estimated total and supplies to deduct shown.
- Order is saved and the QR slip screen displays the QR code, order info, and Print/Share options.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## BB-STF003 — Update Order Status, Pickup Time & Finalize Price

**Objective:** Verify that staff can advance order stages, edit pickup estimates, add extra fees, finalize pricing, and record cash payment.

**Preconditions:**
- An existing order is open on the Order details screen.

**Steps:**
1. Change the order stage and edit the estimated ready time.
2. Tap Add extra fee, select a preset (e.g., thick items or jeans) or custom fee, and tap Save and finalize price.
3. Record cash payment and mark order as Claimed.

**Expected Result:**
- Stage history timestamps and pickup time update.
- Finalized price locks against further changes.
- Cash payment and Claimed status update order and daily totals.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## BB-STF004 — Inventory Restock & Count Adjustment

**Objective:** Verify that staff can view low-stock items, log restocks, and adjust physical stock counts.

**Preconditions:**
- Staff is on the Inventory screen.

**Steps:**
1. Check items flagged as Low stock.
2. Open an item to view stock history, then tap Restock, enter quantity/note, and save.
3. Tap Adjust count to reconcile physical count.

**Expected Result:**
- Stock quantities recalculate accurately after restocks and adjustments.
- Each action is recorded in the item's stock history.

**Actual Result:** _Pending_
**Status:** _Pending_

---

# 5. Admin White-Box Test Cases

## WB-ADM001 — Role-Based Access Control Enforcement

**Objective:** Verify that admin-only operations (settings, staff management, summary export) are enforced by role rules and cannot be bypassed by standard staff.

**Preconditions:**
- Both a standard Staff user and an Admin user exist in auth/database.
- Security rules / emulator tests are active.

**Steps:**
1. Authenticate as a Staff user.
2. Attempt to read/write shop settings, modify staff accounts/roles, or invoke admin-only paths directly.
3. Repeat the same operations authenticated as an Admin user.

**Expected Result:**
- Staff role requests to modify settings or manage staff/roles are rejected.
- Admin role requests succeed and update the underlying records.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## WB-ADM002 — Configuration Propagation & Auditability

**Objective:** Verify that changes to usage rules, softener prices, and stock adjustments propagate consistently without corrupting historical records.

**Preconditions:**
- Prior orders and stock movement history entries exist.

**Steps:**
1. Update detergent usage per load or softener pack price in Settings.
2. Create a new order and inspect calculated supply deduction and price.
3. Inspect existing historical orders and stock movement logs.

**Expected Result:**
- New orders use the updated rates and supply deduction rules.
- Historical order totals, finalized prices, and past stock movement entries remain intact.

**Actual Result:** _Pending_
**Status:** _Pending_

---

# 6. Admin Black-Box Test Cases

## BB-ADM001 — Admin Dashboard & Daily Summary Export

**Objective:** Verify that the admin dashboard displays daily metrics, stage counts, low-stock items, and daily summary export.

**Preconditions:**
- Admin is logged in with administrator privileges.
- Orders and inventory data exist for the day.

**Steps:**
1. Open the admin Dashboard.
2. Review day's orders, cash collected, cash due, low-stock count, stage counts, and items needing restock.
3. Navigate to Daily summary and tap Export summary.

**Expected Result:**
- Dashboard displays accurate daily metrics, stage breakdowns, and restock items.
- Daily summary shows orders, loads washed, cash collected/due, 7-day revenue chart, and supplies used, and exports the report.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## BB-ADM002 — Staff Account Creation & Status Toggle

**Objective:** Verify that an admin can add staff/admin accounts and deactivate or reactivate existing accounts.

**Preconditions:**
- Admin is logged in and viewing the Staff section.

**Steps:**
1. Tap Add staff, enter name and Google email, select Staff or Admin role, and save.
2. Tap Deactivate on an active staff account and attempt to sign in with that account.
3. Tap Reactivate on the account.

**Expected Result:**
- New account appears in the Staff list with its assigned role and active status.
- Deactivated account cannot sign in; reactivating restores sign-in access.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## BB-ADM003 — Shop Settings & Pricing Configuration

**Objective:** Verify that an admin can edit shop details, service prices, max load weight, softener brands/prices, usage rules, turnaround time, and extra fee presets.

**Preconditions:**
- Admin is logged in and on the Settings screen.

**Steps:**
1. Tap the edit/pencil icon on Shop name, Service prices (including load rate and max weight per load), Fabric softener brands, Usage rules and turnaround, or Extra fee presets.
2. Update values and save.
3. Open New order or Add extra fee to verify updated defaults.

**Expected Result:**
- Updated settings save and persist across sessions.
- New orders, supply deductions, turnaround estimates, and fee presets reflect the updated configuration.

**Actual Result:** _Pending_
**Status:** _Pending_

---

# 7. Functional Test Cases

## FN-001 — End-to-End Order Intake & QR Claim Slip Generation

**Objective:** Verify that creating a laundry order computes loads and totals accurately, generates a unique QR claim slip, and supports printing or image sharing.

**Preconditions:**
- Staff is logged into WashTag.
- Default per-load rate, max weight per load (7 kg), and add-on rates are configured.

**Steps:**
1. Open New order and enter customer details, laundry weight, and services/softener brands.
2. Tap Create order & QR slip.
3. Test Print slip and Share as image on the generated QR slip screen.

**Expected Result:**
- System computes load count and estimated total accurately.
- Unique QR code with tracking token is generated and can be printed or shared as an image.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## FN-002 — No-Login Customer QR Tracking & Live Sync

**Objective:** Verify that customers can scan or upload a claim slip QR code without an account and receive live stage and pricing updates.

**Preconditions:**
- An active order exists with a generated QR code.
- Customer device has WashTag installed without any logged-in account.

**Steps:**
1. Scan the QR code using the camera or upload a QR image from the gallery.
2. Have staff update the order stage (Received -> Washing -> Drying -> Ready -> Claimed) and finalize price.
3. Observe customer tracking screen.

**Expected Result:**
- Order opens without registration or login.
- Customer view updates automatically in real time as staff change stages or finalize the cash amount due.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## FN-003 — Automatic Inventory Deduction & Low-Stock Alerting

**Objective:** Verify that creating an order automatically deducts consumed supplies based on usage rules, logs stock movement, and flags low-stock items.

**Preconditions:**
- Detergent, fabric softener, and bleach items have defined current stock, reorder levels, and usage rules.

**Steps:**
1. Record current stock levels in Inventory.
2. Create a new order that consumes detergent and softener packs.
3. Inspect Inventory levels, Low stock badges, and item stock history.

**Expected Result:**
- Consumed quantities are deducted automatically upon order creation.
- Stock movement history logs the order deduction, and items below reorder level display a Low stock alert.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## FN-004 — Order Filtering, Extra Fees & Cash Settlement

**Objective:** Verify that staff can filter active orders, add post-drying extra fees, lock final prices, and record cash collection.

**Preconditions:**
- Multiple orders exist across different stages (Washing, Ready, Unpaid).

**Steps:**
1. Filter the Orders list by All, Washing, Ready, and Unpaid.
2. Open an order, add a drying fee preset or custom fee, and tap Save and finalize price.
3. Mark the order as paid in cash and set status to Claimed.

**Expected Result:**
- Order list filters display matching orders accurately.
- Finalized price cannot be edited afterward, and cash payment updates daily revenue and cash collected metrics.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## FN-005 — Admin Reporting, Staff Role Control & Shop Settings

**Objective:** Verify that administrators can view daily sales/supply summaries, export reports, manage staff accounts, and update shop parameters.

**Preconditions:**
- Admin is logged in with administrator role privileges.

**Steps:**
1. Open Dashboard and Daily summary, then tap Export summary.
2. Add a staff account and toggle account activation status.
3. Edit shop name, service prices, usage rules, and turnaround time in Settings.

**Expected Result:**
- Daily summary reflects accurate totals and exports cleanly.
- Staff permissions take effect immediately, and updated shop settings apply to subsequent orders.

**Actual Result:** _Pending_
**Status:** _Pending_

---

# 8. Non-Functional Test Cases

## NFN-001 — Security & Privacy Data Separation

**Objective:** Verify that customer personal data is protected in a login-free tracking flow through unguessable tokens, masked details, and role-based security rules.

**Preconditions:**
- Public tracking records and private order records exist in Cloud Firestore.
- Firestore Security Rules are deployed.

**Steps:**
1. Open the public tracking view via a valid QR token and inspect visible fields.
2. Attempt to list public tracking documents or access private order/inventory collections without staff/admin authentication.

**Expected Result:**
- Public view displays only minimal information (first name, order status, estimate, price) with no full contact details exposed.
- Unauthorized reads/writes and collection enumeration are blocked by Firestore Security Rules.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## NFN-002 — Offline Resilience & Data Synchronization

**Objective:** Verify that WashTag remains operational during intermittent shop internet connectivity and synchronizes queued changes when reconnected.

**Preconditions:**
- Firestore offline persistence/caching is enabled on the mobile device.

**Steps:**
1. Disconnect the device from Wi-Fi/mobile data.
2. View cached orders/inventory and record an order status update or stock adjustment.
3. Reconnect to the internet and inspect Firestore records.

**Expected Result:**
- App continues functioning smoothly offline using cached data without crashing.
- Queued updates sync automatically to Cloud Firestore once connectivity returns.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## NFN-003 — Performance, Pagination & Real-Time Latency

**Objective:** Verify that order lists paginate smoothly, widget rebuilds stay minimal, and real-time status updates appear promptly.

**Preconditions:**
- Database contains a large dataset of active and historical orders.
- Customer tracking screen and staff device are connected.

**Steps:**
1. Scroll through paginated order lists and switch status filters.
2. Update an order status on the staff device and measure latency until reflected on the customer tracking screen.

**Expected Result:**
- Order lists load and scroll smoothly via pagination with minimal widget rebuilds.
- Customer tracking screen reflects staff status updates in near real time without manual refresh.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## NFN-004 — Usability & Role-Based Interface Simplicity

**Objective:** Verify that screens use clear typography, large touch targets, minimal data entry, and intuitive flows for non-technical shop users and walk-in customers.

**Preconditions:**
- App is installed on target mobile devices.
- Test users represent walk-in customers, shop staff, and shop owners.

**Steps:**
1. Have a customer locate and scan a QR slip from the home screen without guidance.
2. Have staff create an order, advance its stage, and restock an item.

**Expected Result:**
- Customers complete QR tracking in 1–2 taps without account setup.
- Staff and owners navigate core workflows easily using large buttons, clear visual indicators, and automatic calculations.

**Actual Result:** _Pending_
**Status:** _Pending_

---

## NFN-005 — Cross-Platform Compatibility (Android & iOS)

**Objective:** Verify that WashTag renders consistently and supports camera QR scanning, gallery upload, and PDF/slip printing across Android and iOS devices.

**Preconditions:**
- WashTag Flutter build is deployed on both Android and iOS test devices.

**Steps:**
1. Launch the app and test camera QR scanning (mobile_scanner) and gallery image upload on both platforms.
2. Generate a QR claim slip (qr_flutter) and test PDF printing/sharing (pdf & printing packages) on both platforms.

**Expected Result:**
- UI layouts, Lottie animations, QR generation/scanning, and slip printing/sharing work consistently across Android and iOS without layout overflow or crashes.

**Actual Result:** _Pending_
**Status:** _Pending_