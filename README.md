# ChronoVault — Watch Marketplace with Virtual Try-On

A luxury watch e-commerce app built with Flutter. Browse a curated catalog,
buy with a full cart/checkout flow, open your own boutique to sell watches to
other users, and try any watch on your wrist with the AR-style camera try-on.

## What's inside

| Area | Features |
|---|---|
| **Auth** | Email/password sign-up & sign-in with Firebase Auth (demo mode fallback until Firebase is configured) |
| **Shop** | Home with hero banner, categories, featured carousel, new arrivals; Explore with search, category chips, price-range filter, sorting |
| **Product** | Full spec sheets (movement, caliber, case, crystal, water resistance, power reserve), reviews, stock, sale/limited/new badges, hero animations |
| **Cart & Checkout** | Quantity steppers, swipe-to-remove, promo code (`CHRONO10` = 10% off), free shipping over $2,000, address + payment form, order confirmation |
| **Orders & Wishlist** | Persistent order history and wishlist |
| **Selling** | "Become a seller" onboarding, boutique profile, publish/remove listings, community listings appear in Home & Explore for everyone (synced via Firestore) |
| **Try-On (AR)** | Real wrist tracking: the camera stream runs through ML Kit's on-device pose detector, and a 3D-rendered watch snaps to your wrist — it follows your arm, rotates with the forearm, scales with distance and tilts in perspective. Pinch fine-tunes fit; manual drag/pinch/twist mode and an illustrated studio wrist remain as fallbacks |

### The unique bit: procedural watches

No stock photos. Every watch in the store — including ones sellers create — is
**drawn live by a custom renderer** (`lib/widgets/watch_face.dart`): case,
bezel, guilloché dial, indices, date window, chronograph subdials, strap… and
the hands tick with the real time. Sellers don't upload photos; they **design
their watch** (case shape, bezel, dial colors, hands, strap, complications) in
a live-preview studio when creating a listing.

### The AR engine

The try-on tab (`lib/screens/try_on_screen.dart`) does markerless wrist
tracking with **Google ML Kit pose detection** — no cloud calls, no ARCore
dependency, works on any Android device:

1. The camera preview stream (NV21) is fed frame-by-frame to the on-device
   pose detector.
2. The wrist, elbow and index-finger landmarks of whichever arm is most
   visible are mapped into screen space (uniform cover-fit transform).
3. A 3D watch (`lib/widgets/watch_3d.dart`) is anchored just above the wrist
   crease: in-plane rotation follows the forearm direction, scale follows the
   forearm's apparent length (refined by hand size), and the landmark depth
   (z) pitches the dial toward or away from the camera in true perspective —
   extruded case walls, a sliding crystal specular and a contact shadow sell
   the depth. Exponential smoothing keeps it steady; a haptic tick fires when
   the wrist locks.

The dummy catalog (12 watches across six fictional maisons — Aurelius Genève,
NordKapp, Meridian & Co., Hirsch & Sohn, Okamoto Seisakusho, Atelier Lumen,
Vesper, Isarov, Kestrel) lives in `lib/data/dummy_watches.dart` with complete,
realistic specifications and reviews.

## Getting started

```bash
flutter pub get
flutter run
```

The app runs immediately in **demo mode** (local accounts, local persistence)
until you connect Firebase.

## Connecting Firebase (project: `ecommerce`)

1. Install the CLIs and sign in:
   ```bash
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```
2. From the project root, generate real keys into `lib/firebase_options.dart`:
   ```bash
   flutterfire configure --project=ecommerce
   ```
3. In the [Firebase console](https://console.firebase.google.com/):
   - **Authentication → Sign-in method** → enable **Email/Password**
   - **Cloud Firestore** → create a database
4. Suggested Firestore security rules:
   ```
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{uid} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
         match /orders/{order} {
           allow read, write: if request.auth != null && request.auth.uid == uid;
         }
       }
       match /listings/{id} {
         allow read: if true;
         allow create, update, delete: if request.auth != null
           && request.resource.data.sellerId == request.auth.uid;
       }
     }
   }
   ```
5. Run the app again — the demo-mode banners disappear and accounts, orders
   and community listings sync to the cloud.

### What Firebase stores

- `users/{uid}` — profile (name, email, seller flag, boutique info)
- `users/{uid}/orders/{orderId}` — order history
- `listings/{id}` — community watch listings (visible to all users)

## Project layout

```
lib/
  main.dart                     app entry, providers
  theme.dart                    design system (obsidian + gold)
  firebase_options.dart         placeholder — regenerate with flutterfire
  models/watch.dart             product, style DNA, orders, seller profile
  data/dummy_watches.dart       the house catalog
  services/auth_service.dart    Firebase Auth + demo-mode fallback
  providers/app_state.dart      cart, wishlist, orders, listings (+Firestore sync)
  widgets/watch_face.dart       the procedural watch renderer
  widgets/common.dart           cards, badges, helpers
  screens/                      splash, auth/, shell, home, explore,
                                product detail, cart, checkout, orders,
                                wishlist, profile, seller/, try-on
```

## Notes

- Promo code for testing checkout: **CHRONO10**
- Camera try-on needs a physical device for the real experience; emulators and
  desktops automatically get the illustrated wrist fallback.
- Checkout is a simulation — no payment provider is wired up.
