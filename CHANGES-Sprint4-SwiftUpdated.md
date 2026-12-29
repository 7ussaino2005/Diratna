# Sprint 4 – what changed

## New files
- `Diratna/Models/Feedback.swift` – a complaint or suggestion (`feedback` collection).
- `Diratna/Services/ExtrasService.swift` – terms of use in `settings/terms`, and sending / reading / replying to feedback.
- `Diratna/Views/Profile/AccountExtrasViews.swift` – Change password, Complaints & suggestions, Admin feedback list and reply, Terms page with an Edit button for the admin, Terms editor, Privacy policy, Contact & support.
- `CHANGES.md` – this file.

## Changed files
| File | Change |
|---|---|
| `Views/Auth/AuthViews.swift` | Login, Forgot password, Sign up, Verify email and Interests use `.scrollBounceBehavior(.basedOnSize)`: they only scroll when the content is taller than the screen. |
| `Services/AuthService.swift` | `usesPassword` and `changePassword(current:new:)` (re-authenticates, then updates the password). |
| `Views/Profile/ProfileViews.swift` | Settings: Change password. About: Privacy, Terms, Complaints (not for admin), Contact & support. New About text about Bahrain. My bookings: Upcoming / Past tabs and a summary (count, spent, points). |
| `Views/Admin/AdminViews.swift` | Dashboard links: Complaints & suggestions, Edit the terms of use. |
| `Views/Provider/ProviderViews.swift` | Request type chooser shows each type in its section colour; request rows use that colour; meetups ask for a *bus fee per person*; activities show *Available from*; events, activities and courses can set a *private parking price*. |
| `Models/Item.swift` | `parkingPrice` (0 = no private parking) and `hasPrivateParking`. |
| `Views/Detail/ItemDetailView.swift` | A *Private parking* tile with its price. |
| `Views/Detail/BookingAndReviewSheets.swift` | *Book private parking* (one car) switch, and a parking line in the receipt. |
| `ViewModels/BookingViewModel.swift`, `ViewModels/SessionViewModel.swift` | The parking price is added to the total (it is not discounted by rewards) and saved as `parking` on the booking. |
| `Services/SeedData.swift` | Demo: Escape Rooms has private parking (BD 5). |
| `Models/OtherModels.swift` | New request kind `activity` (published in Activities, bookable, has seats). `parkingPrice` on requests, `parking` on bookings, `Kind.offersParking` (events, activities, courses – not shops, ads or meetups). |
| `Models/UserType.swift` | Providers can send activities. |
| `ViewModels/RequestsViewModel.swift` | Approving an activity creates a bookable item with its capacity. Approved requests keep their parking price. |
| `ViewModels/RequestFormViewModel.swift` | Activities ask for capacity. Parking price field and check. |
| `Views/Admin/AdminViews.swift` (review) | Shows *Bus fee* for meetups and the private parking price. |
| `firestore.rules` | Providers may send `activity`; rules for `feedback/{id}` and `settings/terms`; a booking may add one parking spot only at the item's `parkingPrice`. |
| `README.md` | Mentions the Sprint 4 additions. |

## Listing price (admin sets it, organizer accepts or not)
- Admin taps **Accept & set price** and writes the price. 0 = free: it goes live at once.
- Above 0 the request becomes **priced** ("Accepted, waiting for payment"); the item is saved with `awaitingPayment: true` and nobody sees it yet.
- The organizer sees the price in *My requests* and the dashboard (*Waiting for your payment*):
  - **Pay and publish** (demo payment) → request `approved`, item `awaitingPayment: false`, live for visitors.
  - **The price doesn't suit me** → request back to `pending` with `declinedFee`; the admin sees "The organizer did not accept the last price" and can set a new price or reject.
- Files: `OtherModels.swift` (status `priced`, `fee`, `declinedFee`), `Item.swift` (`awaitingPayment`, `ownerId`, `requestId`), `FirestoreService.swift` (`approve(fee:)`, `payAndPublish`, `declinePrice`, hidden items filtered out), `RequestsViewModel.swift`, `AdminViews.swift` (`ApproveSheet`, *To pay* filter), `ProviderViews.swift` (`PriceOfferActions`), `ProviderDashboardView.swift`, `firestore.rules` (`paysPrice`, `declinesPrice`, `paidByOwner`).

## Firestore
- `requests/{id}`: new `fee`, `declinedFee`, `paidAt`, status can be `priced`. `items/{id}`: new `awaitingPayment`, `ownerId`, `requestId`.
- `items/{id}` and `requests/{id}`: new optional `parkingPrice`. `bookings/{id}`: new optional `parking`.
- `feedback/{id}`: userId, name, role, kind (`complaint`/`suggestion`), message, status (`new`/`done`), reply, createdAt, repliedBy, repliedAt. Only the sender and the admin can read it; only the admin replies.
- `settings/terms`: ar, en, updatedBy, updatedAt. Anyone reads; only the admin writes. If it does not exist the app shows the built-in terms.
- **Deploy the new `firestore.rules`** (Firebase console → Firestore → Rules, paste, Publish), otherwise sending feedback and saving terms will be refused.

## Not changed
`GoogleService-Info.plist` is not in the zip (as before). Put your own copy in `Diratna/` before building.
