# FoodMap

A personal food review notebook for Android. Capture every restaurant you visit — photo, star rating, notes, location — and see them all on a real map of Vietnam.

The app runs entirely on your device: no backend, no API keys, no billing accounts. The only outbound traffic is to OpenStreetMap (for the map) and Nominatim (for converting addresses to coordinates).

---

## Screenshots

<table>
  <tr>
    <td align="center" width="33%">
      <img src="screenshots/01-dashboard.png" alt="Dashboard" /><br/>
      <b>Dashboard</b><br/>
      <sub>Time-of-day greeting · 4-stat grid · recent reviews</sub>
    </td>
    <td align="center" width="33%">
      <img src="screenshots/02-reviews-list.png" alt="Reviews list" /><br/>
      <b>Reviews — List view</b><br/>
      <sub>Search · date range · 8 category chips · swipe to delete</sub>
    </td>
    <td align="center" width="33%">
      <img src="screenshots/03-reviews-map.png" alt="Reviews map" /><br/>
      <b>Reviews — Map view</b><br/>
      <sub>OpenStreetMap tiles · category-colored pins · auto-fit camera</sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="screenshots/04-profile.png" alt="Profile" /><br/>
      <b>Profile</b><br/>
      <sub>Editable name &amp; avatar · stats · change password</sub>
    </td>
    <td align="center">
      <img src="screenshots/05-drawer.png" alt="Drawer" /><br/>
      <b>Drawer</b><br/>
      <sub>User header · navigation · settings · sign out</sub>
    </td>
    <td align="center">
      <img src="screenshots/06-settings.png" alt="Settings" /><br/>
      <b>Settings</b><br/>
      <sub>Theme · toggles · JSON export · clear all</sub>
    </td>
  </tr>
</table>

---

## Features

- **Local sign-up / sign-in** — accounts live on the device, session persists across launches
- **Full CRUD on reviews** — title, restaurant, 5-star rating, description, address, photo
- **8 food categories** — Rice, Noodles, Coffee, Hotpot / BBQ, Fast food, Dessert, Street food, Other
- **Camera and gallery** — capture food photos or pick from existing ones; copied into the app's private folder so they persist across cache clears
- **Filtering** — by category, date range, and free-text search across title / restaurant / description
- **Stats dashboard** — total reviews, average rating, top category, photo count
- **Map view** — every review with an address is automatically pinned on an OpenStreetMap map of Vietnam, colored by category; tap a pin to preview or edit
- **Profile** — editable display name, avatar, stats, password change
- **Settings** — Light / Dark / System theme that flips instantly, JSON export to clipboard, clear-all-data
- **About** — version, feature list, tech stack, permissions

---

## Tech stack

| Layer | Choice | Why |
|---|---|---|
| Framework | Flutter 3.41 (Dart 3) | Single codebase, fast rendering |
| Local DB | Hive 2.2 | Tiny binary NoSQL, no SQL boilerplate |
| Map | flutter_map 7.0 + OpenStreetMap | Free, no API key |
| Geocoding | Nominatim HTTP API | Free, no API key, street-level VN accuracy |
| Image picker | image_picker 1.0 | Camera + gallery in one API |
| Permissions | permission_handler 11.3 | Runtime camera permission |
| Filesystem | path_provider 2.1 | Documents directory for photos |
| Unique IDs | uuid 4.5 | UUID v4 for review IDs |
| Date format | intl 0.19 | Localized date strings |
| HTTP | http 1.2 | Nominatim REST calls |

---

## Architecture

The app follows a strict three-layer split. Screens never touch the database directly — they always go through a service.

```
Screens (UI layer)
  Login · Register · MainShell · Dashboard · Reviews
  AddEditReview · Profile · Settings · About
              │
              ▼ method calls
Services (logic layer)
  AuthService · ReviewService · GeocodingService · SettingsService
              │
              ▼ read / write
Data layer
  Hive boxes: users · session · reviews · settings
  Local filesystem: review and avatar photos
```

### Folder layout (`lib/`)

```
lib/
├── main.dart                     # Entry point — initializes Hive, opens boxes, decides home
├── app_theme.dart                # Colors, 8 categories, light/dark themes
├── models/
│   ├── review_model.dart         # ReviewModel — 13 fields with @HiveField annotations
│   ├── review_model.g.dart       # Auto-generated TypeAdapter
│   ├── user_model.dart           # UserModel — email, password, name, avatar, createdAt
│   └── user_model.g.dart         # Auto-generated TypeAdapter
├── services/
│   ├── hive_boxes.dart           # Box name constants
│   ├── auth_service.dart         # login / register / logout / current user / change password
│   ├── review_service.dart       # CRUD / filter chain / stats / clear-all
│   ├── geocoding_service.dart    # Nominatim HTTP wrapper
│   └── settings_service.dart     # Theme mode / toggles
├── screens/
│   ├── login_screen.dart
│   ├── register_screen.dart
│   ├── main_shell.dart           # BottomNav + Drawer + FAB
│   ├── dashboard_screen.dart     # Welcome card + stats grid + recent list
│   ├── reviews_screen.dart       # Search + filters + list/map toggle
│   ├── add_edit_review_screen.dart  # Form + camera + geocoding
│   ├── profile_screen.dart
│   ├── settings_screen.dart
│   └── about_screen.dart
└── widgets/
    ├── star_row.dart             # Reusable 5-star display
    ├── review_tile.dart          # Reusable card for a single review
    └── review_map.dart           # flutter_map widget with custom pins
```

### Reactive UI without a state library

Every Hive box exposes a `.listenable()`. Screens wrap reactive sections with `ValueListenableBuilder`. When data in a box changes, every subscribed widget rebuilds automatically.

```dart
ValueListenableBuilder<Box<ReviewModel>>(
  valueListenable: Hive.box<ReviewModel>('reviews').listenable(),
  builder: (context, box, _) {
    final items = ReviewService.getAllReviews();
    return ListView(...);
  },
)
```

Adding a review fires a box-change event → Dashboard stats, Reviews list, and Map view all refresh on their own. The same pattern drives instant dark-mode switching — the `MaterialApp` itself listens to the settings box.

### Hive schema evolution

Models use `@HiveField(N)` annotations. The numbers are write-once: adding a new field uses the next free number. Old records load fine with the new fields as `null`. No migration code, no data loss. This is how `latitude` and `longitude` were added in the map feature without breaking pre-existing reviews.

### Storage layout on the device

```
/data/data/com.foodmap.foodmap_app/
├── app_flutter/
│   ├── users.hive             # UserModel records
│   ├── session.hive           # The signed-in email (single key)
│   ├── reviews.hive           # ReviewModel records
│   └── settings.hive          # Theme mode + toggles
└── files/
    ├── avatars/               # Profile pictures (timestamped JPEGs)
    └── reviews/               # Review photos (timestamped JPEGs)
```

Photos are not stored inside Hive; only the file paths are. Hive stays small and fast; photos live as regular files.

---

## Build and run

### Requirements

- Flutter SDK 3.0 or higher
- Android Studio (or VS Code with the Flutter extension)
- JDK 11+
- An Android device or emulator running API 21+

Run `flutter doctor` to verify the environment.

### Setup

```bash
git clone https://github.com/NguyenQuan297/FoodMap_MobileApp.git
cd FoodMap_MobileApp
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

The last command regenerates the Hive `TypeAdapter` files in `lib/models/`.

### Run on a device

```bash
flutter devices                    # list connected devices/emulators
flutter run -d <device-id>         # build, install, and run
```

### Build a release APK

```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

Copy the APK to a phone and tap to install (allow "Install unknown apps" from your file manager).

---

## Permissions

The app declares the following permissions in `android/app/src/main/AndroidManifest.xml`:

- **`CAMERA`** — for taking photos of food and avatars
- **`READ_MEDIA_IMAGES`** (API 33+) / **`READ_EXTERNAL_STORAGE`** (API ≤ 32) — for picking existing photos
- **`INTERNET`** + **`ACCESS_NETWORK_STATE`** — for loading map tiles and calling Nominatim

The camera permission is requested at runtime the first time you tap "Take photo".

---

## Key flows

### Sign up

1. From Login, tap **Sign up**.
2. Fill name, email, password, confirm password. Validators run on submit.
3. `AuthService.register()` checks for duplicate email and stores the new user in the `users` box.
4. Screen pops back to Login with a confirmation SnackBar.

### Sign in

1. Enter email and password.
2. `AuthService.login()` validates, looks up the user, compares the password.
3. On success, the user's email is written to the `session` box and the user lands on `MainShell`.
4. The session persists across app restarts.

### Add a review with map pin

1. Tap the **Add** FAB.
2. Fill the form. Pick a photo from camera or gallery — the file is copied into the app's documents folder.
3. Hit **Add review**.
4. The button shows "Looking up location..." while `GeocodingService.geocode()` calls Nominatim.
5. The button shows "Saving..." while `ReviewService.addReview()` writes to Hive.
6. A SnackBar appears: "Added · pin placed on map" (or "address not found, no pin" if geocoding failed).
7. The Dashboard, Reviews list, and Map view all refresh automatically thanks to `ValueListenableBuilder`.

### Edit / delete a review

- Tap a tile in the list **or** tap a pin on the map → bottom sheet → Edit.
- The form opens prefilled. Geocoding only re-runs if the address changed.
- In edit mode, the AppBar has a delete icon that runs a confirm dialog.

### Filtering

- Reviews tab → date-range chip (opens a date picker) + 8 category chips + text search bar.
- Filters chain together — the list and the map both honor the same filter state.

### Sign out

Drawer → **Sign out** → confirm. `AuthService.logout()` deletes the session key. The route stack is cleared with `pushAndRemoveUntil` so the back button can't return to the main app. User data is preserved.

---

## Testing on an emulator

If you see "Lost connection to device" while running, try:

```bash
flutter run -d <device-id> --no-dds
```

If geocoding fails on the emulator, make sure the emulator has internet:

```bash
adb -s <emulator-id> shell ping -c 3 8.8.8.8
```

For best results, use a system image with **Google APIs** rather than plain AOSP, and ensure WiFi is enabled in the emulator.

---

## Project stats

- 24 Dart files, ~3000 lines of code
- 10 screens, 5 services, 3 reusable widgets, 2 Hive models
- 4 Hive boxes (users, session, reviews, settings)
- 8 food categories
- 0 paid services, 0 API keys, 0 state management libraries

---

## License

This project is for educational and personal use. Map data © OpenStreetMap contributors, distributed under the [Open Database License](https://www.openstreetmap.org/copyright).
