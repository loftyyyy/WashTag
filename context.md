# WashTag: Project Context

Read this file fully before writing any code. It is the single source of truth for what to build. If something here conflicts with your assumptions, this file wins. If something is missing, make the simplest choice that fits this document and note it in `DECISIONS.md`.

## 1. What WashTag is

WashTag is a Flutter mobile app for small neighborhood laundry shops in Davao City, Philippines. It does three things:

1. **QR order tracking without customer accounts.** Staff create an order and print a QR claim slip. The customer scans (or uploads) the QR inside the app and sees live order status. Customers never register or log in.
2. **Per-load pricing with a final-price step.** Laundry is priced by load, not by kilo. Staff may add a drying fee for thick items (jeans, comforters) after weighing, and the price is final only after that fee is confirmed.
3. **Supply inventory.** Detergent, bleach, and fabric softener (per pack, by brand) are tracked and auto-deducted when orders are created.

Payments are **cash only, in person**. There is no payment gateway and no online payment of any kind.

This is a one-term (about one month) university project. Keep scope tight. Build the listed features well rather than adding extras.

## 2. Tech stack (required)

- **Language/framework:** Dart, Flutter (Android first; iOS should compile but is not tested)
- **Backend:** Firebase only: Authentication (email/password and Google sign-in), Cloud Firestore, Firestore Security Rules
- **No Cloud Functions, no FCM push** (the project must run on the free Spark plan). All multi-document consistency is done with client-side Firestore transactions or batched writes.
- **State management:** `provider`
- **Navigation:** `go_router`
- **Packages:** `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`, `provider`, `go_router`, `mobile_scanner` (scan and analyze image), `image_picker`, `qr_flutter`, `pdf`, `printing`, `share_plus`, `intl`
- **Dev/test:** `flutter_test`, `fake_cloud_firestore`, `flutter_lints`. Use the Firebase Emulator Suite for security rule tests.
- Currency is Philippine peso. Format as `₱135` (no decimals unless needed). Use `intl`.

## 3. Roles

| Role | Signs in? | Can do |
|---|---|---|
| Customer | No | Scan or upload a QR code, view the read-only tracking screen |
| Staff | Yes (email/password or Google) | Create orders, scan a customer's claim slip QR to open the order, update status, add fees and finalize price, record cash payment, edit pickup estimate, print/share QR slip, manage inventory, view daily summary |
| Admin | Yes (same login) | Everything Staff can do, plus admin dashboard, staff account management, shop settings (prices, brands, usage rules, turnaround, fee presets), export daily summary |

Rules:
- Admin inherits every Staff capability.
- One login screen for staff and admin. After sign-in, route by the `role` field on the user's `users/{uid}` document.
- **Only pre-registered accounts can sign in.** An admin adds a staff member by Google email (Add staff screen), which creates a `users` document keyed by email. On first Google sign-in, the app links that document to the auth `uid`. If no matching, active user record exists, sign the user out and show "Your account hasn't been added by an admin."
- Deactivated users (`active == false`) cannot use the app.
- Seed the first admin manually through a seed script or the Firebase console, and document how in the README.

## 4. Business rules (must be implemented exactly)

### 4.1 Pricing by load

- Defaults (editable by admin in Settings): `pricePerLoad = 135`, `maxKgPerLoad = 7`.
- `loads = ceil(weightKg / maxKgPerLoad)`, minimum 1 when `weightKg > 0`.
  - 7.0 kg is 1 load. 7.1 kg is 2 loads. 8 kg is 2 loads. 14.0 kg is 2 loads. 14.1 kg is 3 loads.
  - A second load is charged in full even if it is almost empty.
- Weight input: kilograms, step 0.1, min 0.1, max 100. Show a live "N load(s)" pill next to the weight stepper.
- `washPrice = loads * pricePerLoad`.
- Add-ons (flat per order, editable by admin): bleach `₱10`, fold and pack `₱15`.
- Fabric softener is per pack and brand-specific: `softenerPrice = sum(qty * brandUnitPrice)`. One or more brands, each with quantity. Seed prices: Downy ₱10, Surf ₱8, Tide ₱8, Ariel ₱8, Other brand (staff enters name and price).
- `estimatedTotal = washPrice + addOnsPrice + softenerPrice`.
- Example: 4.5 kg, wash and dry, 1 Downy pack = 1 load (₱135) + ₱10 = **₱145 estimated**. With a ₱30 drying fee the **final** total is **₱175**.

### 4.2 Extra fees and finalizing the price

- Staff can add extra fees from presets (default: "Thick items drying fee" ₱30, "Jeans / denim" ₱15) or a custom amount. Presets are editable by admin.
- `total = estimatedTotal + sum(extraFees)`.
- Two actions on the Add extra fee screen:
  - **Save without finalizing:** stores the fees, `priceFinal` stays `false`.
  - **Save and finalize price:** stores the fees and sets `priceFinal = true`.
- Once `priceFinal == true`, fees and total are locked. No edits by staff. (Admin unlock is out of scope.)
- Finalizing without any fee is allowed (use the "Finalize price" button on Order details).
- The customer tracking screen shows `Estimated total` with a **Not final yet** tag until `priceFinal`, then shows `Total` with a **Final price** tag.

### 4.3 Order status flow

`received -> washing -> drying -> ready -> claimed`

- Every status change writes a `statusHistory` entry (status, changedBy, timestamp).
- Staff move an order forward with one-tap buttons or by selecting a stage chip on Order details. Backward moves are allowed only for Admin.
- An order can be set to `claimed` only if `priceFinal == true` and `paymentStatus == 'paid'`. Otherwise show a clear message.

### 4.4 Payment (cash only)

- `paymentStatus` is `unpaid` or `paid`. Staff tap **Mark as paid (cash)** when the customer pays at pickup.
- Marking paid is allowed only after `priceFinal == true`.
- The tracking screen shows "Pay in cash at pickup". No payment method selection anywhere.

### 4.5 Pickup estimate

- Single field `estimatedReadyAt` (Timestamp).
- Prefilled on New order as `now + defaultTurnaroundHours` (default 24, admin-editable in Settings). Staff can change it with a date and time picker.
- Staff can edit it later from Order details ("Edit" beside Est. ready). It is **not** recalculated automatically when status changes.
- The tracking screen shows it as "Est. ready Nov 25, 5:00 PM" (use `intl`).

### 4.6 Inventory

- Inventory items have a `category`: `detergent`, `bleach`, or `softener`.
- Units: detergent and bleach are stored in **milliliters** (display as L when >= 1000 ml); softener is stored in **packs**, one inventory item per brand.
- Defaults (admin-editable): detergent usage 100 ml per load, bleach usage 50 ml per load when bleach is selected.
- When an order is created, in **one transaction**: deduct `usagePerLoad * loads` of detergent, bleach if selected, and `qty` packs per selected softener brand; write one `stockMovements` entry per deducted item (reason `order`, with `orderId`).
- If stock is insufficient, still create the order but allow stock to go to zero minimum (clamp at 0) and flag the item low. Do not block the shop from taking an order.
- Restock adds quantity and writes a `restock` movement. Adjust count sets an absolute quantity and writes an `adjustment` movement with the delta.
- An item is **low** when `quantity <= reorderLevel`. Show a Low stock pill and count low items on the dashboard.
- Never overwrite quantity without also writing a movement. Quantities change only through transactions.

### 4.7 Order numbers

- Sequential integers starting at 1001, generated in the same transaction as the order using a counter document `counters/orders`.

## 5. QR tracking without login (security-critical)

- Each order gets a `trackingToken`: 128-bit random, generated with `Random.secure()`, hex-encoded (32 chars). Never use the order number as the token.
- The QR code encodes `https://washtag.app/t/<token>` (placeholder domain, not required to resolve). The scanner and the upload flow must extract the token from that URL or from a bare 32-char hex string.
- Two collections keep private and public data apart:
  - `orders/{orderId}`: full private record. Staff/admin only.
  - `tracking/{token}`: sanitized public copy. Document ID is the token.
- `tracking/{token}` fields: `orderNumber`, `firstName`, `maskedPhone` (e.g. `09XX-XXX-**21`), `shopName`, `weightKg`, `loads`, `summary` (e.g. "Wash, dry, Downy x1"), `status`, `estimatedReadyAt`, `estimatedTotal`, `total`, `priceFinal`, `paymentNote` (`"cash_at_pickup"`), `updatedAt`, `expiresAt` (null until claimed, then `claimedAt + 3 days`).
- **Keep `orders` and `tracking` in sync in the same batched write or transaction** on every change to status, fees, price finalization, pickup estimate, or payment.
- Firestore rules for `tracking`: `get` allowed for anyone (and not expired), **`list` denied**, writes only for active staff/admin. This is what makes the no-login flow safe: tokens are unguessable and cannot be enumerated.
- The customer screen reads `tracking/{token}` with a live snapshot listener so status updates appear without refresh.
- Optional hardening (do if time allows): Anonymous Auth on the customer side and App Check.
- If the document does not exist or is expired, show the **Order not found** screen.

### Staff scan lookup (staff and admin only)

- At pickup, staff scan the QR on the customer's claim slip from the **Staff QR scanner** screen (section 6, screen 21). The same QR is used; no second code exists.
- Extract the token with one shared pure function (`token_parser.dart`) that the customer scanner also uses. It accepts the full URL `https://washtag.app/t/<token>` or a bare 32-character hex string, trims whitespace, ignores case, and returns the lowercase token, or `null` if the value is not a valid WashTag token.
- Staff look up the **private** order, not the public tracking copy: query `orders` where `trackingToken == token`, limit 1. Put this in the order service as `findByTrackingToken(token)`. It returns `null` for a malformed token without querying.
- This query runs only for signed-in, active staff or admin users under the existing `orders` read rule. Do not loosen any Firestore rule, and do not make `orders` readable by visitors.
- `trackingToken` is a single-field equality query, so Firestore's automatic index is enough. Do not add a composite index.
- A claimed order still opens normally, with a small notice "This order was already claimed."
- The customer scan, upload, and tracking flows are unchanged.

## 6. Screens

The visual source of truth is the wireframe canvas (20 screens): https://claude.ai/artifact/BMPcnkgTgDJVX8Xwq1Zonk . If you cannot open it, build from the descriptions below. Screen 21 (Staff QR scanner) and the scan icon on the Orders screen are not drawn in the wireframe canvas yet; build them from the descriptions below.

### Customer (no login)
1. **Home:** title "Track your laundry", shop name, large QR illustration card, primary button **Scan QR code**, outlined button **Upload QR code from gallery**, small "Shop staff? Log in" link.
2. **Scan QR:** full camera view with corner frame, helper text, outlined **Upload from gallery** button, Cancel.
3. **Upload QR code:** pick an image (`image_picker`), decode with `mobile_scanner` `analyzeImage`, show the image with a "QR code found" pill, buttons **Choose another image** and **View my order**. If no QR is found, show an inline error.
4. **Order tracking:** order number pill, "Hi, {firstName}!", shop name, weight and loads, vertical progress list (Received, Washing, Drying, Ready for pickup, Claimed) with completed, current, and upcoming states, estimated ready time, estimated or final total, price status tag, "Cash at pickup" tag, note about drying fees, **Call shop** button. Read-only, live.
5. **Order not found:** shown for invalid, missing, or expired tokens. Buttons **Scan again**, **Upload another image**.

### Staff (and Admin)
6. **Staff login:** email and password, **Continue with Google**, Forgot password, back to customer view.
7. **Orders:** header with Today pill and a scan icon button at the top right (opens the Staff QR scanner), summary strip (orders today, loads washed, cash collected), filter chips (All, Washing, Ready, Unpaid), order cards (number, name, weight and loads, price with "est." or "final", payment status, stage pill, next-step button). Bottom nav: Orders, New order, Inventory. The scan icon is a 24 px accent QR-scan outline icon with a 44 px touch target and the accessibility label "Scan customer QR". It is visible to staff and admin, and the bottom navigation does not change.
8. **New order:** name, contact number, weight stepper with loads pill, services card (Wash and dry per load, softener line that opens the brand picker, bleach, fold and pack), supplies-to-deduct card with editable pickup date and time field, estimated total, **Create order and QR slip**.
9. **Choose fabric softener:** one row per brand with price per pack, stock count, and a quantity stepper; "Other brand" lets staff type a name and price; selected summary; **Add to order**.
10. **QR slip:** shop name, QR code, order number, customer name, weight and loads, pickup date and time, estimate note; **Print slip** (`printing`), **Share as image** (`share_plus`), Done.
11. **Order details:** customer info, weight and loads, base price, extra fees, total with Not final / Final tag, est. ready with Edit, stage chips, status history, buttons **Finalize price**, **Add extra fee**, **Mark as paid (cash)**, **Show QR slip**.
12. **Add extra fee:** base price card, preset checkboxes plus custom amount, new total, **Save and finalize price**, **Save without finalizing**.
13. **Inventory:** items with stock bars and Low flags (detergent, softener grouped by brand in packs, bleach), **Restock**, **View history**.
14. **Item details:** stock, reorder level, usage rule, stock history (order deductions, restocks, adjustments), **Restock**, **Adjust count**.
15. **Restock:** toggle Existing item / New item, item, quantity added, optional note, current and new stock preview, **Save restock**.
16. **Daily summary:** orders, loads washed, cash collected, cash due, last 7 days revenue chart (simple bars, no chart package), supplies used today, **Export summary** (Admin only; export as CSV via `share_plus`).
21. **Staff QR scanner:** opened from the scan icon on the Orders screen (route such as `/staff/scan`, guarded for active staff or admin only). Uses the customer Scan QR layout: full-screen dark camera view, centered "Scan QR" header with close/cancel, accent corner brackets, helper text ("Align the customer's QR code inside the frame."), **Upload QR code from gallery**, and Cancel. Uses `mobile_scanner`.
    - **Valid token and order found:** replace the scanner route with Order details for that order, so Back returns to Orders, not the scanner. Process only the first valid detection and pause the scanner immediately, so one scan never triggers two lookups.
    - **Gallery upload:** pick an image, decode it with `mobile_scanner` `analyzeImage`, extract the token with the shared parser, and use the same order lookup and states as a camera scan.
    - **Not a WashTag QR code:** show "This isn't a WashTag QR code." and resume scanning after a short delay or when the user taps Scan again.
    - **No matching order:** show "No order found for this QR code." with a primary **Scan again** button. Do not reveal whether a token is expired or unknown.
    - **Already claimed:** open Order details with the notice "This order was already claimed."
    - **Camera permission denied or camera unavailable:** show "Camera access is needed to scan QR codes." with a **Try again** button, with no crash. Gallery upload remains available.
    - **Loading and errors:** show a loading indicator during the lookup and a friendly error with a retry for network or Firestore failures.

### Admin only
17. **Admin dashboard:** orders, cash collected, cash due, low stock count; orders by status; low stock list; buttons to Daily summary and Settings. Bottom nav: Dashboard, Orders, Inventory, Staff. Admin creates orders through a **New order** button on the Orders screen.
18. **Staff accounts:** list with name, email, role pill, Active/Inactive, Deactivate/Reactivate, **+ Add staff**.
19. **Add staff:** name, Google email, role chips Staff/Admin, **Add staff**.
20. **Settings:** cards, each with a pencil icon that opens an inline or bottom-sheet editor: Shop name, Service prices (price per load, max kg per load, bleach, fold and pack), Fabric softener brands (per pack, with + Add brand), Usage rules and turnaround (detergent ml per load, bleach ml per load, default turnaround hours), Extra fee presets, Staff accounts shortcut. Log out button.

## 7. Data model (Cloud Firestore)

```
users/{uid or email-key}
  name, email, role: 'admin'|'staff', active: bool, uid (set on first sign-in), createdAt

settings/shop
  shopName, pricePerLoad, maxKgPerLoad, bleachPrice, foldPackPrice,
  defaultTurnaroundHours, detergentMlPerLoad, bleachMlPerLoad,
  extraFeePresets: [{id, label, amount}]

counters/orders
  next: int

orders/{orderId}
  orderNumber, customerName, customerPhone, weightKg, loads,
  services: {washDry: true, bleach: bool, foldPack: bool},
  softener: [{itemId, brandName, qty, unitPrice}],
  washPrice, addOnsPrice, softenerPrice, estimatedTotal,
  extraFees: [{label, amount}], total, priceFinal: bool,
  paymentStatus: 'unpaid'|'paid', status,
  estimatedReadyAt, trackingToken, createdBy, createdAt, updatedAt, claimedAt
  statusHistory/{id}: status, changedBy, at

tracking/{token}              (public by exact token, never listable)
  orderNumber, firstName, maskedPhone, shopName, weightKg, loads, summary,
  status, estimatedReadyAt, estimatedTotal, total, priceFinal,
  paymentNote, updatedAt, expiresAt

inventoryItems/{itemId}
  name, category: 'detergent'|'bleach'|'softener', unit: 'ml'|'pack',
  quantity, reorderLevel, unitPrice (softener only), usagePerLoad (detergent/bleach), active
  stockMovements/{id}: delta, reason: 'order'|'restock'|'adjustment', orderId?, note?, by, at
```

Daily summary is computed by querying `orders` for the selected day (createdAt range). Do not create aggregate documents.

## 8. Security rules (summary of required behavior)

- Helper functions: `isSignedIn()`, `userDoc()`, `isStaff()` (active user with role staff or admin), `isAdmin()`.
- `users`: read own document, admin reads and writes all.
- `settings`: staff read, admin write.
- `orders`, `inventoryItems` and their subcollections: staff/admin read and write; validate that `trackingToken` is a 32-char string on create.
- `tracking/{token}`: `allow get: if resource.data.expiresAt == null || request.time < resource.data.expiresAt; allow list: if false; allow write: if isStaff();`
- `counters`: staff write via transaction.
- Default deny everything else.
- Write emulator tests proving: a visitor can `get` one tracking doc, cannot `list` the collection, cannot read `orders`; staff can read orders; non-admin cannot write settings or users.
- Also prove that a signed-out user cannot query `orders` by `trackingToken`, and that an active staff user can. This covers the staff scanner lookup.

## 9. Design system (from the wireframes)

Minimalistic, clean, laundry-fresh. Use one theme file (`ThemeData`) and shared widgets. No gradients or shadows.

- Font: Inter (via `google_fonts` or a bundled asset). Weights 400, 500, 600.
- Colors: background `#F7FAFA`, surface/card `#FFFFFF`, ink `#0F2A2E`, muted `#4B6469`, border `#D9E6E8`, input border `#C5D6D8`, **accent `#0E7C86`**, accent soft `#E3F2F3`, accent text on soft `#0A5F67`, warning surface `#FDEBD3`, warning text `#8A4A06`, low-stock bar `#B45309`. Add a dark theme only if time remains.
- Shapes: cards radius 14 with 1px border; buttons radius 12, height 52 (small 44); inputs radius 10, height 48; pills fully rounded.
- Spacing: screen padding 24, gap 16.
- Buttons: primary filled accent with white text; secondary outlined accent.
- Touch targets at least 44 px. Respect system safe areas.
- Bottom navigation: text labels, active item in accent color and weight 600 (no filled background).
- Pencil icons in Settings: 18 px accent outline.

## 10. Suggested project structure

```
lib/
  main.dart
  app/            router.dart, theme.dart, app_shell.dart
  core/           models/, services/ (pricing_service.dart, token_service.dart,
                  order_service.dart, inventory_service.dart, auth_service.dart),
                  utils/ (formatters.dart, masking.dart, token_parser.dart), widgets/
  features/
    customer/     home, scan, upload, tracking, not_found
    auth/         login, auth_gate
    orders/       orders_list, new_order, softener_picker, qr_slip, order_details, add_fee, staff_scanner
    inventory/    inventory_list, item_details, restock
    reports/      daily_summary
    admin/        dashboard, staff_list, add_staff, settings
test/             unit and widget tests
firebase/         firestore.rules, firestore.indexes.json, rules tests, seed script
```

Keep pricing, loads, masking, and token generation as pure Dart functions that are easy to unit test. Keep Firestore access inside services, never directly inside widgets.

## 11. Build order (about 4 weeks)

1. **Foundation:** project, Firebase setup, theme, router, auth (email and Google), role gate, seed admin, Staff accounts and Add staff.
2. **Orders core:** settings, pricing service, order creation (transaction with order number, tracking doc, inventory deduction), softener picker, QR slip, Orders list, Order details, status history.
3. **Customer flow:** scan, upload, tracking (live), not found, shared token parser, security rules and emulator tests. Then the **staff QR scanner** (scan icon on Orders, scanner screen, `findByTrackingToken`, tests), which reuses the token parser.
4. **Price and payment:** extra fees, finalize price, mark paid, claim rules, pickup estimate editing.
5. **Inventory and reports:** inventory list, item details, restock, adjust, low stock, daily summary, admin dashboard, CSV export, Settings editing.
6. **Polish:** empty states, error states, loading states, offline behavior, README, demo seed data.

## 12. Acceptance criteria

- Weight to loads conversion is correct for 0.1, 7.0, 7.1, 8, 14.0, 14.1 kg (unit tests).
- Creating a 4.5 kg order with 1 Downy pack gives an estimated total of ₱145, deducts 100 ml detergent and 1 Downy pack, writes stock movements, creates the order and the tracking doc atomically, and shows the QR slip.
- Adding a ₱30 fee and finalizing makes the total ₱175, tags it Final on the tracking screen, and locks further fee edits.
- An order cannot be marked claimed unless the price is final and it is paid.
- Scanning the slip QR and uploading a photo of it both open the tracking screen without any login, and status changes by staff appear live.
- A token-less or unknown token shows Order not found. The `tracking` collection cannot be listed.
- A non-added Google account cannot access the app. A deactivated staff account is signed out.
- Staff cannot see admin screens or change settings. Admin can.
- Inventory quantities change only with a matching stock movement entry.
- `flutter analyze` has no errors and `flutter test` passes. The app runs on an Android emulator against the Firebase Emulator Suite.
- A signed-in staff or admin user sees the scan icon on the Orders screen. Scanning a valid slip QR opens the matching Order details in one step, and Back returns to Orders.
- The staff scanner handles an invalid QR, an unknown token, an already claimed order, denied camera permission, and network errors with the specified messages, and never processes one scan twice.
- A signed-out user or a customer cannot read orders through the staff scan flow.
- Token parsing is unit tested for a full URL, a URL with a trailing slash or query string, a bare token, an uppercase token, a token with surrounding spaces, an empty string, random text, and a URL with the wrong token length.

## 13. Out of scope (do not build)

Online payments or payment gateways, customer accounts, push notifications, delivery or rider features, multi-branch support, audit log, charts packages, machine-learning or demand prediction, admin price-unlock, Cloud Functions.

Manual order-number search on the scanner, flashlight controls, and batch scanning.

## 14. Assumptions to record in DECISIONS.md

- Add-ons (bleach, fold and pack) are flat per order, not per load.
- Single shop per deployment (no shop picker).
- Detergent and bleach usage per load are placeholders; the shop sets real values in Settings.
- The QR URL domain is a placeholder.