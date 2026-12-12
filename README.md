# Diratna – ديرتنا

**Everything happening in Bahrain, in one place.**

Diratna is an iOS app for discovering events, activities, courses, weekly meetups and new openings across Bahrain. People can book, review, save places and earn points. Shops and organizers can submit listings, which an admin approves or rejects with a reason. The app works in Arabic and English.

IT8108 Mobile Programming – Section 05, Group 03 – Bahrain Polytechnic

## Features

| # | Feature | Member |
|---|---|---|
| F1 | Sign up, log in with username or email, email verification, password reset, interests | Hussain Alaskari |
| F2 | Home: greeting, points, category tiles, featured carousel, one section per category | Hussain Alaskari |
| F3 | Search, sort, filters, list / grid | Abbas Sroor |
| F4 | AI review summary, "Pick for me" with a reason, outing planner | Abbas Sroor |
| F5 | Booking: day, time, people, payment method, reward discount, booking ID, live seats | Ali Kadhem |
| F6 | Profile: edit details, saved items, bookings, hobby log, language, appearance | Hanin Towker |
| F7 | Points and rewards: +50 per booking, +20 per review, rewards used as a discount | Ali Kadhem |
| F8 | Star rating and comment, average rating updated in Firestore | Ali Kadhem |
| F9 | Shops submit a listing or paid ad, follow its status, fix and resubmit | Hanin Towker |
| F10 | Weekly meetups for seniors, girls and youth, with meeting point and seats left | Noor Kamal |
| F11 | Admin dashboard: approve, or reject with a required reason | Noor Kamal |

Payments are a demo: the method is saved, but no money is taken.

## Tech stack

- Swift and SwiftUI, iOS 26.0 or later, iPhone and iPad
- MVVM: Views display, ViewModels (`@Observable`) hold state and logic, Services talk to Firebase
- Firebase Authentication, Cloud Firestore and Analytics
- MapKit, PhotosPicker, Foundation Models (Apple Intelligence, with a fallback)
- Cloudinary for images

## Setup

1. Open `Diratna.xcodeproj` and wait for the Firebase package to download.
2. In the [Firebase console](https://console.firebase.google.com), add an iOS app with the Bundle ID `com.group3.Diratna`.
3. Download `GoogleService-Info.plist` and put it in the `Diratna/` folder. Git ignores it: **never commit it**.
4. In Firebase, enable **Authentication → Email/Password** and create a **Firestore** database.
5. Paste `firestore.rules` into **Firestore → Rules** and publish.
6. Run the app and sign up.
7. To become an admin, open `users/{your uid}` in the Firebase console and change `role` to `admin`.
8. Pull down on the Profile screen to refresh, then tap **Load demo data**.
9. Optional, for photos: put your cloud name and an *unsigned* upload preset in `Services/CloudinaryService.swift`.

## Firestore data model

| Path | Fields |
|---|---|
| `users/{uid}` | firstName, lastName, username, email, phone, role, points, interests, saved, rewards, lastBookingId, lastReviewItemId |
| `users/{uid}/hobbies/{id}` | title, category, date, note |
| `usernames/{username}` | uid, email (login by username and unique names) |
| `items/{id}` | category, title / area / place / about / time (AR + EN), start, end, weekdays, price, ages, audience, subType, symbol, imageURL, photoName, latitude, longitude, bookable, rating, reviewCount, capacity, joined, group, meetPoint, adPlacement, offer, isSample |
| `items/{id}/reviews/{uid}` | userId, userName, rating, text, createdAt (one review per person) |
| `bookings/{id}` | userId, itemId, itemTitle, date, time, people, total, discount, payment, rewardId, createdAt |
| `requests/{id}` | ownerId, ownerName, kind, title, area, place, dates, start, end, price, about, contact, logoURL, capacity, group, meetPoint, adPlacement, adDays, adCost, status, reason, createdAt |

Bookings and reviews use Firestore transactions, so seats, ratings and points always change together.

## Project structure

```
Diratna/
├── App/          Entry point and first screen
├── Core/         Theme, language helper, formatters
├── Models/       Data types and their Firestore fields
├── Services/     Firebase, Cloudinary, AI, demo data
├── ViewModels/   State and logic
├── Views/        Screens
└── Resources/    Font and its licence
```

## Credits

- Font: Alexandria, SIL Open Font License (`Diratna/Resources/OFL.txt`)
- Items marked **Sample** are demo data
- Parts of this project were developed with AI assistance (Claude)
