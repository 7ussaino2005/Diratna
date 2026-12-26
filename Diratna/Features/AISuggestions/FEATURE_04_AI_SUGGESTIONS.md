# F4 (Sprint 4): Smart AI Suggestions & Outing Route Planner

Abbas Sroor (`nxst-0`).

- **Ranked AI suggestions** with match percentage badge and clear bilingual explanation (mood, rating, value, distance, seats left)
- **On-device AI explanation polish** using `AISummaryService.explainPick` (Apple Foundation Models) with safe deterministic fallback
- **Area-aware outing planning** using Haversine distance (`OutingRouteHelper`) to keep stops closer together and display estimated travel distance/time
- **Swap any single stop** for the next best alternative that still fits the group size, opening hours and remaining budget
- **Save & share outing plans**: persist favorite plans locally in `UserDefaults` and share a formatted bilingual itinerary with `ShareLink`
- **Accessibility filters**: optional Women-only and Senior-friendly toggles alongside mood, group, time, budget and area

| File | What it does |
|---|---|
| `AISuggestionModels.swift` | Preferences, models, `OutingRouteHelper`, `AISuggestionEngine` and `SavedOutingPlanStore` |
| `AISuggestionsViewModel.swift` | MVVM state, ranked picks, route plan generation, stop swapping and saving |
| `AISuggestionsView.swift` | Bilingual SwiftUI screen (`AISuggestionsView`) and `AISuggestionsLink` card |

No Firestore or rules changes.

## Connect it (one line)

In `Views/Lucky/LuckyAndPlanner.swift` inside `LuckyPickView` (or `Views/Home/HomeView.swift`):

```swift
AISuggestionsLink()
```

## Test on a Mac

- [ ] Builds with no errors
- [ ] Ranked suggestions update immediately when mood, group, area or budget changes
- [ ] Multi-stop plan shows distance/time between stops and respects group budget and opening hours
- [ ] Tapping Swap replaces only that stop without duplicates
- [ ] Saved plans persist after reopening the app; ShareLink produces clean Arabic/English text
- [ ] Arabic, Dark Mode, Dynamic Type and VoiceOver labels
