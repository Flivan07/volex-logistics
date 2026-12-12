# Volex Logistics (Flutter)

A logistics app for **Volex** (Muscat, Oman) with three roles: **Customer**, **Driver** and **Admin**.
It uses Volex's brand colours (black `#0B0C0F` + red `#E11D2A`) and logo.

## Run it

```bash
flutter pub get
flutter run
```

Or in Chrome: `flutter run -d chrome`.

The app opens with an **intro animation**: a Volex truck drives in, stops and drives away, the
scene fades to white with the VOLEX logo, and the logo then glides up into its place on the
**login page** while the page fades in around it. Tap the intro to skip it.

Every page change shows a half-second **loader**: the page fades to white with a small truck
driving in the middle, then fades into the next page (`lib/widgets/page_loader.dart`).

While `kFirebaseConfigured` in `lib/main.dart` is `false`, the app runs in **demo mode** with
in-memory data (it resets when the app restarts). On the login page, tap **Admin**,
**Customer** or **Driver** to fill in a demo account, then **Log in**:

| Role     | Email               | Password       |
|----------|---------------------|----------------|
| Admin    | admin@volex.com     | Admin@123      |
| Customer | customer@volex.com  | Customer@123   |
| Driver   | driver@volex.com    | Driver@123     |

## Features

| Feature | Where |
|---|---|
| Sign up / log in / reset password, roles (customer, driver, admin) | `screens/login_screen.dart`, `signup_screen.dart` |
| Book a shipment: pickup & drop-off, cargo, weight, vehicle (bike/van/truck), route map, fare estimate | `book_shipment_screen.dart` |
| Fare = base fare + km × rate per vehicle, + 5% VAT at checkout | `models/vehicle_type.dart`, `FareBreakdown` in `models/shipment.dart` |
| Live tracking with map, driver marker, ETA and progress steps | `tracking_screen.dart`, `widgets/route_map.dart` |
| Payment (test mode): card / Volex Wallet / cash on delivery, mock gateway | `payment_screen.dart` |
| Receipt / invoice (copy to clipboard) and Payments list | `receipt_screen.dart`, `payments_screen.dart` |
| Reviews: 1–5 stars, quick tags, comment | `review_screen.dart` |
| Driver job board: accept jobs, picked up → in transit → delivered | `driver_jobs_screen.dart`, `shipment_detail_screen.dart` |
| Driver profile: online/offline, assigned vehicle, deliveries, rating, earnings | `driver_profile_screen.dart` |
| Admin: dashboard numbers, all shipments, register vehicles | `role_home_screen.dart`, `admin_vehicles_screen.dart` |
| Admin: approve drivers and map a vehicle to each driver | `admin_drivers_screen.dart` |
| Admin: **assign a driver** to a pending shipment (dispatch) | `shipment_detail_screen.dart` |
| Admin: **reviews & feedback** – average rating, star breakdown, per-driver rating, filter | `admin_reviews_screen.dart` |
| Intro animation (Remotion video) → login page | `intro_screen.dart`, `assets/video/volex_intro.mp4` |
| Shipment history with status filters | `shipment_list_screen.dart` |

Only **approved** drivers with a **mapped vehicle** can accept jobs; the vehicle's plate is saved on the shipment.

## Connect Firebase

1. `dart pub global activate flutterfire_cli` then `flutterfire configure`
2. In `lib/main.dart`, uncomment the `firebase_options.dart` import and the `options:` line,
   and set `kFirebaseConfigured = true`.
3. Enable **Email/Password** sign-in and **Cloud Firestore**.
4. Deploy the rules: `firebase deploy --only firestore:rules` (file: `firestore.rules`).
5. Create the admin: sign up normally, then in Firestore set `users/{uid}.role` to `admin`.

Collections: `users`, `driver_profiles`, `vehicles`, `shipments`.

## Google Maps (optional)

The map is drawn by the app (`widgets/route_map.dart`) so it works without an API key.
To use real Google Maps:

1. Add `google_maps_flutter` and `geolocator` to `pubspec.yaml`.
2. Put your key in `android/app/src/main/AndroidManifest.xml`:
   `<meta-data android:name="com.google.android.geo.API_KEY" android:value="YOUR_KEY"/>`
3. Replace `RouteMapView` with `GoogleMap` (markers for pickup, drop-off and driver).
4. For real GPS, have the driver app write its location to `driver_locations/{driverId}` and
   read it in `TrackingScreen` (see the comment at the top of that file).
5. Swap `roadDistanceKm` in `core/geo.dart` for the Google Directions API distance.

## Logo

Only the official VOLEX wordmark is used: `assets/images/logo_wordmark.png`
(login page, every dashboard, receipt, intro). Widgets in `lib/widgets/volex_logo.dart`:
`VolexWordmark` (for light backgrounds) and `VolexLogo` (the wordmark on a white pill, for dark
backgrounds). The app launcher icon (android/ios icon files) still shows the "V" emblem.

## Intro animation (Remotion)

The source of the intro video is the `volex_intro/` folder next to this app (React + Remotion).

```bash
cd ../volex_intro
npm install
npm run studio        # preview and tweak it in the browser
npm run render        # writes out/volex_intro.mp4
npm run copy-to-app   # copies it to volex_app/assets/video/
```

## Web demo

`flutter build web --no-web-resources-cdn` creates `build/web`. Serve that folder (for example
`python -m http.server 8080` inside it) and open http://localhost:8080. It must be served over
http; opening `index.html` directly from disk does not work.

## Build notes

Android uses Gradle 8.10.2, Android Gradle Plugin 8.7.3, Kotlin 2.1.0 and Java 17
(the earlier 8.3 / 8.1.0 / 1.8.22 combination fails with current Flutter and Firebase plugins).
If Android Studio asks, set **Gradle JDK** to 17 or newer.
