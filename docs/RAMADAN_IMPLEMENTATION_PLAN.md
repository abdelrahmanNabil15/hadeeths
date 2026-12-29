# Ramadan 1448 — detailed implementation plan

Status: **proposal, nothing built yet.** No app code is written before the owner approves this plan.
Mockups: `marketing/mockups/ramadan/out/` (`simple_overview.png`, `premium_overview.png`, `prep_overview.png`, `verse_overview.png`, `reader_overview.png`, `khatma_overview.png`).
Estimates are **hands-on working hours for Claude**, not calendar dates, and exclude the owner's review, store review and device testing.

## 1. Goal and principles

Make Sakina the app people keep open through Ramadan, without making it harder to use.

1. **Every daily action is one or two taps.** Defaults are chosen for the user; advanced settings sit behind one tap.
2. **Automatic over manual.** Khatma progress, Ramadan mode and the daily wird work out themselves.
3. **No guilt.** Falling behind redistributes the wird. No red, no "late" counters.
4. **Local only.** No accounts, no server, no new data collected (store answers stay "no data collected"). Accounts are a later phase (section 9).
5. **Religious content rules (from `PROGRESS.md`) stay.** No dua, hadith or ruling text is written without an approved source and grading. No reward claims. Quran text is only ever read from the bundled files.
6. **No new dependency or font.** Everything below uses what is already in `pubspec.yaml` and `assets/fonts`.

## 2. What already exists (reuse, do not rebuild)

| Need | Existing piece |
|---|---|
| State | `flutter_bloc` cubits per feature; wiring in `lib/app/*_wiring.dart`, `app_dependencies.dart` |
| User database | `lib/core/database/` (`sqlite3`), numbered migrations in `schema.dart`, **currently version 5** (`quran_last_read`, `quran_bookmarks` are the newest) |
| Delete all my data | `lib/app/user_data_eraser.dart` (must be extended for every new table or preference) |
| Notifications | `core/notifications/notification_planner.dart` (max 60 pending, 7-day horizon, quiet hours) and `features/prayer_times/domain/reminder_plan_builder.dart` |
| Hijri date | `hijri_core` plus `HijriSettings` (Umm al-Qura or FCNA, manual correction of up to ±2 days; this covers moon-sighting differences) |
| Prayer times | `prayer_times_calculator.dart`, `PrayerDay` |
| Mushaf | 604 pages, `assets/quran/mushaf-madinah-lines.txt`; `sura_reader_page.dart` (947 lines), `mushaf_line_page.dart`, `verse_flow.dart` |
| Audio | `just_audio_quran_player.dart`, `quran_audio_cubit.dart`, `RecitationBar` |
| Shell / nav | `lib/app/shell/app_shell.dart`: per-tab navigators, glass bar, `BarVisibilityNotification`, `HidesBarOnScroll` |
| Android widget | Kotlin `NextPrayerWidget.kt` plus `widget_snapshot.dart` (plain-text snapshot, 7 days) |
| Flags | `lib/app/feature_flags.dart`, `FeatureFlags.store` for release builds |
| Share | `core/share`, share cards (flag `shareCards`) |

Before starting: confirm the state of PRs #8 (Quran) and #10 (UI revamp) in `PROGRESS.md`. This branch already contains the Quran feature, so reader work must be built on the merged result to avoid conflicts. **Work package 0 resolves this.**

## 3. Data model (new migrations)

All new rows carry a UUID or natural key and an `updated_at` so a future sync layer can be added without a rewrite. Positions only, never Quran text.

**Migration 6 — khatma**
```
khatma (
  id TEXT PRIMARY KEY,            -- uuid
  name TEXT NOT NULL,             -- "ختمة رمضان" or user text
  template TEXT NOT NULL,         -- ramadan | ramadan_x2 | days | custom
  start_day TEXT NOT NULL,        -- yyyy-MM-dd
  end_day TEXT NOT NULL,
  total_pages INTEGER NOT NULL DEFAULT 604 CHECK (total_pages = 604),
  warmup_days INTEGER NOT NULL DEFAULT 0,      -- optional pre-Ramadan segment
  warmup_pages_per_day INTEGER NOT NULL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 0,        -- at most one active (enforced in the repository)
  archived_at INTEGER,                         -- completed or removed, kept for history
  updated_at INTEGER NOT NULL
)
khatma_page (
  khatma_id TEXT NOT NULL REFERENCES khatma(id) ON DELETE CASCADE,
  page INTEGER NOT NULL CHECK (page BETWEEN 1 AND 604),
  read_at INTEGER NOT NULL,
  PRIMARY KEY (khatma_id, page)
) WITHOUT ROWID
```
Progress is derived from `khatma_page` (at most 604 rows per khatma). "Today's pages" is the rows whose `read_at` falls on today's local date. The daily wird is **computed, never stored**: `ceil(remaining pages / remaining days)`, so being late simply recomputes it. Cap of 5 non-archived khatmas.

**Migration 7 — preparation**
```
bag_habit (habit TEXT PRIMARY KEY CHECK (habit IN ('wird','prayer_on_time','adhkar')), enabled INTEGER, updated_at INTEGER)
bag_log (day TEXT, habit TEXT, PRIMARY KEY (day, habit)) WITHOUT ROWID
qada (id INTEGER PRIMARY KEY CHECK (id = 1), owed INTEGER CHECK (owed >= 0), updated_at INTEGER)
qada_log (day TEXT PRIMARY KEY, delta INTEGER NOT NULL)   -- one row per day a make-up fast was logged
```

**Preferences** (existing `shared_preferences` pattern): Ramadan-mode override, Ramadan start adjustment (reuses `HijriSettings`), suhoor/iftar reminder toggles (off by default), qada reminder toggle (off by default), selected greeting template and name, "dismissed warm-up card".

`UserDataEraser` and its test are extended in the same change as each migration (owner rule). Migration tests follow the existing pattern (upgrade from every earlier version keeps data).

## 4. Work packages

Size is hands-on hours. "Needs" lists hard dependencies.

| # | Package | Contents | Hours | Needs |
|---|---|---|---|---|
| **0** | Groundwork | Confirm/merge state of #8 and #10; new flags `khatma`, `ramadanMode`, `ramadanPrep` in `FeatureFlags` (on in `store` only when each milestone ships); l10n scaffolding for AR/EN strings; Ramadan date helper (1 Ramadan from `hijri_core` + adjustment) with tests | 3 | owner decision on PRs |
| **1** | Khatma core | Domain (`Khatma`, wird calculation, catch-up redistribution), SQLite repository, migration 6, `KhatmaCubit`, eraser, unit tests (calculation edge cases: leap days, started late, finished early, 5 cap, single active) | 8 | 0 |
| **2** | Khatma UI | Create flow (one screen, 4 templates), khatma list, soft "behind" message, archive/complete state, Home entry points | 8 | 1 |
| **3** | Immersive reader | Reader opens with bottom bar hidden (`BarVisibilityNotification`), tap toggles chrome, eye toggle (TalkBack alternative), single bottom strip (eye, page number, khatma ring, play), **automatic page marking** (a page counts when it was visible ≥ 8 s or the user turned past it), back restores the bar | 10 | 1 |
| **4** | Audio panel | Compact and expanded audio panel that never covers text, playing-verse highlight, auto page turn, speed, repeat, **sleep timer (free)**; reuse `quran_audio_cubit` | 8 | 3 |
| **5** | Verse actions | Add "مشاركة" and "وصلت إلى هنا في ورد اليوم" to the existing long-press sheet, selected-verse highlight, toast with undo | 4 | 1 |
| **6** | Home | "ورد النهارده" card, Ramadan sky states (day, iftar dusk, night) on the existing hero, Ramadan countdown, iftar/suhoor countdown, auto Ramadan mode from the Hijri date | 10 | 0, 1 |
| **7** | Ramadan reminders | Suhoor and iftar candidates in the planner, neutral text ("الإفطار بعد ١٠ دقائق"), tap opens the iftar dua screen; budget check against the 60-item cap | 8 | 6; **dua text must be approved first** |
| **8** | Imsakiya | Month table from `prayer_times_calculator`, offline, shareable 1080×1350 image | 6 | 0 |
| **9** | Qada counter | Migration 7 part, cubit, screen, optional reminder, eraser | 4 | 0 |
| **10** | Ramadan bag | Habit picker, daily check-offs, bag illustration (vector, `flutter_svg`), gentle streak | 8 | 0; Android/iOS review of the artwork |
| **11** | Khatma warm-up | Optional Shaban card, two-segment plan on the khatma, timeline screen | 4 | 1, 2 |
| **12** | Greeting cards | 3 templates, name field, render-to-image, share | 5 | shareCards infra |
| **13** | Widgets | Extend the existing Android widget and snapshot (Ramadan countdown, iftar/suhoor, khatma progress). **iOS WidgetKit: not possible to verify without a Mac, so it is not committed to in this plan.** | 10 | 6 |
| **14** | Preparation hub | "تجهيزات رمضان" screen listing the items with their status | 3 | 9–12 |
| **16** | Ramadan atmosphere (زينة رمضان) | Decor layer that switches on automatically 10 days before 1 Ramadan and stays through Eid (window from the Ramadan date helper, ±adjustment); swaying glowing lanterns, glowing crescent, twinkling garland on the Home hero, soft gold glow on the khatma ring / iftar countdown / active nav item, Ramadan icon set (lantern, crescent, star, dates) used while the mode is on, one-time welcome moment; **built with `CustomPainter` + `AnimationController` only (no Lottie, no new dependency)**; Settings toggle ("زينة رمضان", on by default, off = fully static); respects the system reduce-motion setting; animation ticker stops when the screen is not visible; **the Mushaf page is never decorated**; tests for the date window, toggle, reduce-motion and no ticker when hidden | 14 | 0, 6 |
| **15** | Hardening | TalkBack/VoiceOver labels, 200% text, RTL, dark mode pass, l10n AR/EN completeness, coverage gate (80%), integration tests on the emulator, `PROGRESS.md` and docs updates | 10 | all |

Total about **121 hands-on hours**; the core Ramadan path (0–7, 15 partial) is about **66**; the preparation set (8–12, 14) about **30**; widgets about **10**; atmosphere (16) about **14**.

## 5. How we finish it (delivery shape)

Ship in small, separately releasable slices, each behind a flag, so a late item never blocks the rest.

| Release | Contents | Why this order |
|---|---|---|
| **A — quick wins** | WP 0, 8, 9, 10, 14 | Useful immediately (Rajab/Shaban), no change to the reader or the schema's existing tables, lowest risk |
| **B — khatma and reader** | WP 1, 2, 3, 4, 5, 11 | Biggest change; needs time on devices and owner review; must be in users' hands before Ramadan so they can start the wird |
| **C — Ramadan mode** | WP 6, 7, 12, 13, 16 | Needs the khatma; the reminders need approved dua text; closest to Ramadan so it can be adjusted last |
| **Hardening** | WP 15 runs through all three | Every release passes format, analyze, tests, coverage, release-config check |

If time gets tight: drop in this order — widget (13), animated parts of the atmosphere (16, keep the static decor), greeting cards (12), bag artwork polish (10), warm-up (11). Never drop hardening or the eraser changes.

## 6. Tests and quality gates (per work package)

- Unit tests for every calculation (wird, Ramadan dates, imsakiya rows, qada deltas) with fixed clocks.
- Migration tests: each upgrade path keeps existing data and rejects too-new databases (existing pattern).
- Cubit tests with fakes; widget tests for each new screen in Arabic and English, light and dark, 200% text.
- Notification planner tests including the 60-item budget with suhoor/iftar added.
- Eraser test per new table/preference.
- Gate before any push: `dart format`, `flutter analyze`, `flutter test --coverage`, `tool/check_coverage.dart 80`, `tool/check_release_config.sh`.
- On-device (emulator) check for the reader, audio and notifications; iOS cannot be run here, so iOS-only behaviour is reported as untested.

## 7. Risks and how they are handled

| Risk | Handling |
|---|---|
| PRs #8/#10 not merged, so reader work collides | WP 0 first; build on the merged state |
| Notification cap (60, iOS 64) with 5 prayers + suhoor + iftar + khatma + qada | Planner already prioritises; add a budget test; suhoor/iftar reminders have higher priority than salawat/optional ones |
| Start of Ramadan differs by sighting | Reuse `HijriSettings.adjustmentDays`; show a one-tap ±1 day correction in Ramadan mode |
| Auto page marking counts pages the user only skimmed | Dwell threshold (8 s) as a named constant; "وصلت إلى هنا" lets the user correct it |
| Immersive reader hides navigation, which TalkBack users need | Explicit eye button, large touch target, announced state; test with TalkBack on a device |
| Animations drain battery or janks low-end phones | Two or three cheap tickers only, paused when the page is hidden, off under reduce-motion or the Settings switch; profile on a low-end device before release |
| Arabic-Indic zero renders as a dot in Cairo, making countdowns hard to read | Decision needed (section 8): Latin digits for countdowns and the imsakiya |
| Religious text not approved in time | Reminder and dua screens ship with the dua text hidden behind the approved-content check; nothing is invented |
| Store review (Play Data safety / Apple) | No new data collection, so declarations stay valid; the greeting-card name stays on the device |

## 8. Decisions needed from the owner (with the recommended default)

1. Immersive reader (bottom bar hidden in the reader): **yes**.
2. Sleep timer free: **yes**.
3. Max khatmas: **5, one active**.
4. Wird unit: pages, with "≈ جزء" shown beside it.
5. Day complete when: **automatic**, with "وصلت إلى هنا" to correct.
6. Home red date card during Ramadan: **restyle to match the Ramadan hero** (final look with the owner).
7. When "before Ramadan" starts on Home: 34 days before (5 January 2027), for both the big card and the small entry.
8. Countdown digits: **Latin digits** for countdowns and the imsakiya table.
9. Dua source: owner supplies or approves the text, with source and grading, before WP 7.
10. Which release to start with (section 5 recommends A, then B).
11. Atmosphere (16): on by default with a Settings off switch (recommended); starts 10 days before 1 Ramadan and ends 3 days into Shawwal (recommended); no change to the launcher icon (an alternate launcher icon needs native Android activity aliases and iOS alternate icons, so it is out of scope unless the owner asks).

## 9. Not in this plan (kept for later)

- **Accounts and sync.** Not in this version: the app currently collects no data and the store answers say so. Local data is designed to be sync-ready (UUIDs, `updated_at`). Cheaper first step if needed: export/import of the data file and OS backup (Android Auto Backup, iCloud). If accounts are later wanted, Firebase Auth + Firestore is the quickest path because Firebase is already linked.
- Group khatma with family, fasting-rulings content, zakat al-fitr calculator, taraweeh counter, iOS widget.

## 10. Definition of done (per release)

All gates in section 6 pass; flags default correct in `FeatureFlags.store`; `PROGRESS.md` lists the release, the tests and what was not run on a device; the eraser covers every new datum; no religious text added without an approved source.
