# Safe Circle

A Flutter app that helps you get home safely. Tell the app where you are going and who should watch over you, and they can follow your live location until you arrive. If you press SOS or miss your check-in, the app helps you alert them.


<p>
  <img src="screenshots/home.png" width="200">
  <img src="screenshots/active_trip.png" width="200">
  <img src="screenshots/tracker.png" width="200">
  <img src="screenshots/trip.png" width="200">
</p>

## Features

- Email and password accounts with a strong-password checklist (Firebase Authentication)
- A circle of trusted contacts, private to each user
- Plan a trip: pick the destination from search results, an arrival time, and who is watching
- Live tracking on a real-time map, shared with a 6-character trip code
- SOS and missed check-in alerts, written for you in your SMS app
- Trip history and lifetime stats
- Firestore security rules that validate every write

## Tech stack

Flutter, Dart, Firebase Authentication, Cloud Firestore, geolocator, flutter_map (OpenStreetMap), url_launcher

## Project structure

```
lib/
  core/        theme, formatters, validators
  models/      Contact, Trip
  services/    auth, contacts, trips, live location, SMS, place search
  widgets/     shared UI components
  features/    auth, home, trips, tracking, contacts, profile
```

## Run it with your own Firebase project

This repository does not include any Firebase configuration, so you use your own project and your own data. You need Flutter, Node.js and a Google account.

1. In the [Firebase console](https://console.firebase.google.com), create a project, enable **Email/Password** sign-in and create a **Firestore** database.
2. Install the tools: `npm install -g firebase-tools`, then `firebase login`, then `dart pub global activate flutterfire_cli`.
3. In the project folder, run `flutterfire configure` and choose your project. This generates `lib/firebase_options.dart`.
4. Publish the rules in `firestore.rules` (Firestore, Rules tab).
5. Run `flutter pub get`, then `flutter run`.

To test tracking, run the app on one device as the traveller and on another (for example `flutter run -d chrome`) as the tracker.

## Notes

- Alerts open in your SMS app and you tap Send, because phones do not let apps send SMS silently.
- Background location sharing works on Android only. Tested on Android.
- This app does not replace calling the emergency services.