# F11 (Sprint 4): Admin request insights

Noor Kamal. Written with AI assistance (Claude).

- Late requests (3 days or more), oldest first. Tap one to approve or reject it
- Approval rate, number waiting, and the value of approved ads (demo payments)
- Requests by type, and the most used rejection reasons
- Share a short text summary without names or contacts

| File | What it does |
|---|---|
| AdminInsights.swift | Calculates the numbers from the requests |
| AdminInsightsView.swift | The screen, and the `AdminInsightsLink` row |

No Firestore or rules changes. It uses `RequestsViewModel` and `AdminRequestDetailView`.

## Connect it (one line)

`Views/Admin/AdminViews.swift`, at the top of the `List` in `AdminDashboardView`:

```swift
Section { AdminInsightsLink() }
```

## Test on a Mac

- [ ] Builds with no errors
- [ ] The totals match the admin panel
- [ ] Approving a late request removes it from the list
- [ ] Reasons written in Arabic and in English are counted together
- [ ] Arabic, Dark Mode, large text
