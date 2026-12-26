# F10 (Sprint 4): Meetups this week

Noor Kamal. Written with AI assistance (Claude).

- A 7-day strip, group filter (Seniors, Girls, Youth) and "only with seats left"
- Each card shows the time, meeting point, bus fee and seats left
- The bell sets a local reminder: 8 PM the day before, or 2 hours before if that has passed

| File | What it does |
|---|---|
| MeetupSchedule.swift | Works out the next date of a weekly meetup and the reminder time |
| MeetupReminderService.swift | Adds and removes the local notification |
| MeetupWeekViewModel.swift | Filters and reminder state (MVVM) |
| MeetupWeekView.swift | The screen, and the `MeetupWeekLink` card |

No Firestore or rules changes.

## Connect it (one line)

`Views/Home/HomeView.swift`, under `section(.gatherings)`:

```swift
MeetupWeekLink().padding(.horizontal)
```

## Test on a Mac

- [ ] Builds with no errors
- [ ] Each meetup is under the right day; one that already started today moves to next week
- [ ] Group filter, day filter and seats filter
- [ ] Bell on, bell off, and notifications refused
- [ ] Arabic, Dark Mode, large text
