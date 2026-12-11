# Lab 09: Building a Simple Cross-Platform Mobile Application using Flutter

Labsheet: [`../labsheets/Lab09.pdf`](../labsheets/Lab09.pdf)

## Overview

**Student Task Manager**: a single-screen Flutter (Dart) app. The user types a task name and taps **Add Task**, sees each task as a card with an icon, removes tasks with a delete button, and sees **"No tasks available"** when the list is empty. State is a `List<String>` held in a `StatefulWidget` and updated with `setState()`, exactly as the sheet teaches. A SnackBar confirms each add, and a live **"Total Tasks: N"** counter is the Quick Practical Challenge.

Created with `flutter create --org com.campuseats --platforms=android,ios,web student_task_manager` (Flutter 3.47.2, Dart 3.13.2).

## What was built (task → file map)

All paths are relative to `student_task_manager/`.

| Task | What | File |
|---|---|---|
| 01–03 | Environment check, project created, structure explored | [answers below](#task-03--project-structure-table) |
| 04 | App root: `main()`, `runApp`, `MaterialApp` (title, no debug banner) | `lib/main.dart` |
| 05 | `TaskHomePage` `StatefulWidget` + `Scaffold`/`AppBar` | `lib/screens/task_home_page.dart` |
| 06 | `TextEditingController`, `TextField` (`OutlineInputBorder`), Add button in a `Row` with `Expanded` | `lib/screens/task_home_page.dart` |
| 07 | `_tasks` list + `_addTask()` with `trim()`/`isEmpty` validation, `setState`, clear field | `lib/screens/task_home_page.dart` |
| 08 | Empty state or `ListView.builder` of `Card`/`ListTile` with `Icons.task_alt` | `lib/screens/task_home_page.dart`, `lib/widgets/task_item.dart` |
| 09 | `_removeTask(index)` + trailing delete `IconButton` | same |
| 10 | SnackBar "Task added successfully" (floating), plus "Task removed" as the sheet suggests | `lib/screens/task_home_page.dart` |
| 11 | Improvements (≥3): **welcome heading**, **input area in a `Card`**, **task numbering** ("Task #n"), **theme via `ThemeData`** (Material 3, indigo seed, light + dark), **reusable `TaskItem` widget**, `FilledButton`, large faded empty-state icon | `lib/main.dart`, `lib/screens/…`, `lib/widgets/task_item.dart` |
| 12 | Automated widget tests mirroring the testing checklist | `test/widget_test.dart` |
| Challenge | Live **"Total Tasks: N"** counter (`Chip`) | `lib/screens/task_home_page.dart` |

The multi-file layout (`screens/`, `widgets/`) is the optional structure the sheet allows in "Expected Final Project Structure".

## How to run

```bash
flutter --version && flutter doctor && flutter devices   # Task 01
cd lab09-flutter-mobile-app/student_task_manager
flutter pub get
flutter run                 # on your Android emulator / device (or: flutter run -d chrome)
flutter analyze             # → No issues found!
flutter test                # → All tests passed! (3 widget tests)
```

### iPhone simulator (Xcode)

```bash
open -a Simulator                       # boots the default iPhone simulator
flutter devices                         # find the simulator's name, e.g. "iPhone 17"
flutter run -d "iPhone 17"
```

Or open `ios/Runner.xcworkspace` in Xcode (after `flutter pub get`), choose an iPhone simulator and press ▶.
Verified: built with `flutter build ios --simulator --debug`, installed and launched on an iPhone 17 simulator (iOS 26.5).

## Written answers

### Flutter & cross-platform (brief explanation)

Flutter is Google's open-source UI toolkit for building Android, iOS, web and desktop apps from **one Dart codebase**. Instead of wrapping native controls, it draws every pixel with its own rendering engine, so the UI looks the same on every platform. In Flutter **everything is a widget**, and the UI is a tree of small widgets composed together. Cross-platform development means one team writes and tests one codebase, giving lower cost and faster delivery than separate Kotlin and Swift apps.

### Task 03: Project-structure table

| File or folder | Purpose (your words) |
|---|---|
| `lib/main.dart` | The app's **entry point**: `main()` calls `runApp()` with the root widget. |
| `pubspec.yaml` | **Project configuration**: name, SDK version, **dependencies** (packages), assets and fonts. |
| `android/` | **Platform-specific** Android project (Gradle, `AndroidManifest.xml`, launcher icons), used to build the APK. `ios/` and `web/` are the equivalents for iOS and web. |
| `test/` | **Automated tests** (unit/widget tests) run with `flutter test`. |

- **Entry point:** `lib/main.dart` (`main()`)
- **Dependency configuration file:** `pubspec.yaml`
- **Platform-specific folders:** `android/`, `ios/`, `web/`
- **Where app code goes:** `lib/` (here `lib/main.dart`, `lib/screens/`, `lib/widgets/`)

### StatelessWidget, StatefulWidget and setState()

- **StatelessWidget:** an immutable widget whose output depends only on its constructor arguments; it never changes after it is built. Here: `TaskManagerApp` (the app root) and `TaskItem` (one row).
- **StatefulWidget:** a widget paired with a `State` object that holds mutable data across rebuilds. Here: `TaskHomePage`, because its task list changes when tasks are added or removed.
- **`setState()`:** tells Flutter that the State's data changed. Flutter marks the widget dirty and calls `build()` again, so the UI shows the new data. Changing `_tasks` *without* `setState` would not update the screen.

### Quick Practical Challenge: live task counter

```dart
Chip(
  avatar: Icon(Icons.checklist, color: colors.primary),
  label: Text('Total Tasks: ${_tasks.length}'),
),
```

**How state updates the counter:** the count is not stored separately. It is read from `_tasks.length` every time `build()` runs. Because `_addTask()` and `_removeTask()` change `_tasks` inside `setState()`, Flutter rebuilds the screen and the label shows the new count automatically.

### Task 12: Testing checklist

| Check | Result |
|---|---|
| App launches successfully | ✅ widget test pumps `TaskManagerApp` · TODO (student): confirm on emulator |
| Title displayed in the app bar | ✅ test finds "Student Task Manager" |
| Task input accepts text | ✅ `enterText` in test |
| Empty tasks are not added | ✅ test: `'   '` → no `ListTile` |
| Valid tasks are added | ✅ test adds 3 tasks |
| Multiple tasks display correctly | ✅ all 3 found |
| Tasks can be removed | ✅ delete icon → task gone, counter 2 |
| "No tasks available" when empty | ✅ test on launch |
| No overflow stripes | TODO (student): check on the emulator (the layout uses `Expanded` + scrolling `ListView`) |
| No major errors in debug console | TODO (student): check on the emulator (`flutter analyze`: no issues) |

### Quick Test

| Q | Answer |
|---|---|
| Q1 | **(c)** Dart |
| Q2 | **(b)** StatefulWidget |
| Q3 | **(c)** `setState()` |
| Q4 | **(b)** `pubspec.yaml` |
| Q7 | **(c)** Scaffold |
| Q8 | **(b)** `ListView.builder` |

**Q5.** A **StatelessWidget** cannot change after it is built; it just renders its inputs. Example: a `Text` label, or `TaskManagerApp`. A **StatefulWidget** keeps mutable state in a separate `State` object and can rebuild when that state changes via `setState()`. Example: `TaskHomePage`, whose task list grows and shrinks (or a `Checkbox` that toggles).

**Q6.** It adds the string `'Study Flutter'` to the `_tasks` list **inside `setState()`**, which tells Flutter the state changed and triggers a rebuild. The user sees a new card titled **"Study Flutter"** appear in the task list, and the empty-state message disappears if the list was empty (the counter also goes up by one).

## Screenshots / evidence checklist (for `IT24101574_Lab09.docx`)

- [x] Name and IT number: Dhanapala N.N, IT24101574, "Lab 09", **Flutter version** (`flutter --version`), **emulator/device name** (`flutter devices`)
- [ ] TODO (student): `flutter doctor` output (Task 01)
- [x] Default counter app running on the iPhone 17 simulator (Task 02, `Lab09_Report.pdf`)
- [ ] Project-structure table (Task 03)
- [x] Screenshot 1: initial empty state ("No tasks available") (`Lab09_Report.pdf`)
- [x] Screenshot 2: three tasks + "Total Tasks: 3" + SnackBar (also the challenge screenshot)
- [x] Screenshot 3: a task removed / updated list
- [x] Screenshot 4: the app running on the iPhone simulator
- [ ] Code snippets: `main.dart`, `_addTask`, `_removeTask`, the `ListView.builder`, `TaskItem`, the counter
- [ ] Explanations: Flutter/cross-platform, StatelessWidget, StatefulWidget, `setState()`, challenge sentence
- [ ] Testing-checklist results + Quick Test
- [ ] TODO (student): `IT24101574_Lab09_Project.zip` (delete `build/` and `.dart_tool/` first)
