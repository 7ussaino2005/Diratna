# F3 (Sprint 4): Smart Search & Extended Filters

Abbas Sroor (`nxst-0`).

- **Area filter** using all 11 Bahrain areas from `Area.all`
- **Minimum rating filter** (3.5+, 4.0+, 4.5+) and **custom max price presets** (Free up to BD 50)
- **Quick toggles** for Bookable only, Open seats only, Women only and Senior friendly
- **Relevance-scored search** across title, area, place, description (`about`), group and sub-type (Arabic and English, diacritic-insensitive)
- **Recent searches** saved locally in `UserDefaults` (deduplicated, max 8, remove one or clear all) + popular keyword suggestions
- **Live result counts** on every filter option chip before applying

| File | What it does |
|---|---|
| `SearchFilterCriteria.swift` | Filter model, `SearchScoring` ranking/filtering logic and `RecentSearchStore` |
| `SmartSearchViewModel.swift` | MVVM state, live chip counts, price labels and recent search actions |
| `SmartSearchView.swift` | Bilingual SwiftUI screen (`SmartSearchView`) and `SmartSearchLink` card |

No Firestore or rules changes.

## Connect it (one line)

In `Views/Explore/ExploreViews.swift` inside `CategoriesView`:

```swift
SmartSearchLink()
```

## Test on a Mac

- [ ] Builds with no errors
- [ ] Exact title matches appear above description matches
- [ ] Area, rating, max price, bookable, open seats, women-only and senior-friendly filters combine correctly
- [ ] Recent searches persist after closing and reopening the app
- [ ] Arabic, Dark Mode, Dynamic Type and VoiceOver labels
