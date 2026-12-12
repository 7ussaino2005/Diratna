# Diratna – ديرتنا

**Everything happening in Bahrain, in one place.**

Diratna is an iOS app for discovering events, activities, courses, weekly meetups and new openings across Bahrain. People can book, review, save places and earn points. Shops and organizers can submit listings, which an admin approves or rejects with a reason. The app works in Arabic and English.

IT8108 Mobile Programming – Section 05, Group 03 – Bahrain Polytechnic

## Features

| # | Feature | Member |
|---|---|---|
| F1 | Sign up as an Explorer, Activity Provider or Community Host, log in with username or email, email verification, password reset, interests | Hussain Alaskari |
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

## User types

| Type | `role` in Firestore | Can do |
|---|---|---|
| Explorer | `user` | Discover, book, review and save |
| Activity Provider | `provider` | Everything above, and send shops, events, courses and ads for review |
| Community Host | `host` | Everything an Explorer can, and send meetups and events for review |
| Admin | `admin` | Approve or reject requests. Cannot be chosen at sign-up |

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
- Free photos found through Openverse:
  - `wonder_festival`: CC0, <https://www.rawpixel.com/image/3286001/free-photo-image-france-amusement-park-cc0>
  - `football_pitch`: CC0, <https://stocksnap.io/photo/soccer-field-5FKA3VHPRW>
  - `kids_football`: CC0, <https://www.rawpixel.com/image/5916861/image-public-domain-green-free>
  - `tennis_court`: CC0, <https://stocksnap.io/photo/tennis-racket-8ODE0WIMD9>
  - `girls_meetup`: CC0, <https://stocksnap.io/photo/coffee-cappuccino-9QUVG8OY1I>
  - `fereej_cafe`: CC0, <https://stocksnap.io/photo/cafe-coffee-0DFCQK31OQ>
  - `cupcakes`: CC0, <https://stocksnap.io/photo/cupcakes-icing-KDOALRLDV8>
  - `farmers_market`: CC0, <https://www.rawpixel.com/image/3284018/free-photo-image-farmers-market-vegetables-store-fruit-shop>
  - `pony_ride`: CC0, <https://www.rawpixel.com/image/6050868/free-public-domain-cc0-photo>
  - `cycling`: Public Domain Mark, <https://www.flickr.com/photos/115357548@N08/51847242395>
  - `cake_decorating`: CC0, <https://stocksnap.io/photo/birthday-cake-W7T1J6B7DM>
  - `first_aid`: Public Domain Mark, <https://www.flickr.com/photos/156869144@N02/52197642417>
  - `phone_photography`: CC0, <https://stocksnap.io/photo/holding-smartphone-4PMYDANTCD>
- Photos from Wikimedia Commons (made smaller; `clothes_store` is also cropped):
  - `museum_visit`: Zairon, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), <https://commons.wikimedia.org/wiki/File:Manama_Bahrain_National_Museum_Exterior_2.jpg>
  - `dilmun_mounds`: Think Heritage / Melanie Münzner, [CC BY-SA 1.0](https://creativecommons.org/licenses/by-sa/1.0), <https://commons.wikimedia.org/wiki/File:Bahrein-site_1542_0002.jpg>
  - `horse_racing`: Gabby Canonizado, [CC BY 2.0](https://creativecommons.org/licenses/by/2.0), <https://commons.wikimedia.org/wiki/File:Horse_Race_Complex_03.jpg>
  - `elders_meetup`: Abdulla Al Muhairi, [CC BY 2.0](https://creativecommons.org/licenses/by/2.0), <https://commons.wikimedia.org/wiki/File:A_dallah_of_Arabic_coffee.jpg>
  - `color_run`: U.S. Army / Sgt. Duong Le, Public domain, <https://commons.wikimedia.org/wiki/File:Dash_of_Color_5K_Run_(9652548).jpg>
  - `clothes_store`: Wikiklrsc, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0), <https://commons.wikimedia.org/wiki/File:PRIMARK_store_Boston_Massachusetts_09172015.jpg>
  - `muharraq_nights`: Zairon, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), <https://commons.wikimedia.org/wiki/File:Muharraq_Bayt_Siyadi_Minarett.jpg>
  - `home_evening`: Ahmed Ali, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0), <https://commons.wikimedia.org/wiki/File:Manama_Night_(59168542).jpeg>
  - `home_morning`: Zairon, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0), <https://commons.wikimedia.org/wiki/File:Manama_Bahrain_Bay_03.jpg>
- The other photos and the drawings come from the group's Figma prototype
- The Apple Pay and BenefitPay logos belong to their owners and only label the demo payment options
- Parts of this project were developed with AI assistance (Claude)
