# My list

A to-do list app for Android, built with Flutter. It is a practice project: the goal is to learn how a real Flutter app is organised (feature-first layers, Riverpod, go_router, tests) while building something small but complete.

<p align="center">
  <img src="docs/images/tasks.png" width="240" alt="The task list in light mode">
  <img src="docs/images/calendar-day.png" width="240" alt="The calendar with the tasks due on 25 December">
  <img src="docs/images/tasks-dark.png" width="240" alt="The task list in dark mode">
</p>

> **Status:** every planned feature is done, and your tasks and the Light or Dark choice are **saved on the device** (SQLite, through Drift). The app starts empty the first time: tap **+** to add your first task.

## Contents

1. [Features](#features)
2. [Run it](#run-it)
3. [How the code is organised](#how-the-code-is-organised)
4. [Packages used](#packages-used)
5. [Design and accessibility](#design-and-accessibility)
6. [Tests](#tests)
7. [Documentation and references used](#documentation-and-references-used)
8. [Licences](#licences)
9. [Roadmap](#roadmap)

## Features

### Tasks

Add, edit, tick, star and delete tasks. Each task is a rounded box with a checkbox, a title, an optional note, an optional due date and a small "Last edit" line. A coloured bar on the left edge hints at the state: red for overdue, a cooler colour for due today, amber for starred, grey for done, teal otherwise. The bar only decorates; every state is also written or drawn on the row.

| Add a task | Edit a task | Discard changes? | Are you sure? |
| :---: | :---: | :---: | :---: |
| <img src="docs/images/editor.png" width="170" alt="The New task page: a title, a long note that fills the screen, and the star, due date and repeat controls above the keyboard"> | <img src="docs/images/editor-edit.png" width="170" alt="The Edit task page with Undo, a red bin and Save in the top bar, and the due date, repeat, reminder and star chips at the bottom"> | <img src="docs/images/editor-discard.png" width="170" alt="Discard changes? with Keep editing and Discard"> | <img src="docs/images/confirm-delete.png" width="170" alt="Delete this task? confirmation"> |
| The **+** button opens a full-screen page like a notepad: a title, then a note that fills the rest of the screen (it scrolls when it is long, even with the keyboard open). The star, due date, repeat and reminder controls stay in two small rows of chips above the keyboard (they scroll sideways on a narrow screen). | Tap a task to edit it on the same page. **Undo** takes back typing, **Save** saves (and moves the task to the top), the bin deletes it. | Back with unsaved changes asks first. Nothing is asked when nothing changed. | The bin asks "Are you sure?". Cancel keeps the task. Delete removes it, and the **Undo** snackbar still appears. |

**Saving rules.** A title left empty is saved as **Untitled** (it is a normal task: searchable, and sorted as the word "Untitled"). If a *new* task has no title and no note, nothing is saved and the page just closes, so a slip of the **+** button never leaves an empty task behind. If saving fails, the page stays open with your text and a message, so nothing you typed is lost. The page has its own address (`/task/new` and `/task/<id>`), which is what will let a notification open a task later.

| Tick and star | Drag to reorder | Swipe to delete |
| :---: | :---: | :---: |
| <img src="docs/images/tick-star.png" width="220" alt="A ticked task with a strikethrough and a starred task"> | <img src="docs/images/reordered.png" width="220" alt="The list after dragging a task down"> | <img src="docs/images/swipe-undo.png" width="220" alt="Task deleted snackbar with an Undo button"> |
| A done task is muted **and** struck through. A starred task has a filled yellow star; an unstarred one has an outline. | Drag the handle on the right. Only works on the full list in manual order. | Swipe a task left to delete it. Undo brings it back where it was. (The task is hidden, not erased: see "Getting ready for sync".) |

- **A new task, and a task you save from the editor, jump to the top** of the list. Ticking, starring and dragging do not move a task, and an edit that changes nothing does not either.
- **Due date** sorts the earliest first, so overdue tasks lead, and tasks with no date go last.
- After you add a task, the list **scrolls to the top** so the new task is in view.
- "Last edit" changes when you edit, tick or star a task, but **not** when you only reorder. It reads `Today, 10:51 am`, `Yesterday, 4:04 pm`, or `19 Dec, 9:30 am` for older edits.
- A task that is overdue says so in words and with a warning icon (never colour alone): `Overdue: 19 Dec`.

### Reminder time

A task can have an optional **reminder time**. In the editor, the **Add reminder** chip opens a date picker ("Remind me on") and then a time picker ("Remind me at", 9:00 by default). A time in the past is refused with a message. The task row shows `Remind 28 Dec, 9:00 am` with an alarm icon (until the task is done), and the x on the chip removes it.

- A **repeating** task moves its reminder together with its due date, keeping the time of day (a 9:00 reminder stays at 9:00 on the new day).
- The reminder is saved on the phone and travels through sync as `remind_at` in UTC, like the other fields.
- **Not done yet:** nothing is delivered. The phone only stores the time. Real notifications need the push-notification step (Firebase), which comes next.

### Subtasks

A task can hold a checklist. In the editor, **Add subtask** (below the note) adds a row; press **Enter** on the keyboard to start the next row. Each row has a checkbox, a text field and an x to remove it. A ticked subtask is muted *and* struck through.

- At most **50 subtasks**, **200 characters** each. Empty rows are dropped when you save, and a task with only subtasks is saved as "Untitled".
- The Tasks row, the Home card and the Calendar list show the progress in words: `1 of 2 subtasks`.
- Search also finds text inside subtasks.
- Ticking every subtask does **not** tick the task (still an open question for the next review).
- When a repeating task moves to its next date, its subtasks go back to unticked.
- The Undo button in the editor only covers typing in the title and note, not subtasks.
- If the subtask list is long, it scrolls inside its own box (at most 40% of the page) so the note and the options stay in view.

**How they are stored:** the whole list is **one JSON text column** on the task (`[{"id": ..., "title": ..., "is_done": ...}]`), turned into `Subtask` objects by a Drift type converter. One task stays one row, which will keep sync simple. The trade-off: if two devices edit *different* subtasks of the *same* task, the last save wins for the whole task. Each subtask gets a random UUID from `lib/core/ids.dart` (written by hand, so there is no new package; tasks use the same generator, see below).

### Getting ready for sync

Sync itself comes later (accounts, then the sync engine). This stage only prepared the database, so the later stages do not need another risky change:

- **Task ids are UUIDs** (random text such as `3f2b8c1e-…`, made on the phone by `newId()`), not counting numbers. Two phones can create tasks without ever choosing the same id. The migration rebuilt the `todos` table (SQLite cannot change a column type in place) and gave every existing task a fresh UUID, keeping order and all fields.
- **Deleting leaves a tombstone.** A deleted task keeps its row with `deleted_at` set and is hidden from every screen. The server will have to be told about the delete, so the row must still exist when sync runs. Undo clears `deleted_at`. Nothing removes old tombstones yet; that comes with sync, once the server has confirmed them.
- **New columns:** `server_updated_at` (the server's time, kept as text so no microsecond is lost) and `remind_at` (the reminder time, see "Reminder time").
- **An outbox table, `pending_changes`** (`change_id`, `task_id`, `op`, `created_at`): the list of changes the server has not confirmed yet. The sync stage (next sections) fills and empties it.
- **A fix:** "today" used to be read once and cached. See the clock note under Architecture.

### Accounts (optional)

The app works fully without an account. In **Settings**, the Account card offers **Log in** and **Create account**; once logged in it shows your name and email and a **Log out** button. Once you are logged in, the tasks are synced (see "Sync" below).

- **Create account:** name (up to 100 characters), email and a password of at least 8 characters. **Log in:** email and password. Both pages have a back arrow, check the fields before asking the server, show the server's own message under the right field (for example a wrong password is a 422 on the email field, as the API contract says), and turn the button into a spinner while waiting so it cannot send twice.
- **The token** is kept with `flutter_secure_storage` (encrypted with a key in the Android Keystore), never in Drift or plain preferences. Android's automatic cloud backup is switched off for the app (`allowBackup="false"`), because the package says a restored backup cannot be decrypted. That also means the task database is not backed up to Google Drive; syncing with the server will cover that later.
- **Every request** goes through one Dio client with an interceptor that adds `Authorization: Bearer <token>`.
- **A 401** on a request that carried a token means the token is wrong or revoked: the app forgets the login and opens the login page with the note "Your session ended. Please log in again." A wrong password is not a 401 (the API sends 422), so it never causes this.
- **At start** the saved login is shown at once, with no waiting for the network, and the app asks `GET /me` in the background (a 401 there logs out; being offline changes nothing).
- **Log out** forgets the login on the phone straight away and then asks the server to revoke that token. If the phone is offline the token stays valid on the server but is gone from the phone.
- **Errors** are read by `code`, never by the message text: no connection, too many tries (it says how many seconds to wait, from `Retry-After`), and server errors each have a friendly sentence.

### Sync (when you are logged in)

Without an account nothing changes: tasks stay on the phone. With an account, the phone and the server keep each other up to date, and the screen **never waits for the network**.

- **The outbox.** Every change (add, edit, tick, star, reorder, delete, Undo) is saved to the task table **and** noted in `pending_changes` in **one database transaction**, so a task is never changed without the server being told, and never told about a change that was not saved. An entry only says *which task and what kind of change*; the data to send is read from the task at the moment of sending, so it is always the latest.
- **What is sent.** Before each push the outbox is tidied: of several changes to one task only the last is kept (each upsert carries the whole task). A **delete waits about 6 seconds**, so tapping Undo on the snackbar cancels it before the server ever hears of it. Changes go in batches of up to 100; if the server answers 413 (too big) the batch is cut in half.
- **What comes back.** `applied`, `duplicate` and `rejected` are all final, so the entry leaves the outbox (and only then). After a push, the server's version of the task replaces the local one, except that the task keeps the "last edited" time you saw. A retry after a lost answer sends the same `change_id`, so the server says `duplicate` and changes nothing.
- **Pull.** The phone asks for tasks changed since a **cursor** (the server's last `updated_at` it has seen, kept as the exact text received). The first request of each pull goes back 5 seconds (in case two requests committed out of order); next pages follow `next_cursor` unchanged while `has_more` is true. Applying the same task twice is harmless: a task is skipped if the phone already has that server time, or if it has a change waiting to be sent.
- **Conflicts.** Last write wins, by the **server's** clock, never the phone's. A delete always wins: if the server says a task is deleted, the phone removes it, together with any edit still waiting. A task you delete is kept as a hidden tombstone until the server confirms, then removed.
- **When it runs.** At start, when the app comes back to the screen, when a network appears, about 5 seconds after a change, and from **Sync now** in Settings (or the cloud icon on the Tasks page). One sync runs at a time. After a failure it retries after 2 s, 4 s, 8 s ... up to 5 minutes (or the `Retry-After` the server gave). A 401, 413 or 422 is not retried by itself, because the same request would fail again; a 401 logs you out.
- **The status** is shown in words and an icon (never colour alone), in Settings and as a cloud icon on the Tasks page: *Synced*, *Syncing*, *Waiting to sync (2 changes)*, *Waiting for network (3 changes)*, *Sync failed, tap to retry*. The same words are read out by the screen reader.
- **Signing in.** The first time (or when a different account signs in) every task on the phone is queued for upload and the cursor starts again. So tasks made before you had an account are uploaded to whichever account you log in to, and logging in to a second account uploads them there too.

Things to know:

- **Adding a task re-sends every task**, because the new one goes to the top and every other position shifts by one (the server stores `position`). The tidy-up keeps it to one change per task, but it is not cheap with thousands of tasks.
- **`completed_at` stays on the phone.** The server's contract has no such field, so "done today" is rebuilt from `is_done` and the server's time when a task arrives from another device.
- **A rejected change is dropped** (for example a note over 10 000 characters is cut before sending, so this should not happen). It is not retried.
- **A network is not the internet.** `connectivity_plus` only tells when a connection appears; the real answer is whether the request works. Android does not tell a sleeping app about network changes, so the app also syncs when it comes back to the screen.

### Repeating tasks

On the editor page, once a task has a due date, a **Repeat** menu offers Never, Every day, Every week, Every month and Every year. The row says so in words: `Due 22 Dec · Every day`.

Ticking a repeating task does not finish it. It stays open and its due date moves to the next day after today, and a snackbar says `Done. Next due 22 Dec`. A month step stops at the last day of a shorter month (31 Jan becomes 28 Feb). Removing the due date turns the repeat off.

### Search, filter and sort

| Search | Filter and sort | Filter on | Sort A to Z |
| :---: | :---: | :---: | :---: |
| <img src="docs/images/search.png" width="170" alt="Search for tennis showing one task"> | <img src="docs/images/filter-sheet.png" width="170" alt="The filter and sort bottom sheet"> | <img src="docs/images/filter-starred.png" width="170" alt="Showing: Starred chip above the list"> | <img src="docs/images/sort-az.png" width="170" alt="Tasks sorted alphabetically"> |

- **Search** (magnifier icon) filters by title and note as you type. If nothing matches you see "No tasks found".
- **Filter and sort** (sliders icon) opens a bottom sheet. *Show*: All, Active, Done, Starred, each with its count. *Sort by*: Manual, Due date, Last edited, A to Z, Starred first. The current choice has a check mark and a bold label.
- When a filter is on, a chip says why some tasks are hidden (`Showing: Starred (4)`), with an x to clear it, and the sliders icon gets a dot.
- Drag handles hide while you search, filter, or use any sort except Manual, because reordering only makes sense on the full list.

### Urgent tasks (the bell)

<img src="docs/images/urgent.png" width="220" align="right" alt="The Urgent tasks page, overdue first">

The bell in the app bar shows how many tasks are **urgent**: not done, and due today or overdue. A star alone does not make a task urgent. The badge disappears at zero, and a screen reader hears "3 urgent tasks" instead of just "3".

Tap the bell to open the list, overdue first. You can tick, star, edit or delete tasks right there. It is an in-app bell only: there are no system or push notifications.

<br clear="right">

### Calendar

<img src="docs/images/calendar.png" width="220" align="right" alt="The calendar month view with dots under days that have tasks">

A month view (with the `table_calendar` package). A dot marks every day that has tasks, today has an outline, and the picked day is a filled circle. Tap a day to list the tasks due that day. **Add task** opens the editor with the picked day as the due date. Swipe sideways to change month; the whole page scrolls up and down.

<br clear="right">

### Home

<img src="docs/images/home.png" width="220" align="right" alt="The Home tab: a greeting, a dark teal progress card with a ring, a quiet week strip and today's schedule in one soft card">
<img src="docs/images/home-dark.png" width="220" align="right" alt="The Home tab in dark mode">

The first screen when the app opens. It is a dashboard built from the tasks you already have:

- **Header:** the app mark, "My list", a greeting that follows the time of day (morning, afternoon, evening) and the urgent bell.
- **Progress card:** a ring (cream on the teal card) that fills as today's tasks are done, with a short message that changes with the percentage ("Great, today's plan is almost done" from 80%). The cream **View tasks** button opens the Tasks tab. With nothing planned it says "Nothing planned today" and offers **Add task**, which opens the editor with today as the due date.
- **This week:** today and the next six days, with no boxes: today's number sits in a filled teal circle, and a dot marks days that have tasks. Tap a day and the Calendar opens on it.
- **Today's schedule:** up to four rows in one soft card with thin lines between them (overdue first, then still to do, then done), then a last row **View more (+5 tasks)** if there are more. Overdue rows say "Overdue" and have a warning icon, so colour is not the only clue.

The whole page stays in one teal family on a cream screen. There is no amber on it: the only yellow in the app is on starred tasks.

What counts as "today's plan": tasks due today, tasks you completed today, **and open overdue tasks** (my choice, so that an overdue task does not disappear from the dashboard; it is one condition to change). A repeating task moves to its next date when you tick it, so the app now remembers **when** a task was completed (`completedAt`). That is what keeps a ticked repeating task counted as done today.

The ring fills with a short animation, and not at all when the phone has "remove animations" on. The page scrolls, keeps working with very large text (the week strip scrolls sideways and the day names never wrap), and every card and row has a spoken label.

<br clear="right">

### Footer bar, Settings and theme

<img src="docs/images/settings.png" width="220" align="right" alt="The Settings tab: mist cards with the account, the task progress and the Dark mode switch, above the footer bar">

A bottom bar with four tabs: **Home**, **Tasks**, **Calendar** and **Settings**. Each tab keeps its own place (the Tasks list stays scrolled where you left it, and a search stays typed), and the bar hides while the keyboard is open. The phone's Back button goes to Home first, then leaves the app. Home is the dashboard described just above. The urgent list opens over the bar, and Back returns to the tab you came from.

**Settings** shows three mist cards, all the same colour: the account (log in, or the sync status when you are logged in), the progress line (`3 of 17 tasks done` with a bar, from all your tasks whatever filter is on) and the **Dark mode** switch. The sun turns into a moon, so the state is not shown by the switch alone. The app starts on Light the first time, and then on whichever you picked last: the choice is saved.

<br clear="right">

### When something cannot be saved

<img src="docs/images/save-error.png" width="220" align="right" alt="A red message at the bottom: Couldn't add the task. Nothing was saved.">

Changes show on screen first and are saved afterwards. If the save fails, the list goes back to what is really saved and a message says what went wrong, for example `Couldn't update the task. It is as it was.` The same happens for add, edit, star, drag, delete and Undo, and for the Light or Dark choice. If the list cannot be loaded at all, the page says so and offers **Try again**. (On the emulator this was tried for real by making the database file read-only.)

<br clear="right">

### Works on small and sideways screens

<img src="docs/images/landscape.png" width="480" alt="The task list in landscape">

Every page scrolls when its content is taller than the screen. The last task is never hidden behind the **+** button or the keyboard, and drag-to-reorder auto-scrolls near the edges of a long list. This is covered by tests with 50+ tasks on upright, sideways, very small and keyboard-open screens.

## Run it

You need Flutter **3.47.1** (Dart 3.13) and the Android SDK, plus an emulator or a phone.

```bash
git clone git@github.com:meronteklehaymanotgebru/todo-list.git
cd todo-list
flutter pub get
flutter run            # pick your emulator or phone when asked
```

That runs the app with **no accounts** (tasks only on the phone). To try accounts you also need the API (the separate `my-list-api` project) and its address:

```bash
# in my-list-api:  php artisan serve --host=127.0.0.1 --port=8000
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

`10.0.2.2` is how the Android emulator reaches the computer it runs on. The address is never written in the code. A build without `API_BASE_URL` shows "Accounts are off in this build" in Settings. Plain `http://` works in **debug** builds only (a network security config that lives in `android/app/src/debug/`); a release build accepts HTTPS only.

The database has a version number (`schemaVersion`, now **4**). When a phone has an older file, Drift runs a migration in `app_database.dart` that keeps the tasks (version 2 adds `completed_at`, and gives tasks that are already done the time of their last edit; version 3 adds the `subtasks` column, empty for old tasks; version 4 is described below). Migration tests build version 1, 2 and 3 files by hand and check that nothing is lost.

The generated database file `app_database.g.dart` is committed. If you change the tables in `lib/core/database/app_database.dart`, regenerate it with:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Checks:

```bash
flutter analyze        # static analysis, should say "No issues found"
flutter test           # runs all 680 tests
dart format lib test   # formatting
```

Only the Android project exists in this repository.

## How the code is organised

The code is **feature-first**, and inside each feature it is split into layers.

```
lib/
  main.dart                  # starts the app; the one place that picks the storage
  app/                       # app widget, router (go_router), theme
  core/                      # small shared helpers (spacing, corners, motion, clock, dates, routes, ids, save errors), the database and network/ (the Dio client, API errors)
  features/
    todos/
      domain/                # pure Dart: Todo, TodoRepository (interface)
      data/                  # DriftTodoRepository (saves tasks in the database)
      presentation/          # Riverpod providers, the Tasks page, widgets, sheets
    calendar/                # month view, built on the todos data
    notifications/           # the urgent bell and the Urgent tasks page
    home/                    # the Home tab: progress card, week strip, today's schedule
    task_editor/             # the full-screen add and edit page, with the subtasks section
    auth/                    # accounts: login and register pages, the token store, the Account card
    sync/                    # the outbox store, SyncService (push, then pull), the sync controller, the status icon and tile
    settings/                # the Settings tab (a page that the router fills)
    theme/                   # the Light/Dark choice (saved) and the Dark mode switch
  shared/widgets/            # widgets used by several features (footer bar, app mark, empty message, save-error messages, the clock ticker)
test/                        # mirrors lib/
```

The rules that keep it tidy:

- **Presentation only knows the `TodoRepository` interface**, never the concrete class. `main.dart` is the only file that creates `DriftTodoRepository`, which is how the in-memory version was swapped for the database without touching a screen.
- **State lives in Riverpod providers**, not inside `build()`. `TodosNotifier` holds the full task list and every change; other providers derive from it (filtered list, counts, urgent tasks, calendar days).
- **Updates are optimistic:** the list on screen changes first, then the change is saved. If saving fails, the list goes back to what is saved and a `SaveError` is reported; one `SaveErrorListener` around the app shows it as a snackbar on any page.
- **One-way dependencies:** `calendar` and `notifications` use `todos`, never the other way round. The router hands the bell to the Tasks page (`TodosPage(extraActions: [UrgentBell()])`) and fills the Settings tab (`SettingsPage(sections: [TaskProgress(), DarkModeSwitch()])`), so `todos` does not import `notifications` or `theme`, and `shared` imports no feature.
- **Time is injected.** A `clockProvider` gives "now", so tests can freeze the date (overdue, urgent and calendar logic are all tested this way). `todayProvider` is worked out again every full hour and when the app comes back to the screen (`ClockTicker`), so an app left open past midnight moves on to the new day by itself, and the Home greeting follows the time of day.
- **Colours are named in one file** (`lib/app/theme.dart`). Widgets read them from the theme.

## Packages used

| Package | Version | Why |
| --- | --- | --- |
| [`flutter_riverpod`](https://pub.dev/packages/flutter_riverpod) | 3.5.0 | State management (providers and notifiers), without code generation |
| [`go_router`](https://pub.dev/packages/go_router) | 18.2.1 | Navigation: the four tabs (each keeps its own state) and the Urgent tasks page |
| [`table_calendar`](https://pub.dev/packages/table_calendar) | 3.3.0 | The month grid on the Calendar page |
| [`drift`](https://pub.dev/packages/drift) | 2.36.0 | The database layer: tables and queries in Dart, on top of SQLite |
| [`path_provider`](https://pub.dev/packages/path_provider) | 2.1.7 | Finds the app's private folder where the database file lives |
| [`drift_dev`](https://pub.dev/packages/drift_dev) and [`build_runner`](https://pub.dev/packages/build_runner) | 2.36.0 and 2.17.2 | Generate the database code (dev only) |
| [`flutter_lints`](https://pub.dev/packages/flutter_lints) | 6.0.0 | Recommended lint rules (dev only) |
| [`dio`](https://pub.dev/packages/dio) | 5.11.1 | The HTTP client for the API, with an interceptor that adds the login token and notices a 401 |
| [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage) | 11.2.0 | Keeps the login token encrypted (Android Keystore). Needs Android 6.0 or newer |
| [`connectivity_plus`](https://pub.dev/packages/connectivity_plus) | 7.3.2 | Tells the sync when a network appears (it needs Android Gradle Plugin 8.12.1 or newer, which this project has) |
| [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) | 0.14.4 | Makes the Android app icon (adaptive and themed) from the pictures in `assets/icon/` (dev only) |

The two fonts (Patrick Hand and Nunito) are bundled assets, not packages. Date formatting is written by hand, so `intl` is not a direct dependency. `drift` brings the `sqlite3` package with it, so SQLite itself needs no extra package. Code generation is used for the database only: `riverpod_generator` and `freezed` are deliberately not used.

## Design and accessibility

- **Material 3** with two hand-written colour schemes (`lib/app/theme.dart`): deep teal `#1D4E5F` for actions, a warm cream screen and soft mist cards. There is no amber on buttons or rings; only starred tasks are yellow, so the app stays in one teal family. (The scheme still defines a peach container, but no screen uses it now.) The dark scheme keeps the same mood. They are written out by hex value, not generated from a seed, so the contrast numbers in the tests are exactly what you see.
- **Shapes and motion:** 16dp corners on cards and fields, 24dp on dialogs and sheets, soft cards with no shadow. Ticking a task fades its colours in 200 ms, and every animation goes through one helper that turns it off when the phone's "remove animations" setting is on.
- **Headings use Nunito**, task text and notes use Patrick Hand, and everything else uses the default font.
- **Handwriting text** (Patrick Hand) with a fixed line height that scales with the system font size, so a row's text lines up with its 48dp controls (covered by a unit test; not tried on a real device).
- **Starred tasks use a yellow that is defined once in the theme** (a `ThemeExtension`): a deeper amber in light mode (3.1:1 against the screen) and a bright amber in dark mode (10.7:1). Both pass the 3:1 minimum for graphics.
- **Colour is never the only clue:** done tasks are muted *and* struck through, starred tasks are filled *and* outlined when not starred, overdue tasks have words *and* an icon, the chosen filter and sort have a check mark *and* bold text, and the bell's count is spoken.
- **Touch targets** are at least 48dp, and spacing follows an 8dp grid.
- **Contrast is tested** for both themes (4.5:1 for text, 3:1 for icons and graphics).

## Tests

680 tests in `test/`, mirroring `lib/`:

- **Unit tests** for the domain and state logic: the `Todo` rules (overdue, urgent, completed on a day), the notifier (add and edit go to the top, a new task and a saved edit are each saved in one step, reorder, undo, "last edited" times, rolling back when a save fails), filters, search, sort, calendar grouping, date formatting.
- **Widget tests** for the main behaviour of each screen: adding, editing and deleting with Undo, the editor page (Untitled, nothing-to-save, the discard prompt, Undo, a long note with the keyboard open, subtasks: Enter, tick, remove, limits, small screen and large text), filters and sort, the urgent bell, the calendar, the Dark mode switch, the footer bar and its tabs, and the error messages (with a storage that is told to fail).
- **Sync tests:** a fake server that follows the contract (change ids, the server's clock, deletes win, paging) with a real in-memory database, covering offline edits then reconnect, a retry after a failure, a replayed duplicate, an edit against a delete, two phones, the 5-second look-back, paging, 413, and the Undo wait; plus the HTTP calls through a fake network, the controller (status, backoff) and the status widgets.
- **Layout and accessibility tests:** touch-target sizes, aligned controls, contrast ratios in both themes, spoken labels, and scrolling with 50+ tasks on small and sideways screens.

The repository tests are written once and run against both the in-memory fake and the Drift version, and a few more tests close and reopen a real database file to prove the data is still there. A migration test starts from hand-written version 1 and version 2 databases and checks that tasks and settings survive the upgrade.

Test data uses everyday tasks such as "Play tennis", "Call Rigbe" and "Buy milk". No real personal data.

## Documentation and references used

These are the official docs and standards behind each part of the app. Start here if you want to read more.

**Flutter and Dart**

- [Flutter documentation](https://docs.flutter.dev) and the [Dart language guide](https://dart.dev/language)
- [Theming a Flutter app](https://docs.flutter.dev/cookbook/design/themes) and [`ColorScheme.fromSeed`](https://api.flutter.dev/flutter/material/ColorScheme/ColorScheme.fromSeed.html)
- [`ThemeExtension`](https://api.flutter.dev/flutter/material/ThemeExtension-class.html) (the star colour)
- [Navigation in Flutter](https://docs.flutter.dev/ui/navigation) and [`NavigationBar`](https://api.flutter.dev/flutter/material/NavigationBar-class.html), and go_router's [`StatefulShellRoute`](https://pub.dev/documentation/go_router/latest/go_router/StatefulShellRoute-class.html)
- [`ReorderableListView`](https://api.flutter.dev/flutter/material/ReorderableListView-class.html) (drag to reorder), [`Dismissible`](https://api.flutter.dev/flutter/widgets/Dismissible-class.html) (swipe to delete), [`FloatingActionButton`](https://api.flutter.dev/flutter/material/FloatingActionButton-class.html), [`Badge`](https://api.flutter.dev/flutter/material/Badge-class.html)
- The editor page: [`PopScope`](https://api.flutter.dev/flutter/widgets/PopScope-class.html) (the discard prompt), [`UndoHistoryController`](https://api.flutter.dev/flutter/widgets/UndoHistoryController-class.html) (Undo; I read its source in the Flutter SDK) and [`TextField.expands`](https://api.flutter.dev/flutter/material/TextField/expands.html) (the note that fills the screen)
- [Slivers and `CustomScrollView`](https://docs.flutter.dev/ui/layout/scrolling/slivers) (the scrolling Calendar page)
- [Adaptive and responsive design](https://docs.flutter.dev/ui/layout/adaptive-responsive)
- [Accessibility in Flutter](https://docs.flutter.dev/ui/accessibility) and [`Semantics`](https://api.flutter.dev/flutter/widgets/Semantics-class.html)
- [Testing Flutter apps](https://docs.flutter.dev/testing/overview) and [Widget test introduction](https://docs.flutter.dev/cookbook/testing/widget/introduction)

**Packages**

- [Riverpod](https://riverpod.dev) ([getting started](https://riverpod.dev/docs/introduction/getting_started))
- [go_router](https://pub.dev/documentation/go_router/latest/)
- [table_calendar](https://pub.dev/packages/table_calendar) ([example](https://pub.dev/packages/table_calendar/example))

**Design and accessibility standards**

- [Material Design 3](https://m3.material.io)
- [WCAG 2.2: Contrast (Minimum)](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html), 4.5:1 for text
- [WCAG 2.2: Non-text Contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html), 3:1 for icons and graphics

**Fonts**

- [Patrick Hand on Google Fonts](https://fonts.google.com/specimen/Patrick+Hand) and the [SIL Open Font License](https://openfontlicense.org)
- [Nunito on Font Squirrel](https://www.fontsquirrel.com/fonts/Nunito) (licence check); the font files and `OFL.txt` come from the [google/fonts repository](https://github.com/google/fonts/tree/main/ofl/nunito)

**App icon**

- [flutter_launcher_icons on pub.dev](https://pub.dev/packages/flutter_launcher_icons)

**Saving data**

- [drift](https://pub.dev/packages/drift) and [drift_dev](https://pub.dev/packages/drift_dev)
- [path_provider](https://pub.dev/packages/path_provider), [build_runner](https://pub.dev/packages/build_runner) and [sqlite3](https://pub.dev/packages/sqlite3)
- [About SQLite](https://sqlite.org/about.html)
- Drift: [Migrations](https://drift.simonbinder.eu/migrations/), [Testing migrations](https://drift.simonbinder.eu/migrations/tests/), [Migration API](https://drift.simonbinder.eu/migrations/api/) and [Testing](https://drift.simonbinder.eu/testing/). My migration test writes the old version-1 tables by hand; Drift also offers generated schema files and a `SchemaVerifier` for that.

**Accounts**

- [dio](https://pub.dev/packages/dio) and [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage). I read the README and changelog of the exact versions in the downloaded packages (the Android minimum SDK, the backup advice), and did not use the pub.dev pages themselves.
- [connectivity_plus](https://pub.dev/packages/connectivity_plus): I read its README and the source of the exact version in the downloaded package (the Android build requirements, and the note that Android does not deliver connectivity changes to a background app); I did not use the pub.dev page itself.
- The API itself: the sync contract in the project notes and the `my-list-api` README (routes, error shape, 422 for a wrong password).
- I wrote the Android debug-only network security config and the `allowBackup` setting from what I know of Android; I did **not** open the Android developer pages for them this stage. What I did check: a release build's merged manifest has no `networkSecurityConfig`, and the debug one has it.

## Licences

- The app code in this repository is a personal practice project.
- **Patrick Hand** is licensed under the SIL Open Font License 1.1. The licence text is bundled with the app in [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt).
- **Nunito** is licensed under the SIL Open Font License 1.1 too. Its licence text is bundled in [`assets/fonts/Nunito-OFL.txt`](assets/fonts/Nunito-OFL.txt).
- The **app icon** pictures in `assets/icon/` are my own design.
- Packages keep their own licences (see their pages on pub.dev).

## Roadmap

- [x] Phase 1: tasks, filters, search and sort, drag to reorder, due dates, calendar, Light and Dark theme.
- [x] Phase 2a (review feedback): urgent bell, scrolling on every page, yellow stars, a **+** button instead of the quick-add field, one "Filter and sort" sheet instead of filter chips, and an "Are you sure?" step before deleting from the edit page (a dialog at the time).
- [x] Before saving: a **Due date** sort and **repeating tasks**, added now because they change the task data.
- [x] Phase 2b: tasks and the Light or Dark choice are saved on the device with Drift. Only the data layer changed (plus one small change to the theme provider, which now reads and saves the choice). The sample tasks were removed.
- [x] After that: scroll to the top after adding, an error message and rollback for every failed save, a **Dark mode** switch instead of a Theme page, task progress, a colour bar on each row, and "Today" or "Yesterday" in "Last edit".
- [x] Phase 3a-1: a footer bar (Home, Tasks, Calendar, Settings) instead of the side menu; Settings holds the progress and the Dark mode switch; Home is a placeholder. 
- [x] Phase 3a-2: a new look (deep teal and cream, Nunito headings, rounded soft cards, a filled pill for the open tab), the app icon, a short tick animation that respects "remove animations", and new screenshots.
- [x] Phase 3a-3: the Home dashboard (progress ring, week strip, today's schedule), `completedAt` on tasks with the first real database migration (1 to 2), and the Calendar opening on a day chosen from Home.
- [x] Phase 3b: the add and edit dialog became a full-screen editor page (title, a note that fills the screen, Undo, Save, discard prompt, "Untitled").
- [x] Phase 3c: subtasks (a checklist inside a task, stored as one JSON column), with a second migration (2 to 3).
- [x] Phase 3d: the database is ready for sync (UUID ids, tombstones for deleted tasks, sync columns, the outbox table; migration 3 to 4) and "today" no longer goes stale.
- [x] Phase 3e: accounts (register, log in, log out, token in secure storage, a Dio client, logout on a 401), tried against the real API.
- [x] Phase 3f: the sync engine (outbox written with every change, push then pull, conflicts by the server's clock, retries with backoff, a status in Settings and on the Tasks page), tried against the real API.
- [x] Reminder field and a UI polish pass: the reminder time in the editor and on the row (synced), a roomier Home card with the button next to the message, a week strip that shares the width, chips in the editor, and a teal Android 12 splash screen.
- [x] Settings uses one mist card colour for every section (no peach), and the progress bar shows its unfilled part.
- [x] A calmer Home page: no amber, a cream button and ring on the teal card, a week strip without boxes, and today's tasks as rows in one soft card.
- [x] Phase 3g, step 1: the app id is now `com.mylist.app`.
- Next: push notifications (Firebase setup, device token, permission, tapping a notification).
