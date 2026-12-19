# Feature 10 – Admin Approval

Shops and organizers submit a listing (shop, event, course, meetup or paid ad). Nothing goes live until an **admin approves it**. If the admin **rejects** it, a **reason is required** and the shop sees it, fixes the request and resubmits.

## Files

| File | Layer | What it does |
|---|---|---|
| `ApprovalRequest.swift` | Model | Request kinds, status (`pending` / `approved` / `rejected`), reason, ad placement & cost, Firestore mapping |
| `AdminApprovalService.swift` | Service | Firestore: submit, fetch (all or by owner), update status/reason, publish approved items |
| `AdminApprovalViewModel.swift` | ViewModel (`@Observable`) | Submit (with Cloudinary logo upload), resubmit, approve, reject, counts |
| `ApprovalSubmitView.swift` | View (shop) | `Form` with `Picker`, `TextField`, `Stepper`, `PhotosPicker`, validation |
| `ApprovalApprovalMyRequestsView.swift` | View (shop) | List of the shop's requests with status and rejection reason, resubmit |
| `ApprovalDashboardView.swift` | View (admin) | Counters, status filter (segmented `Picker`), list of requests |
| `ApprovalRequestDetailView.swift` | View (admin) | Full request, **Approve** / **Reject** buttons |
| `RejectReasonSheet.swift` | View (admin) | Ready-made reasons + free text; the Reject button is disabled until a reason exists |
| `RequestComponents.swift` | View | `ApprovalRequestRow` and `ApprovalStatusPill`, shared by shop and admin screens |

## Flow

```
Shop: ApprovalSubmitView ──► requests/{id}  status = pending
                                   │
Admin: ApprovalDashboardView ─► ApprovalRequestDetailView
                                   │
              ┌────────── Approve ─┴─ Reject (reason required) ──────────┐
              ▼                                                          ▼
   items/{req-id} created (live in app)                 status = rejected, reason saved
   status = approved                                    Shop sees reason in ApprovalApprovalMyRequestsView
                                                         → "I've fixed it, resubmit" → pending
```

## Who is an admin?

`users/{uid}.role == "admin"`. The Admin section in Profile only appears for admins.
To make an account admin: Firebase console → Firestore → `users` → the user → set `role` to `admin`.

## Firestore

```
requests/{id}
  ownerId, ownerName, kind (shop|event|course|gathering|ad)
  title, area, place, dates, price, about, contact, logoURL
  status (pending|approved|rejected), reason
  adPlacement, adDays, adCost, createdAt
```

`firestore.rules` lets a shop read only its own requests, and only admins (or the owner) update them.

## Demo script (≈2 min)

1. Normal account → Profile → **Add your shop** → fill the form, add a logo → Submit.
2. **My requests** shows *Under review*.
3. Admin account → Profile → **Admin panel**: counters and the new request.
4. Reject without a reason → button disabled. Pick "Photos are unclear" + note → Reject.
5. Back on the shop account: the red reason appears → **Resubmit**.
6. Admin approves → the item appears in the app (New openings) immediately.

## Possible questions

- **Why is the reason required?** So the shop knows exactly what to fix; enforced in the UI (`.disabled(reason.isEmpty)`).
- **How does the approved item get into the app?** `AdminApprovalViewModel.approve` builds an `Item` from the request and saves it to `items`, then reloads the catalog.
- **Where is the logo stored?** Cloudinary (`CloudinaryService`), only the URL is saved in Firestore.
