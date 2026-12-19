# Feature 9 – XP Rewards

Users earn XP (shown as **"points" / "نقاط"** in the app) for using Diratna, level up, and spend their balance on rewards that give them a voucher code.

## Files

| File | Layer | What it does |
|---|---|---|
| `XPModels.swift` | Model | `XPAction` (how much each action earns), `XPTransaction` (history line), `XPReward` (catalog), `Redemption` (voucher), `XPLevel` (levels and progress) |
| `XPService.swift` | Service | Firestore reads/writes: `award`, `redeem`, `history`, `redemptions` |
| `XPRewardsViewModel.swift` | ViewModel (`@Observable`) | Loads history and vouchers, redeems rewards, updates the balance |
| `XPRewardsView.swift` | View | Rewards screen (`List`), `XPLevelCard`, and `XPBalanceCard` used on Home |

The feature is self-contained in this folder. Other screens earn XP with one call: `await XPService.shared.award(.booking, to: uid, note: item.title)` (also `.review` and `.welcome`).

## How XP is earned

| Action | XP | Where it's triggered |
|---|---|---|
| Finish sign-up (`welcome`) | +100 | call `XPService.award(.welcome)` after onboarding |
| Booking / registration (`booking`) | +50 | call `XPService.award(.booking)` after a booking |
| Writing a review (`review`) | +20 | call `XPService.award(.review)` after a review |
| Redeeming a reward (`redeem`) | − cost | `XPRewardsViewModel.redeem` |

## Levels (based on lifetime XP, so spending never lowers your level)

| Level | Name | From |
|---|---|---|
| 1 | Explorer – مستكشف | 0 |
| 2 | Adventurer – مغامر | 200 |
| 3 | Diratna Expert – خبير ديرتنا | 500 |
| 4 | Bahrain Ambassador – سفير البحرين | 1000 |

## Firestore

```
users/{uid}
  points          Int   current balance (spendable)
  lifetimePoints  Int   total ever earned (level)
users/{uid}/xpHistory/{id}    action, points (+/−), note, createdAt
users/{uid}/redemptions/{id}  rewardId, title, code, cost, createdAt
```

- Earning uses a **batch**: increment `points` and `lifetimePoints` + add a history line, all or nothing.
- Redeeming first **reads the balance from the server**, refuses if it's too low, then a batch decreases `points`, saves the voucher and the history line.
- `FieldValue.increment` avoids race conditions when two actions happen at the same time.

## Demo script (≈2 min)

1. New account → onboarding → Home shows **100 points** and level **Explorer**.
2. Book an activity → confirmation shows **+50** → Home balance updates.
3. Write a review → **+20**.
4. Profile → Points & rewards: show level progress, history (+100, +50, +20).
5. Redeem "Free bus ride" (150) → voucher code appears in **My vouchers**, history shows −150, level stays the same.
6. Show Firestore console: `users/{uid}/xpHistory` and `redemptions`.

## Possible questions

- **Why two fields (`points` and `lifetimePoints`)?** So spending doesn't make users lose their level.
- **Why a batch?** The balance and the history must always match.
- **Where is the state kept?** `XPRewardsViewModel` (`@Observable`), owned by the view with `@State`; the balance lives in `SessionViewModel.user.points` shared via `@Environment`; `lifetimePoints` is read from Firestore by `XPService.lifetimePoints`.
