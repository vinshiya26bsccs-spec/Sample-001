# Family Hub Board

A family-friendly Flutter Android app (Material 3, light + dark themes) that
brings a family's calendar, chores, shopping lists, notes/announcements and
photo albums into one offline-first hub.

- Package / application id: `com.familyhub.family_hub_board`
- All Flutter commands run from this folder (`Source-Code/`).

```powershell
cd Source-Code
flutter pub get
flutter run                # Android device/emulator
flutter analyze
flutter test
flutter build apk --release
# -> build\app\outputs\flutter-apk\app-release.apk
```

## Features (requirements 1–24)

1. Flutter project scaffolded in place (`flutter create . --platforms=android,web`).
2. Material 3 branding (indigo/teal/amber seed palette), light + dark themes,
   system/light/dark selectable in More → Settings.
3. Bottom navigation: Home, Calendar, Chores, Shopping, More.
4. Welcome/onboarding: 3-slide intro, then create a workspace (your name +
   family name) or explore the seeded sample family.
5. Home dashboard: greeting from the active profile, quick actions, today's
   events & due chores, overdue warning, upcoming events, pinned announcements.
6. Family workspace creation (name, generated 6-char invite code).
7. Invitation/joining: copy the invite code; a member joins with the code on a
   device that holds this workspace (see Limitations).
8. Member profiles & roles: Admin / Member / Child, avatar emoji, edit profile,
   admin-only member removal, switch the active profile on shared devices.
9. Shared calendar: month view (Mon-first), event dots, today highlight,
   select a day to see its events.
10. Add / edit / delete events with title, location, notes, member, category,
    start/end date+time validation.
11. Event reminders: per-event reminder lead time (none/15/30/60 min/1 day)
    scheduled as real system notifications (`flutter_local_notifications`,
    exact-ish scheduling permission declared), plus an in-app notification centre.
12. Chores dashboard: progress bar, filters (All/Today/Overdue/Done/History),
    filter by member.
13. Create & assign chores (title, notes, due date, member, priority, repeat).
14. Chore completion & history: tick to complete, history records who/when;
    complete from Home too.
15. Recurring chores: Daily/Weekly/Monthly — completing spawns the next
    occurrence automatically.
16. Shared shopping lists: multiple lists, add items with quantity + category.
17. Shopping collaboration, search & filters: search box, category chips,
    hide-bought toggle, sorting (name/category/quantity), quantity steppers,
    who-added attribution. Everybody using the workspace edits the same lists.
18. Family notes & announcements: create/edit/pin/delete, Note vs Announcement.
19. Family photo gallery: pick from gallery or camera (`image_picker`),
    thumbnails grid, full view, delete.
20. Photo albums & captions: multiple albums, captions, add-photo dialog picks album.
21. Offline storage & synchronisation: every change is saved immediately to
    on-device storage (SharedPreferences JSON) and counted in an outbox
    (“pending changes”); Backup & sync exports/imports the whole workspace
    JSON via clipboard and marks it synced. Works fully offline.
22. Notifications & global search: scheduled system notifications + in-app
    notification centre (unread badge, mark all read); search across events,
    chores, shopping items, notes, members and photo captions.
23. Security, responsiveness & accessibility: local-only data (no account, no
    tracking; backup JSON is the only export and is user-initiated), role-gated
    UI actions, content capped at 900dp width on large screens, 48dp+ targets,
    labelled icon buttons, semantic text scaling from the platform.
24. Testing & documentation: `test/widget_test.dart` (8 tests: onboarding,
    navigation, calendar tab, persistence, recurring chores, invite codes,
    backup round-trip, accessibility guideline) — run `flutter test`.

## Data model & persistence (offline-first)

`lib/models/models.dart` — Member, CalEvent, Chore, ChoreHistory, ShopList/
ShopItem, Note, Album, Photo, AppNotification (all JSON (de)serialisable).

`lib/core/store.dart` — `AppStore` (ChangeNotifier) owns all state, persists
the whole workspace as one JSON document under the `family_hub_v1`
SharedPreferences key after every mutation, seeds a sample family on first
run, schedules/reschedules reminders, and provides backup export/import.

Photos are stored as compressed base64 (max 1024px, quality 60) inside the
same JSON document so a backup is self-contained. Very large photo libraries
will inflate backups — treat the backup JSON as private.

## Backend limitations (honest scope)

There is **no cloud server** in this build (no accounts, no Firebase/Supabase
configured in this template). Consequences:

- “Sync” between phones is manual: export a backup JSON on one device and
  import it on the other. Changes made concurrently on two devices do not
  auto-merge.
- Invite codes add a member on a device that already holds the workspace;
  a brand-new phone must import a backup first, then join with the code.
- System reminders are local device notifications scheduled by
  `flutter_local_notifications`; they fire on that device only.

To go multi-device live, replace `AppStore` persistence with a backend
(Firestore/Supabase) keeping the same models — the UI layer already talks
only to `AppStore`.

## Structure

```
lib/main.dart            app entry, onboarding, shell + bottom navigation
lib/core/theme.dart      Material 3 light/dark branding
lib/core/store.dart      offline-first state, persistence, backup, seeding
lib/core/notify.dart     local notification scheduling
lib/core/widgets.dart    shared widgets & dialog helpers
lib/models/models.dart   data models
lib/screens/home.dart    dashboard
lib/screens/calendar.dart month calendar + event form
lib/screens/chores.dart  chores dashboard, filters, history, chore form
lib/screens/shopping.dart lists, search/filter/sort
lib/screens/family.dart  workspace, members, invite/join, roles
lib/screens/notes_photos.dart notes/announcements, gallery & albums
lib/screens/more.dart    More hub: notifications, global search, backup, settings
test/widget_test.dart    widget + unit tests
```

## Verification performed

- `flutter pub get` — OK
- `flutter analyze` — 0 errors, 0 warnings (info-level deprecation notices
  only: this machine's Flutter is `3.52.0-0.2.pre` (master), where
  `package:flutter/material.dart` is deprecated in favour of `material_ui`;
  the app uses the standard Material library and compiles/runs correctly)
- `flutter test` — 8/8 passed
- `flutter build apk --release` — see report for APK path/size
