# Lab 10: Flutter UI, Navigation, Local Data and REST API

Labsheet: [`../labsheets/Lab10.pdf`](../labsheets/Lab10.pdf)

## Overview

**Student Notes Manager** is a multi-screen Flutter (Dart) app with five screens connected through named routes:

- a responsive home grid (`LayoutBuilder`: 2 columns on phones, 4 above 600 px);
- an **Add Note** form with validation;
- a **Saved Notes** screen backed by `shared_preferences`;
- an **API Data** screen that loads posts from `https://jsonplaceholder.typicode.com/posts` through `http` and a `FutureBuilder` with loading, error + Retry, empty and data states;
- a **Device Feature** screen that opens `https://flutter.dev` with `url_launcher`.

State uses `setState()` only, as the sheet requires. The Quick Practical Challenge, a **Favourite post** feature, is a star on each API row. The chosen title is saved with `shared_preferences` and shown in a card at the top of the screen, and it survives an app restart.

The project was created with `flutter create --org com.campuseats --platforms=android,ios,web student_notes_manager` (Flutter 3.47.2, Dart 3.13.2).

Packages: `http ^1.6.0`, `shared_preferences ^2.5.6`, `url_launcher ^6.3.3`.

## What was built (task → file map)

All paths are relative to `student_notes_manager/`.

| Task | What | File |
|---|---|---|
| 01 | Project created and run, plus a starter-app check | `pubspec.yaml` |
| 02 | Folder organization: `models/`, `screens/`, `services/`, `widgets/` | `lib/…` |
| 03 | Named routes `/`, `/add-note`, `/saved-notes`, `/api-data`, `/device-feature`; `Navigator.pushNamed` and back navigation | `lib/main.dart`, `lib/screens/home_screen.dart` |
| 04 | Responsive home grid with `LayoutBuilder` (2 or 4 columns) and fixed-height tiles with ellipsized text, so there is no overflow at 360 px | `lib/screens/home_screen.dart` |
| 05 | `Form` + `GlobalKey<FormState>`: title (required, ≥3 chars), description (required, ≥10 chars), category `DropdownButtonFormField` (Study/Assignment/Exam/Personal), success SnackBar, form reset | `lib/screens/note_form_screen.dart` |
| 06 | `Note` model with `toJson` / `fromJson` | `lib/models/note.dart` |
| 07 | `LocalStorageService`: `saveNote`, `loadNote`, `deleteNote` (`jsonEncode` into key `saved_note`) | `lib/services/local_storage_service.dart` |
| 08 | Saved data loaded in `initState`, shown in a `NoteCard` with delete, and "No saved data" empty state | `lib/screens/saved_notes_screen.dart`, `lib/widgets/note_card.dart` |
| 09 | `Post` model + `ApiService.fetchPosts()` (`http.get`, status check, `jsonDecode`, 15 s timeout, injectable client for tests) | `lib/models/post.dart`, `lib/services/api_service.dart` |
| 10 | Four states via `FutureBuilder`: spinner / `ErrorView` with **Retry** / `EmptyView` / `ListView` | `lib/screens/api_data_screen.dart`, `lib/widgets/state_views.dart` |
| 11 | Device feature: open a web page with `url_launcher` (`launchUrl` in try/catch with a SnackBar on failure). Android `INTERNET` permission + `<queries>`; iOS `LSApplicationQueriesSchemes` | `lib/screens/device_feature_screen.dart`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist` |
| 12 | State-management discussion | [answer below](#task-12-basic-state-management-discussion) |
| 13 | Testing checklist, automated where possible | `test/widget_test.dart`, `test/models_test.dart` |
| Challenge | Favourite post: star toggle, key `favourite_post_title`, card at top, persists across restart | `lib/screens/api_data_screen.dart`, `lib/services/local_storage_service.dart` |

## How to run

```bash
cd lab10-flutter-ui-data-api/student_notes_manager
flutter pub get
flutter run                     # Android emulator / device
flutter analyze                 # → No issues found!
flutter test                    # → All tests passed! (10 tests)
```

### iPhone simulator (Xcode)

```bash
open -a Simulator                       # boots the default iPhone simulator
flutter devices                         # find the simulator's name, e.g. "iPhone 17"
flutter run -d "iPhone 17"
```

Or open `ios/Runner.xcworkspace` in Xcode, pick an iPhone simulator, and press ▶. Run `flutter pub get` first so the generated iOS files exist.

**Verified:** `flutter build ios --simulator --debug` was run, and the app was installed and launched on an iPhone 17 simulator (iOS 26.5). All five screens, the live API call, the Safari hand-off and the favourite surviving a cold restart were exercised there.

## Written answers

### Task 12: Basic state management discussion

- **Why state management is required:** a Flutter UI is a function of state. Form input, loaded notes, API results and the favourite all change at runtime. The app needs one clear place to hold that data and a way to tell Flutter to rebuild the affected widgets when it changes.
- **When `setState()` is suitable:** for state local to one `StatefulWidget` that no other screen needs. Examples here are the loading flag and loaded note on the Saved Notes screen, and the current favourite on the API screen. It is simple, built in and needs no packages.
- **Limitations in large apps:**
  - State cannot easily be shared between distant widgets, so you pass callbacks or data up and down the tree ("prop drilling").
  - Business logic gets mixed into UI code, which is harder to test.
  - Rebuilds cover the whole widget's subtree.
  - Keeping several screens in sync (e.g. a favourite shown on two screens) becomes error-prone.
- **Other approaches:**
  - **Provider:** the officially recommended simple way to share state down the tree.
  - **Riverpod:** a compile-safe, testable successor to Provider, with no `BuildContext` needed.
  - **Bloc/Cubit:** event → state streams. Strict separation and predictable flows suit large teams and complex business rules.
  - **GetX:** minimal boilerplate, with state, routing and DI in one package; quick for small apps but less structured.

  Move to one of these once state must be shared across screens or the logic needs unit tests.

### Quick Practical Challenge: how the favourite is saved and restored

The `ApiDataScreen` holds `String? _favouriteTitle` in its state.

- **Load:** in `initState` it calls `LocalStorageService.loadFavouriteTitle()`, which reads the `favourite_post_title` key from `shared_preferences`, and `setState`s the result.
- **Toggle:** tapping a row's star calls `_toggleFavourite(post)`. That stores `post.title` with `saveFavouriteTitle`, or removes the key with `saveFavouriteTitle(null)` if the post was already the favourite, then calls `setState` again. The star icon switches between `Icons.star` and `Icons.star_border`, and a **Favourite post** card at the top shows the title.
- **Persistence:** `shared_preferences` writes to the platform's key-value store (`NSUserDefaults` on iOS, `SharedPreferences` on Android), so the value is read back after a cold restart.

Key code:

```dart
Future<void> _toggleFavourite(Post post) async {
  final String? newValue = _favouriteTitle == post.title ? null : post.title;
  await _storage.saveFavouriteTitle(newValue);
  if (!mounted) return;
  setState(() => _favouriteTitle = newValue);
}
```

### Task 13: Testing checklist

| Checklist item | How it was verified | Result |
|---|---|---|
| Navigation works between all screens | widget test (all 4 routes and back) + simulator | ✅ |
| Back button returns to the previous screen | widget test (`pageBack`) + simulator | ✅ |
| Required fields cannot be empty | widget test (empty submit shows errors) | ✅ |
| Invalid input shows validation messages | widget test (too-short title/description) + simulator screenshot | ✅ |
| Valid data can be saved | widget test + simulator SnackBar screenshot | ✅ |
| Saved data can be loaded and displayed | widget test + simulator screenshot | ✅ |
| Saved data remains after restarting | iOS simulator cold restart (`simctl terminate` + `launch`) for the favourite; note uses the same `shared_preferences` store | ✅ |
| Saved data can be removed | widget test (delete shows the empty state) | ✅ |
| API data loads successfully | widget test with `MockClient` + live call on the simulator | ✅ |
| Loading indicator during the API call | widget test + simulator screenshot | ✅ |
| API errors handled, with retry | widget test (500 error → Retry → success) | ✅ (offline case on a real device: TODO (student)) |
| Device feature works | simulator: flutter.dev opened in Safari | ✅ |
| No interface overflow | widget test at 360×740 | ✅ |
| No major console errors | `flutter analyze` (0 issues), tests pass, clean simulator run | ✅ |

### Quick Test

1. **b**: `Navigator.push()`
2. **c**: the request succeeded
3. **b**: `shared_preferences`
4. **a**: `FutureBuilder`
5. **d**: Dart maps/objects and JSON strings
6. The `GlobalKey<FormState>` gives access to the `Form`'s state. `_formKey.currentState!.validate()` runs every field's `validator`, shows each returned error message under its field, and returns `true` only if all validators returned `null`. Only then is the data saved.
7. It marks the title field as required. If the value is `null`, or only whitespace after `trim()`, it returns the error text `'Please enter a title'`, which is shown under the field and blocks submission. Otherwise it returns `null`, meaning valid.
8. The **error state**: a clear message such as "Unable to load data" with a **Retry** button, never a blank screen or an endless spinner. The `http` call throws (e.g. a `SocketException`, or the service's own `Exception` on a timeout or non-200 response), so the `Future` completes with an error. `FutureBuilder` then exposes it as `snapshot.hasError` / `snapshot.error`, and the builder renders the error view. Retry assigns a new `Future` in `setState`.

## Screenshots / evidence checklist (for `IT24101574_Lab10.docx`)

These were taken on the iPhone 17 simulator and are included in `Lab10_Report.pdf`.

- [x] 1. Home screen
- [x] 2. A form validation error
- [x] 3. A successfully submitted form (SnackBar)
- [x] 4. Saved local data
- [x] 5. API loading state
- [x] 6. The API data list
- [x] 7. The device-feature output (flutter.dev opened in Safari)
- [x] 8. The final app running on a simulator
- [x] Quick challenge: favourite post, and the favourite still shown after a cold restart
- [ ] TODO (student): API error state with no internet on your own emulator/device (the automated test covers the error + Retry path)
- [ ] TODO (student): paste the key code snippets into the Word document
