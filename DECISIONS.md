# Decisions

Each entry records the decision, the reason, and alternatives considered. These
fill gaps in `context.md` with the simplest option that fits it.

## Users are stored at `users/{email}`

**Decision:** Admin-created accounts are keyed by lowercase email. On first
sign-in the app writes the Firebase Auth `uid` into that document. The app still
supports `users/{uid}` for compatibility (it checks `users/{uid}` and an email
query if the email-keyed document is absent).

**Reason:** Section 7 allows `users/{uid or email-key}`; section 3 says the admin
adds a staff member by Google email before they ever sign in, so the email is the
only stable identifier. This avoids an invite collection and duplicate records.

**Alternatives:** Email-keyed invite plus uid-keyed profile (two documents per
user); a `staffInvites` collection (not in the data model).

## A public shop card mirrors the shop name and phone

**Decision:** `settings/shop` stays staff-only. Every settings save also writes
`public/shop` with only `shopName` and `shopPhone`, readable by anyone. The
customer home and "Call shop" use it.

**Reason:** The customer home needs the shop name without signing in, and the
tracking screen needs a phone number for "Call shop". Reading `settings/shop`
publicly would expose prices and usage rules.

**Alternatives:** Hard-code the shop name; remove the shop name/phone from the
customer UI. Both weaken section 6.

## Shop phone is part of shop settings

**Decision:** Add `shopPhone` to settings and the Shop name editor. It is seeded
as `09171234567`.

**Reason:** Section 6 requires a "Call shop" button but the data model has no
phone field. A masked customer phone cannot be dialed.

## Bundled Inter fonts instead of `google_fonts`

**Decision:** Bundle Inter Regular/Medium/SemiBold TTF files in
`assets/fonts` and set `fontFamily: 'Inter'`.

**Reason:** `google_fonts` 9.x generates code against the new `material_ui`
package, whose `TextTheme` is incompatible with Flutter's `material` theme used
by this app. Bundled fonts also work offline and need no runtime download.

**Alternatives:** Pin an older `google_fonts`; import `material_ui` throughout.
Section 9 explicitly allows a bundled asset.

## Pickup estimates must be in the future

**Decision:** Both the date/time picker and `OrderService` reject a pickup
estimate that is not after `DateTime.now()`. Editing an existing past estimate
starts the picker at `now + 1 hour`.

**Reason:** A past “Est. ready” time confuses customers and breaks the pickup
flow. Service validation protects callers that bypass the UI.

## Staff access is checked after every sign-in

**Decision:** After Firebase Auth succeeds, `AuthService.resolveProfile` requires
a matching `users/{email}` (or linked `users/{uid}`) record with `active == true`.
A missing record signs out both Firebase and Google, then shows: “The account
<email> is not registered as staff. Ask an admin to add it.”

**Reason:** Firebase Auth accepts any Google account; the users collection is
the only source of staff authorization. Checking after sign-in is the earliest
point where rules allow the query.

**Alternatives:** Pre-check the email before Google sign-in (requires public
read access to users, which leaks account existence), or rely on Firestore
rules alone (leaves a signed-in but unusable session).

## Debug builds use emulators only on simulators

**Decision:** In `kDebugMode`, Auth uses port 9099 and Firestore port 8080 with
host `10.0.2.2` on an Android emulator, `localhost` on an iOS simulator/desktop/
web, and the real Firebase project on physical devices. `EMULATOR_HOST`
overrides the host when a physical device must reach host emulators.

**Reason:** `10.0.2.2` and `localhost` only exist inside an emulator/simulator.
Physical-device debug builds previously hit an unreachable Auth backend and
reported a misleading network error. Physical devices must use real Firebase by
default; production builds always do.

## `Other brand` softener is not inventory-tracked

**Decision:** A custom softener line has no `itemId`; it is stored on the order
and included in the price/summary, but no stock is deducted.

**Reason:** There is no inventory item to deduct from. Creating a new inventory
item implicitly during order creation would surprise staff and break the
"inventory changes only through restock/adjust/order deduction" workflow. Staff
can add a real brand in Settings/Restock when they want it tracked.

## One active detergent item and one active bleach item

**Decision:** Order creation deducts from the first active inventory item in the
`detergent` category and, when bleach is selected, the first active `bleach`
item. Softener is deducted per selected brand item.

**Reason:** The data model allows multiple items per category, but the UI and
usage rules describe detergent and bleach as single supplies. The seed creates
exactly one of each.

## Usage per load lives on the inventory item, kept in sync from Settings

**Decision:** Deduction uses `inventoryItem.usagePerLoad` when present, falling
back to `settings.detergentMlPerLoad` / `bleachMlPerLoad`. Saving usage rules in
Settings updates both settings and the detergent/bleach items.

**Reason:** Section 4.6 says inventory items have `usagePerLoad`, while section 7
also puts usage in settings. Keeping one effective value avoids drift.

**Limit:** Settings and inventory item writes are separate documents, so a
network failure midway could update settings but not the items. This is noted as
a `shortcut` in the code where relevant. Order deduction still works using the
item value or settings fallback.

## Daily summary definitions

**Decision:** "Today" means the device's local calendar day. Orders are counted
by `createdAt`. Cash collected counts paid orders created that day; cash due
counts unpaid orders created that day. Revenue bars use paid order totals by
`createdAt`. Supplies used sums order-deduction stock movements for the day.

**Reason:** The spec says daily summary queries `orders` by `createdAt` range and
does not define the paid-date field. There is no paid-at timestamp in the model.

## CSV export shape

**Decision:** The admin CSV has a short summary block (date, orders, loads, cash
collected, cash due), a blank line, then one row per order. It is shared with
`share_plus` from a temporary file.

**Reason:** One file answers both "daily summary" and "which orders", without a
second export screen or aggregate documents.

## Status history stores the actor's name

**Decision:** `statusHistory.changedBy` stores `AppUser.name`, and movements
store `by` as the actor's name.

**Reason:** The field is displayed to staff and an email/uid would be less
useful. The auth uid remains available through Firebase Auth if needed.

## Order creation also writes the first status entry

**Decision:** The order transaction writes a `statusHistory` entry for
`received`.

**Reason:** Section 4.3 says every status change writes history; creating the
order is the first status.

## Claimed tracking documents expire after three days

**Decision:** On claim, `tracking/{token}.expiresAt` is set to `claimedAt + 3
days`; the rule rejects reads after that. Order and tracking are written in the
same transaction.

**Reason:** Section 5 requires `expiresAt` to be null until claimed, then
`claimedAt + 3 days`.

## Admin-added staff use Google sign-in; web is email/password only

**Decision:** **Add staff** creates only `users/{email}`, not a Firebase Auth
account. Docs state that added staff sign in with Google on mobile and need an
existing Firebase Auth email/password account to use staff web.

**Reason:** Creating another user's Auth account needs the Admin SDK or Cloud
Functions, which section 13 excludes from the app. Section 3 defines Add staff
as a Google-email pre-registration. Seed-created demo accounts and Console-made
accounts cover web email/password.

**Alternatives:** Invite email flow or client-side account creation (signs the
admin out and is not supported by Firebase Auth); removing web support.

## Orders cannot be deleted

**Decision:** Firestore rules deny deleting `orders` documents for every role,
including admin. `tracking/{token}` stays until it expires (`claimedAt + 3 days`)
or is overwritten.

**Reason:** No screen deletes orders, and deleting a private order while its
public tracking document remains would leave customers opening a live tracking
page for a removed order.

**Alternatives:** Admin-only delete that also deletes `tracking/{token}`. That
adds an untested UI flow and multi-document cleanup for no requirement.

## No anonymous auth or App Check in this build

**Decision:** Skip the optional hardening in section 5.

**Reason:** It is explicitly optional and the exact-token, no-list model already
meets the security requirement. Tokens are 128-bit and unguessable.

## No Android emulator system image was pre-installed

**Decision:** Create a local AVD for verification (`washtag`), not part of the
repository.

**Reason:** `flutter devices` had no Android target. The APK builds and can be
installed on any Android device/emulator.

## Staff QR scanner choices

**Decision:** The staff scanner mirrors the customer Scan QR layout and includes
gallery upload. The shared parser accepts only bare tokens and URLs whose host is
exactly `washtag.app`. Invalid staff scans pause the camera and auto-resume after
2 seconds. The claimed notice appears at the top of every claimed Order details
screen.

**Reason:** Staff asked for the familiar customer scanner, including gallery
upload for poor lighting or a printed slip. Rejecting other hosts prevents a
random QR containing a 32-hex path from opening an order. Auto-resume keeps
pickup scanning quick without requiring an extra tap. A top notice is visible
immediately after scanning a claimed slip.

## Google sign-in client ID

**Decision:** Use the project's public OAuth web client id
`581614444950-ntbansioipg6q9c14mn9eimc2lt26793.apps.googleusercontent.com`
as the default `serverClientId`, overridable with
`--dart-define=GOOGLE_SERVER_CLIENT_ID`.

**Reason:** `google_sign_in` 7.x requires a server client id on Android to return
an ID token; this is the web client already created by Firebase for provider
`google.com`. It is a public identifier, not a secret.

## iOS project generated but not built

**Decision:** Add the standard Flutter `ios/` project, FlutterFire iOS options,
the Google reversed-client URL scheme, and camera/photo usage descriptions.
Pass the iOS client id to `GoogleSignIn.initialize` on iOS.

**Reason:** The tech stack asks for iOS to compile; the scaffold started
Android-only. Building iOS needs macOS/Xcode, which this environment does not
have, so Android remains the verified target. The iOS bundle id is
`com.example.washtag`, matching the registered Firebase iOS app.
