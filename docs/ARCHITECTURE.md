# Architecture

Implements ADR-1 to ADR-5 of [`PHASE0_REVISED_AUDIT.md`](PHASE0_REVISED_AUDIT.md). Phase 3 changed the structure, not
the behaviour: every user-visible flow works as at the end of Phase 2.

## Layout

```text
lib/
  main.dart                      entry point (debug-only Bloc observer)
  app/
    app.dart                     MyApp: providers, theme, home
    app_dependencies.dart        builds the repositories once (live) or takes fakes (tests)
    feature_flags.dart           which Phase 3 sections are on (all off in a normal build; preview with
                                 --dart-define=HADEETHS_PREVIEW_SECTIONS=true)
    shell/                       AppShell (bottom navigation with Home first, one Navigator per section, back handling), MorePage,
                                 ComingSoonPage. Used only when a section flag is on; otherwise the app opens on HomePage as before
  core/                          shared infrastructure; knows nothing about features
    errors/failure.dart          Failure + FailureKind (what went wrong, no raw exceptions)
    result/result.dart           Result<T> = Success | Err, Result.guard(...)
    network/                     HadeethClient (timeouts, retries, error mapping), endpoints
    json/json_helpers.dart       defensive JSON readers
    state/load_status.dart       LoadStatus shared by all cubits
    cache/                       ResponseCache (file, in-memory, switchable) and CachedFetcher (read-through policy)
    format/                      Digits (Western or Arabic-Indic for the app's own numbers; never applied to source text)
    time/                        Clock (always UTC), TimeZoneRules (offset at an instant; DST-aware wall-clock helpers), IanaTimeZone (IANA database, offline)
    notifications/               NotificationPlanner: pure, deterministic plan of what to keep pending (window, quiet hours,
                                 dedupe, platform limit, stable ids) and a diff against what is pending. No plugin, no UI yet
    database/                    UserDatabase over sqlite3 (user's own data, on-device only), MigrationRunner (one transaction per
                                 version, refuses a newer schema, corrupt file is set aside not deleted), schema.dart (released migrations)
    permissions/                 PermissionGateway (platform wrapper, implemented per feature) and PermissionFlow (explain first,
                                 then the system prompt; denial is an outcome, never an error)
    design_system/               tokens.dart (light and dark palettes, spacing, radii, sizes, motion) and AppTheme
    widgets/                     AppTile, ExpandableSection, state views (loading, skeleton, error, empty), ...
    licences.dart                font licence texts for the licences page
    logging/
  features/prayer_times/         (Phase 3B; behind the Prayer section flag) domain: CalculationSettings, PrayerDay, PrayerMoment, Qibla,
                                 PrayerPreferences (method proposed once), CityCatalog, CountryLookup, LocationSetup, PlaceFollower
                                 (reads the position on opening, only if agreed to, and moves the place), PrayerServices;
                                 data: AdhanPrayerTimesCalculator, GeolocatorLocationService + permission gateway, preferences repository;
                                 Hijri (HijriConverter, HijriCoreConverter); live compass (WorldMagneticModel, HeadingCalculator,
                                 CompassSource over sensors_plus); presentation: PrayerCubit, PrayerPage, city picker, method,
                                 Hijri and Qibla pages (see PRAYER_TIMES_VALIDATION.md)
  core/text/                     normalizeForSearch (Arabic spelling variants for matching only; shown text is never changed)
  l10n/                          ARB files and generated AppLocalizations (+ context.l10n helper)
  features/
    categories/
      domain/                    HadithCategory, CategoriesRepository (interface)
      data/                      CategoryDto, remote data source, CategoriesRepositoryImpl
      presentation/              CategoriesCubit, HomePage, CategoryPage, widgets
    hadiths/
      domain/                    HadithSummary, HadithPage, HadithDetails, HadithsRepository
      data/                      DTOs, remote data source, HadithsRepositoryImpl
      presentation/              HadithListCubit, HadithDetailCubit, pages, widgets, share text
    search/
      domain/                    HadithSearchResult (+ highlight parsing, excerpt), SearchRepository
      data/                      search DTO ("no match" is an object, not a list), data source, repository
      presentation/              SearchCubit (debounce, minimum length, stale-answer guard), SearchPage
    settings/
      domain/                    AppSettings (language, theme, reading size), SettingsRepository
      data/                      SettingsRepositoryImpl over shared_preferences (corrupt values fall back)
      presentation/              SettingsCubit, SettingsPage, AboutPage, reading-size control
```

## Rules (enforced by `test/architecture_test.dart`)

| Layer | May depend on | Must not depend on |
|---|---|---|
| `domain` | Dart, `equatable`, `core/result`, `core/errors` | Flutter, Dio, `data`, `presentation` |
| `data` | `domain`, `core` | `presentation`, Flutter widgets |
| `presentation` | `domain`, `core`, Bloc, Flutter | Dio, any `data` file, DTOs |
| `core` | itself | `features` |

Only `lib/app/` (and each feature's `data/`) may reference a `*_repository_impl.dart`.

## Data flow

```text
Widget -> Cubit -> Repository (interface, domain)
                      `-> RepositoryImpl (data) -> RemoteDataSource -> HadeethClient (Dio)
```

- `HadeethClient` returns decoded JSON or throws a `Failure` (timeouts 10 s connect / 20 s receive; retries only for
  timeouts and 502/503/504, at most twice).
- The remote data source parses JSON into DTOs (`parseResponse` turns parsing problems into `FailureKind.parse`).
- The repository maps DTOs to domain entities and returns a `Result` (`Result.guard` catches `Failure` and also turns any
  unexpected exception into `FailureKind.unexpected`).
- Cubits switch on the `Result` and expose explicit states (`LoadStatus` plus data and failures).

## Saved copies (offline reading of opened content)

`CachedFetcher` sits between the data sources and `HadeethClient`:

1. a saved copy younger than the policy's `fresh` age is returned without a request (categories and lists 1 day, a hadith 7 days);
2. otherwise the server is asked, the answer is parsed first and saved only if it parses (a bad answer never replaces a good copy);
3. if the server cannot be reached (no connection, timeout, 5xx) an older copy is used, up to 60 days;
4. "not found" deletes the copy; pull-to-refresh (`refresh: true`) skips step 1.

Copies are the decoded JSON exactly as received, one small file each in the app's private storage (`FileResponseCache`:
atomic writes, each file records its own key, least-recently-used eviction above 20 MB, any I/O problem behaves like a miss).
Search is never cached. The user's "Offline reading" setting switches the cache (`SwitchableResponseCache`) and clearing
it removes the files. Repositories, cubits and screens are unaware of the cache apart from the `refresh` flag.

## Navigation shell (Phase 3A-3)

With every section flag off the app is unchanged: `HomePage` is the home and there is no bottom bar. When a section is on,
`AppShell` shows a bottom navigation bar (Home, Hadiths, Quran, Prayer, More; only the sections that are on) and keeps one
`Navigator` per section, so pages opened inside a section keep the bar visible and a section keeps its place when you leave it.
System back closes the open page, then returns to Home, then leaves the app (`PopScope.canPop` is true only at the very first
page, so Android's back-to-home animation still works). Settings and "Sources and rights" move to More while the bar is showing.
The bar (`GlassNavigationBar`) is a liquid-glass capsule floating over the sections: the shell's `Scaffold` has `extendBody`, so
pages run under it and receive its height as `MediaQuery.padding.bottom`. A scroll view with its own padding adds that inset with
`EdgeInsets.withBottomInset(context)` (`core/design_system/scroll_insets.dart`); bottom sheets open on the root navigator, over
the bar. Its sizes follow iOS 26's own tab bar (62 high, 21 from the sides and bottom, a full capsule highlight), and so does its
behaviour: touching it lifts the highlight into a drop of glass that runs to the section under the finger and follows
it; the icon under the lens grows and takes the accent colour, and letting go chooses the section (start-to-end, so it mirrors in
Arabic). The spring values are tuned by eye; Apple does not publish its own. It runs under the icons and labels, so the section
being chosen is never hidden. For smooth slides the drop is painted rather than a second lens, only the sections it is over are
rebuilt, and on Android the capsule is one backdrop blur; iOS keeps the `liquid_glass_easy` lens (pinned to 5.2.0; `main.dart`
loads its shaders before `runApp` and never fails start-up on them). Everything visible is drawn again on each frame of a slide,
so costly still pictures (the Home sky, the Ramadan entry's cloth) go through `StillPaint`, which keeps them as an image. The bar is still a Material
`NavigationBar` inside, so semantics and RTL are the system's. With "increase contrast" it is a solid capsule with no glass, and
with "remove animations" the selection jumps and never lifts.
In the mushaf (both reading modes) the bar slides out of the way: the reader is wrapped in `HidesBarOnScroll`
(`core/widgets/hides_bar_on_scroll.dart`), which turns vertical drags into a `BarVisibilityNotification` for the shell. It hides
when the text is dragged down and comes back when it is dragged up, reaches the top, or another page opens or closes. Every
other page leaves the bar where it is.
Only the bar moves: the bottom inset the pages receive stays the same, so nothing reflows. With a screen reader on it never hides.
More has two groups: the personal tools as large tiles (the adhkar first, on the emerald card across the width, then the
counter, tracker and favourites two to a row, one to a row when they would not fit at large text), then the app's own pages
(Settings, Sources and rights, Rate) as a `SettingsSection` list. Each tile is one button for a screen reader.
Switches and sliders use the same package through `core/widgets/glass_controls.dart`: `AppSwitch` (in
`SettingsSwitchRow`, `SwitchRow` and the reminders card) and `AppSlider` (reading size, adhan volume). The thumb lifts into
glass while it is held and settles back into a solid pill. The package's controls carry no semantics and always put "on"
and "more" on the right, so the wrappers add the toggle/slider semantics (state, value, increase and decrease, enabled),
hide the package's own tree, and mirror the control in Arabic. Disabled controls are faded and ignore touches. With
"increase contrast" or "remove animations" they are the Material `Switch` and `Slider`. Glass appears only on controls that
float over content or are picked up by the finger; cards, sheets, dialogs and reading text stay solid for legibility.
`test/flutter_test_config.dart` sets the glass up the way `main.dart` does (lite glass where shaders cannot run).
The navigation bar colours come from the existing palette and are covered by the contrast tests. Prayer-state colours are not
added yet: they will be designed with the prayer dashboard in 3B, where they can be judged in context.

## Dependency injection

Constructor injection plus `RepositoryProvider`. `AppDependencies.live()` builds one `HadeethClient` and both
repositories; `MyApp(dependencies: ...)` accepts fakes. `CategoriesCubit` lives above the `Navigator`; list and details
cubits are created per screen with `BlocProvider`.

## Localization, direction, accessibility and design

- gen-l10n with `app_ar.arb` as the template and `app_en.arb`. `MaterialApp` supports `ar` and `en`; anything else
  falls back to Arabic. `context.apiLanguage` is the API language code and flows through the cubits to the repositories.
- A `CategoriesCubit` keyed by language sits above the navigator: a language change reloads the tree.
- Layout uses `AlignmentDirectional` / `EdgeInsetsDirectional` and Material icons that mirror on their own; nothing forces
  a text direction.
- Category cards sit in rows that are as tall as their tallest card (no fixed heights), with fewer columns as text grows.
- Screen readers: headings are marked, tiles announce title and count, expandable sections announce expanded/collapsed,
  errors are live regions, icon buttons have tooltips.
- Settings are loaded before the first frame (`main` awaits them), so the saved language and theme apply immediately.
  `MyApp` rebuilds `MaterialApp` from `SettingsCubit`; the language-keyed `CategoriesCubit` reloads on a language change.
- Reading text: Amiri for Arabic (line height 2.0), Cairo for English (1.7), scaled by the reading-size setting on top of
  the device text size. Cards and tiles use theme colours only; no widget hard-codes a colour.
- Motion: sections animate for 250 ms; with the system's "remove animations" setting nothing animates (and no
  `AnimatedSize` is built, which would assert with a zero duration).

### Design foundations (UI Phase A, additive)

- `AppMotion` (tokens): `instant` 100, `short` 150, `medium` 250, `page` 280 (`pageReverse` 220), `emphasis` 400 ms, and the curves
  `standard`, `enter`, `exit`. Read them as `context.motion(AppMotion.medium)` (`design_system/motion.dart`), which returns zero when the
  system removes animations. `test/core/motion_test.dart` fails if a screen, shell file or shared widget contains a `Duration(...)` literal.
- `AppColors` (theme extension): success, warning and the reading surface, with contrast-checked pairs; `AppColors.of(context)`.
- `AppTypography.of(context)`: named styles (display, title, heading, body, meta, label, number). Hadith text keeps `ReadingText`.
- `appRoute()` (`core/navigation`): opt-in page route per call site. iOS keeps the platform slide; elsewhere a short fade with a 2%
  vertical move; nothing moves with animations removed. No existing route uses it yet. When a flow adopts it, adopt it for the whole
  flow including its first route: the page underneath is moved by its own route's transition, so a mixed stack would fade one page
  while the default transition still slides the other.
- `Haptics` (`core/haptics`): `selection()` and `alignment()` through the system; no in-app setting. Not yet used (the Qibla cue still
  calls `HapticFeedback` directly until UI Phase D).
- Shared widgets added: `StatusBanner`, `AnimatedStateSwitcher`, `PressableScale`. No existing widget changed.
- Finding: `MaterialApp` is given a new `AppTheme.light()` on every settings rebuild, and the theme contains closures that never compare equal,
  so the theme animates (about 200 ms) on each settings change. Left as is; to be looked at in UI Phase B.
- UI Phases B and E: `TabFade` fades a section in on selection. **Every route in the app is an `appRoute()`** (the first page, the shell's
  section roots and every push); no code builds a `MaterialPageRoute` by hand (`test/app/phase_e_test.dart` fails if one appears). iOS keeps the
  platform slide inside `AppPageRoute`. `AppTile.pressFeedback` is opt-in and is still off on every released tile. The `MaterialApp` themes are built
  once in `_MyAppState`. Home and the hadith list fade between loading, error, empty and loaded (`AnimatedStateSwitcher`, one key per state, so
  loading more pages never fades); the hadith details page fades only between loading and error, never the hadith itself.

### Luxury revamp (branch `ui/g-luxury-revamp`)

The same design system, refined; no competing system and no new dependency or font file.

- **Palette** (`tokens.dart`): light is warm ivory canvas, midnight-emerald primary (`0B4A3B`), charcoal text, sage containers,
  muted gold secondary. Dark is a charcoal canvas whose container steps add emerald, not an inverted light theme.
- **`AppColors` roles added**: `gold`, `goldSoft` (ornaments and thin rules only, never text or large areas), `sage`/`onSage` (count
  pills, secondary surfaces), `hero`/`onHero`/`onHeroMuted`/`heroAccent` (the midnight-emerald panels). Text pairs are tested at 4.5:1,
  marks at 3:1 (`test/core/app_colors_test.dart`).
- **Shape and depth**: `AppRadius` control 12, card 16, sheet and dialog 24, pill; `AppBorders.hairline`/`emphasis`;
  `AppShadows.soft` is the only shadow, used for raised cards (reading surface, home search). Surfaces are flat by default.
- **Type**: `AppFonts.editorial` is Amiri (Naskh Arabic plus serif Latin, already bundled); `AppTypography.editorialTitle`,
  `editorial` and `sectionLabel` (no letter spacing, which would break Arabic joining). Cairo stays the UI face; reading text keeps
  `ReadingText`. Hadith titles use the editorial face at regular weight, because titles can be a whole sentence.
- **Theme** (`app_theme.dart`): component themes for inputs (rounded, 3:1 edge, brand focus), dialogs, sheets (drag handle, 24 corners),
  switches, sliders, chips, progress, segmented buttons, tooltips, popup menus, cards, icon and outlined buttons, the navigation bar
  (card colour, sage pill, brand label) and a calm `InkRipple`.
- **Shared components** (`core/widgets`): `AppCard` is the one card (tiles, option groups, search entry, reading surface, expandable
  sections, result cards and settings groups all use it). `GeometricPattern` is an eight-fold star lattice drawn in code at 4 to 8%
  opacity: no semantics, its own layer, no animation, never behind reading text. `OrnamentDivider` is a fine rule with a small gold
  star. `showOptionsSheet` and `SheetOption` give every options sheet the same look. `AppIcons` holds shared glyphs; the chevron is
  `chevron_right_rounded`, which mirrors in RTL. `StateMedallion` is the empty and error emblem.
- **Screens**: home has a `HomeHero` (emerald panel, date from an injected `Clock`, gold ornament, editorial title, raised search).
  Loading, error and empty states use a compact header so the message stays visible at 200% text. The prayer page's next prayer uses
  the same emerald panel. The hadith page has an editorial title, ornament, raised reading surface and a quiet credit footer. Search has
  a rounded field with the search icon in the brand colour. More has leading icons, with the personal pages grouped apart from Settings
  and About. Location setup uses the medallion. Skeletons are hairline cards with faint text bars, and stay static.
- **Screenshots**: `flutter test test_screens/screens_test.dart --dart-define=SHOTS=<name>` renders the main screens with fake data
  and the real fonts into `build/screens/<name>/`. It covers Arabic and English, light and dark, 200% text and a tablet width. It is
  not part of `flutter test` (only `test/` runs there). The test renderer draws `BoxShadow` blur as a hard band; on a device the
  shadow is soft (checked on the emulator).


## Decisions kept

- State management: `flutter_bloc` (ADR-1). DI: no second container (ADR-2). Routing: `Navigator` (ADR-3).
- Phase 4 will add a local data source next to the remote one inside each repository implementation; the domain
  entities and cubits should not need to change.

## Testing map

`test/` mirrors `lib/`: DTO parsing, data sources and repositories (fake Dio adapter), cubits (fake repositories),
widget flows through `MyApp` with fake repositories (both languages), accessibility, text-scale and contrast checks across both languages and both themes, search and settings flows,
translation parity, and the architecture rules. Nothing touches the live API.

## Home (the first section)

- Approved by the owner as a navigation change: with the shell on, the app opens on Home (`ShellTab.home`, "الرئيسية"),
  before Hadiths. `lib/features/home/`: `SkyMoment`, `SunPosition` and `MoonPhase` (domain, pure Dart, in
  `sky_timeline.dart`), `HomeSky` and `SkyPalette` (the painted sky), `HadithCalendarPage` and `TodayPage`.
- The sky follows the place's own prayer times: night until 50 minutes before Fajr, dawn at Fajr, sunrise at sunrise,
  noon at Dhuhr, afternoon at Asr, the golden hour 50 minutes before Maghrib, sunset at Maghrib, dusk, night at Isha
  (stages blend in between). The sun rises on the east side at sunrise, is highest at Dhuhr and sets at Maghrib; at night
  the moon has the shape of the Hijri day (none drawn around the new moon). Without a place the sky follows the phone's
  clock with a typical day, and the headline asks for a city (its button opens the Prayer section). Under it: a city
  skyline and a mosque, painted, whose foot fades into the page. No image files.
- The headline: weekday and Hijri date, the place, then the next prayer in the reading font with its time and what is
  left ("in 3 hours and 1 minute", to the minute), read as one line. The page redraws on each new minute and moves on
  when a prayer time comes; it reloads when shown again (section selected, a page above it closed) and on resume.
- The day card (when the tracker's storage is there) marks today's five prayers with the tracker's own cubit and
  repository, so a mark made here is the tracker's; the coming prayer is lifted out. At large text it becomes one prayer
  per row. Then the adhkar for this hour (one `AdhkarCubit` owned by the shell, shared with the adhkar page so progress is
  the same in both), the hadith of the day as a wall-calendar page (both calendars on its binding, the source credit),
  "Continue reading" (the shell switches to Quran and asks `QuranPage.openRequests` to open the reader there), and the
  tools: subha, Qibla, adhkar, tracker, each an equal square with its own line drawing (painted, after the design) and its
  name under it.
- Contrast: `SkyPalette` keeps white text above 4.5:1 over every stage under the headline shade (tested per stage).

## First run

- Approved by the owner: with the shell and the prayer section on, the app opens on the first run while no prayer place
  is saved (a new install, or after "Delete all my data"). `FirstRunGate` (`lib/app/first_run_gate.dart`) reads the saved
  place, then shows `FirstRunPage` (`lib/features/onboarding/`) or the app. A place already saved opens the app directly,
  so existing users never see it. `AppDependencies.firstRun` is on in the real app and off by default in tests.
- Step 1, "Where do you pray?": the same sky as Home and why the location is needed (prayer times and the Qibla; read when the app opens,
  kept on the phone). The words are the explanation, so "Use my location" goes straight to the system prompt. "Choose a
  city" needs no permission. Problems are shown with the prayer section's own messages and settings actions.
- Step 2, "Never miss a prayer": today's five times at the place, then three switches that start on: the adhan (a short
  recording, Ali bin Ahmed Mulla from the Masjid al-Haram, only where the phone can play a downloaded adhan with a
  reminder), salawat (every two hours, 9:00 to 21:00, the existing defaults) and, on Android, exact timing. "Turn on
  reminders" asks for notifications (and then Android's "Alarms & reminders" page when exact timing is on), saves the
  reminders on for the five prayers, and downloads the adhan in the background. Until the download ends the reminders
  use the phone's sound; then they are planned again with the adhan. "Full adhan" stays off. If notifications are
  refused, nothing is switched on and the page says where to turn them on later; "Not now" opens the app either way.

## Prayer tracker (Phase 3D-1)

- `lib/features/tracker/`: `DayKey` (a calendar day with no zone, `yyyy-MM-dd`), `PrayerLogRepository` (interface), `SqlitePrayerLogRepository`
  (data), `TrackerCubit`, `TrackerPage`. Table `prayer_log(day, prayer)` was added as migration 2 of the user database: one row per prayer marked as
  prayed, nothing else (no time, place or note); unmarking deletes the row; only the five prayers are accepted (a CHECK in the table and a guard in the code).
- "Today" is the date on the clock in the zone of the saved place (the phone's zone if there is none), so the day changes at that place's midnight;
  it is read again when the app comes back to the front. The screen shows today and the six days before it; any of them can be marked.
- A mark shows at once and is saved after it; saves run in the order of the taps; a failed save is taken back and explained.
- Reached from More ("Prayer tracker") when the prayer section is on and the user database opened. No streaks, scores, notifications or "missed" wording.
  "Delete tracker data" (with confirmation, from the ⋮ menu in the title bar) removes everything.
- The screen (redesign): a sky across the top that follows the time of day, so the tracker does not repeat the subha's look:
  `presentation/widgets/prayer_sky.dart` picks a `SkyPhase` from the prayer whose time it is now (dawn at Fajr, morning after
  sunrise, blue at Dhuhr, gold at Asr, sunset at Maghrib, a starry night at Isha; by the clock alone without a saved place) and
  paints its gradient, the sun or a crescent, stars, and a mosque's outline on the horizon. Every sky colour keeps white text
  above 4.5:1 (unit test). On the sky: a ring of five arcs (Fajr at the top, round in reading direction) that fill as prayers are
  marked and turn gold with all five, "N of 5 prayed" («صلّيت ٢ من ٥»; the earlier «المُعلَّم» read unclearly), the date in both calendars, and "Now: <prayer>" on today or "May Allah
  accept it from you" once all five are marked. It collapses into the title bar on scroll.
  Below: the week as seven cells (name, date, five dots), each a 48-point target, then one card per prayer with its picture
  and colour, its time at the saved place (from the same calculator as the prayer screen) and a round check; the whole card
  toggles, and a screen reader hears "Fajr, 5:27 AM" with a checked state. A light tick per mark, a firmer one when the fifth is
  marked (`Haptics`). The cubit adds the chosen day's times, the current prayer and the Hijri date; nothing new is stored.
- The month (below the prayers): a calendar of one month, opening on this month, with the week starting on the locale's first
  day (Saturday in Arabic). A day with all five is a filled disc, a day with some is a ring filled in proportion, today has a
  border; later days are faded and silent for screen readers, which hear "2 October, 1 of 5 prayed" per day. Arrows show
  earlier months (`TrackerCubit.showMonth`, which reads only that month from the log and never overwrites a mark of this
  week); "next" stops at this month. Only the week's days can be chosen from it (marks stay limited to the last seven days):
  choosing one scrolls back to the top. It shows what was prayed, never a total, rate or streak.
- Privacy: the tracker code imports no network, location or sharing package (a test scans it); no share card includes it.

## Tasbeeh counter (Phase 3D-2)

- `lib/features/tasbeeh/`: `TasbeehCounter` (count, optional target of 33, 99 or 100, progress per round), `TasbeehRepository`, `SqliteTasbeehRepository`
  (table `tasbeeh_counter`, a single row, migration 3), `TasbeehCubit`, `TasbeehPage`. Reached from More ("Tasbeeh counter").
- Its only words are the tasbih after the prayer (Sahih Muslim 597), shown under the number: سبحان الله, الحمد لله, الله أكبر
  thirty-three of each in turn, and with a target of 100 the hundredth is the tahleel. The text is in one file,
  `domain/subha_dhikr.dart`, copied from "Hisn al-Muslim" (al-Qahtani; after the prayer, dhikr 4) as published, with the
  joining "wa" left off each short phrase; the English is the book's English edition, shown under the Arabic in English.
  The owner asked for these words (an exception to "no new religious text"); a test fails if any other file of the feature
  has Arabic in it. Credited in "Sources and rights".
- "السبحة" / "Tasbeeh" is a full-screen counter: a tap anywhere counts (only undo and reset, small round buttons, take taps
  for themselves). The number sits in the middle inside a ring of 33 beads (shown with a target: they fill as the round goes
  on, a third of the round each for 99 and 100, and turn gold on reaching it). Emerald rises from the bottom of the screen
  with the round, a ring spreads from the finger on each count, and the number bumps slightly; with "remove animations"
  none of it moves. The target is chosen from a menu in the title bar; the rounds or "Target reached" sit in a pill below.
- The count goes up the moment a finger touches the screen (pointer down), in memory, before anything is saved, so quick taps are never merged or lost
  (tests: 100 taps in the cubit, 60 in the widget flow). Saves run in order and each writes the count as it is by then, so the last one holds the total.
  A failed save leaves the count on screen and shows a warning. Taps before the saved count has been read are ignored so they cannot be overwritten by it.
- Feedback: a light system tick per tap and a firmer one when the count lands on a multiple of the target (through the `Haptics` service; no setting). The
  colour, beads and ripple follow the count; the count itself never waits for them.
- Undo takes one off, reset (with confirmation) zeroes the count and keeps the target; screen readers hear "Count N" as a live region and can activate the circle.
- Privacy: no network, location or sharing code (tested); nothing is shared.

## Adhkar

- `lib/features/adhkar/`: `AdhkarCategory` (morning, evening, after the prayer, before sleeping, on waking), `Dhikr`,
  `AdhkarRepository` and `suggestedAdhkar` (domain); `AssetAdhkarRepository` and `parseAdhkar` (data, reads
  `assets/adhkar/adhkar.json` once through an injected `loadString`, so the data layer has no Flutter import);
  `AdhkarCubit` (in-memory progress per category and position; nothing is saved), `AdhkarPage` and `AdhkarSessionPage`.
  `AppDependencies.live` builds the repository; More offers it first.
- The words are from "Hisn al-Muslim" (al-Qahtani) as published, through two MIT datasets pinned to a commit and turned
  into the asset by `tool/build_adhkar.py`: see `docs/ADHKAR.md`. The owner asked for them (an exception to "no new
  religious text"). A test fails if any Dart file of the feature has Arabic in it: every word comes from the asset.
  The page carries the source line; "Sources and rights" credits the book and both datasets.
- The adhkar page: the ones for this time of day (`suggestedAdhkar`: by the clock alone, morning 3–12, after the prayer
  12–15, evening 15–21, sleep otherwise) on the emerald card with the category's colour glowing in its corner and one
  Start / Continue / Start again button; then every category as a tile (its own colour and icon, "x of y" and a bar, a tick
  when complete), two to a row or one at large text; then the source.
- A session is full screen like the subha: the category's colour rises from the bottom as its adhkar are finished, a bar
  per dhikr across the top, and one card per dhikr in a page view (repeat count and the source's note as tags, the words in
  the reading font, the English meaning in English, the virtue on request, the reference). The big round button counts
  (a ring fills, the number left counts down, a tick at the end, a bump and a spreading ring per count); a tap on the words
  counts too. A finished dhikr stays a moment, then the next one not yet said slides in. Finishing the category shows a
  closing card (Done, Start again). It opens on the first dhikr not yet said. Category colours only tint backgrounds,
  rings and icons; text keeps the theme's colours (contrast tested in light and dark).
- Feedback: a light tick per count, a firmer one when a dhikr is complete (`Haptics`). Screen readers hear
  "Said N of M times" as a live region on the button and can activate it.
- Privacy: no network, location or sharing code (tested).

## Favourite hadiths (Phase 3F-1)

- `lib/features/favorites/`: `FavoritesRepository` (interface), `SqliteFavoritesRepository` (table `favorites(hadith_id, added_at)`, migration 4),
  `FavoriteButton` (the bookmark in a hadith's app bar) and `FavoritesPage` (the list under More).
- **Ids only.** No text, title or grade from HadeethEnc is stored in the user's data (that would be keeping content, which the source's terms and the
  plan do not allow without permission). The list reads each title the same way as opening the hadith, so saved copies make it work offline for hadiths
  already read; if a title cannot be read the row says "Hadith N" and still opens it. The same id is the same hadith in both languages.
- Only digits are accepted as an id (anything else is refused before it reaches the database).
- **Released app unchanged:** a new flag `FeatureFlags.favorites` (on with the preview sections) and `AppDependencies.favoritesIfEnabled` decide whether
  the bookmark exists at all; the repository is provided as a nullable `RepositoryProvider<FavoritesRepository?>` and the button renders nothing when it
  is null. A test checks that a normal build shows no bookmark.
- The bookmark is one screen-reader node with a toggled state and a tooltip that says what tapping will do; a light tick accompanies it; the icon change
  is a short scale that disappears with "remove animations".

## Quran (Phase 3E)

- **Text:** `assets/quran/quran-uthmani.txt`, the Tanzil Quran Text (Uthmani, Version 1.1, CC BY 3.0), downloaded by the owner and bundled
  **unchanged**, with its copyright notice. `lib/app/quran_wiring.dart` records its size and fingerprint; `BundledQuranSource` refuses any other
  file, and `QuranText.parseTanzil` refuses any missing, repeated or out-of-order verse and any total other than 114 suras and 6236 verses. A test
  reads the real file and checks every verse byte for byte against what the app shows. To update the text, replace the file and record the new
  values (`dart run tool/quran_fingerprint.dart assets/quran/quran-uthmani.txt`).
- **Line endings:** `.gitattributes` marks the file `-text`, so Git never converts its line endings (this repository uses `core.autocrlf`, which
  would otherwise change the bytes on a Windows checkout and the app would refuse the file).
- **Basmala:** the file already starts verse 1 of every sura except al-Fatihah, where it is verse 1, and at-Tawbah, which has none, with the basmala;
  in suras 95 and 97 it has a shadda on the ba, as published. The reader adds nothing above the verses.
- **Font:** Amiri Quran 1.003 (`AppFonts.quran`, SIL OFL 1.1).
- **Screens:** list of suras (names written for owner review), reader (each verse unchanged, right to left in both interface languages, number drawn
  beside it), go to a verse, bookmarks (long press), continue reading, search (marks ignored for matching only). Positions only are stored
  (migration 5). Credit in the section and in About.
- **Printed-mushaf page fonts (QCF V2):** the 15-line layout draws each page in the King Fahd Complex's own font for that page (1421H print),
  so words are joined, stacked and stretched as the calligrapher wrote them and every line runs edge to edge. Nothing of it is bundled but the
  glyph layout `assets/quran/mushaf-qcf-v2-glyphs.txt` (which glyph draws each word, line by line). `MushafGlyphs.parse` checks it against
  `mushaf-madinah-lines.txt` line for line (same verses, same order, same line ends) and `quran_wiring.dart` records its size and fingerprint;
  if either check fails the lines load without glyphs. The fonts (604 pages and the sura-name font) come from Quran.com's CDN only when a page
  needs one, through `FileQcfFonts` (data), kept in the app's private storage (`qcf_v2/`), and used only if the bytes match
  `qcf_font_manifest.dart`; a kept file that does not match is deleted. `QcfPageFontsBuilder` (presentation) holds the page's text back
  (laid out, not drawn) for up to 0.7 s while its font, and page 1's for a basmala, load, then fades it in; only a font that takes longer
  (a first download, offline) or cannot be had gives way to the bundled KFGQPC Hafs font, so one screen never mixes the two scripts. It
  fetches two pages either side ahead. `warmMushafFonts` starts the sura-name and page 1 fonts as the app opens (`main.dart`), and the
  last-read page and its neighbours once the Quran section knows it (`QuranPage`). The fonts total about 209 MB, so nothing else is
  fetched ahead. At a reading size other than the default, `MushafFlowPage` runs the 15-line page's words on as a right-to-left paragraph
  in the same page font (sura names and the basmala on their own lines), instead of the bundled font. The basmala is
  drawn with al-Fatihah's first verse in page 1's font. Glyphs are private-use characters, so screen readers are given the words' Unicode text,
  and they are drawn with `QcfGlyphs` (a `RichText`, never bold: a synthesised bold strokes the overlapping outlines and leaves them hollow).
  Rebuild with `dart run tool/build_mushaf_glyphs.dart <cache-dir>`, then record the glyph file's new size and fingerprint.
- **Sura header:** `MushafSuraHeader` paints a jewelled gold band (double frame with beads, a lobed cartouche with trefoil finials, a guilloche
  vine with flowers on each side ending in an eight-pointed rosette), theme-coloured, no artwork files. The name is the sura-name font's glyph
  (U+E000 plus the sura's number read as hexadecimal) once loaded, else the name in KFGQPC Hafs.

### Other readings (Warsh and Qalun)

Behind `quranRiwayat`, off in `store` until a scholar has reviewed them. `RiwayaText` (`assets/quran/quran-warsh.txt`, `quran-qalun.txt`,
read by `BundledRiwayaSource` only when first chosen, with a recorded size and fingerprint) holds the King Fahd Complex's words unchanged,
one line per verse of the **Hafs count**: bookmarks, the khatma, pages, tafsir and translations keep one numbering, and only what is drawn
changes. `#n` in a line is where the reading's own verse n ends (Madani count, 6214); one of its verses can cover two places (2:1-2) and a
place can hold two (1:7). Each text is drawn only in its own font (`TextStyle.forRiwaya`), as a paragraph per page: the 15-line print is Hafs.
The qira'at comparison is of Hafs, so the reader does not offer it in another reading. A verse is shared by the reading's own count
(`RiwayaText.ownVerses`), in its font and with its name on the card; the whole mushaf page is of Hafs only. Lists outside the reader
(bookmarks, search, continue reading) show the numbers and words of the reading in use (`RiwayaInUse`). Rebuild with `tool/build_riwayat.py`.

Each reading has its own reciters (`SuraRecitation.riwaya`), and the settings keep the one chosen in each. Their recordings are timed, kept
and played by the **reading's own verse numbers** (`RecitationSizes.versesBy`, not `versesIn`): `QuranAudioCubit` and `PlayingVerse` carry
those, `RiwayaText.numberOf` gives the one for a place, `placeOf` the place it begins at, and `RiwayaPart.ofVerse` which words to mark.

The words that differ from Hafs are in colour (`RiwayaWords`, `WordDifference`): red for another word or form, blue for the same word said
another way. They come from `assets/quran/differences-*.txt`, built by comparing the bundled texts word by word (`tool/build_riwaya_differences.py`),
and **no scholar has reviewed them yet**. What the print does not show (madd lengths, the light ra) is not found, and the app says so. A tap opens the
word beside Hafs (`showWordDifference`); `WordCompareCubit` plays both in one voice, al-Husary's (`SuraRecitations.sameVoice`), cut from his recordings
(`Mp3Layout.words`: the word as recorded, with 0.16 s before it coming in and 0.24 s after it dying away; a word
that begins with a joined alif is heard and shown with the one before)
by MP3Quran.net's word timings. The colours are told once (`quranRiwayaTipSeen`) and put off in the riwaya sheet (`quranRiwayaColours`).

### Recitations on the device

`RecitationDownloadsCubit` (built once, by `MyApp`, where `quranAudio` is on) downloads suras one after another while the app is
open, four verses at a time, and remembers what is left (`PrefsRecitationDownloadsStore`). `FileRecitationLibrary` keeps a file for
each verse in `recitations/<reciter>/`, in a folder the device leaves out of its backups (`hadeeths/device` channel); the file's
name carries the fingerprint of the address it came from. `QuranAudioCubit` plays a kept verse from its file, and keeps the ones
listened to when the user turned that on.

- Quran Foundation's [developer terms](https://api-docs.quran.foundation/legal/developer-terms/) allow recordings to be kept when
  the user asks for it, in private storage only, with credit, and kept current: once a week what is kept is compared with the source.
  Other content is kept for a week at most (`contentPolicy`).
- Without the "Download over mobile data" switch, a metered connection makes it wait.
- The proxy's `recitations/:id/chapter/:sura` route lists 50 verses in one request (deployed 2026-12-26): about 200 requests for a
  mushaf instead of 6,236, against the Worker's free 100,000 a day.
- Over 200 more reciters (`SuraRecitations`) come from [MP3Quran.net](https://docs.mp3quran.net), which the app asks directly: it needs
  no key, and its [privacy page](https://www.mp3quran.net/eng/privacy) lets any developer use what it has. They are recorded a sura at a
  time. The source says when each verse starts and ends; the address of a
  verse is then the file's with `#t=<from>-<to>` in milliseconds (`AudioPiece`), and `FileRecitationLibrary` asks the server for that
  part only (`Mp3Layout`, one bitrate throughout) and keeps or borrows it as a file of its own. So playing, downloading and deleting work
  as for the others. The list is part of the app (`sura_recitation_list.dart`), by reading. Each recording's times were
  compared with the sound on 2026-12-26, and what did not pass is left out: do the same before adding a reciter.
- The files are the 64 kbit/s ones (`<code>/<sura>-64k.mp3`): the originals are often of many bitrates, which cannot be cut.
- "Delete all my data" removes the files, the queue and the choices.

## Share as image (Phase 3G-1)

- With the `shareCards` flag on (preview sections), a hadith's share button asks "Share as text" or "Share as image"; the released app still shares
  text straight away (a test checks it).
- `ShareCardPage` lays the hadith out on 360 x 450 cards (saved as 1080 x 1350 PNGs), always in the light palette and without the phone's text
  scaling. Each card has the app's name, a piece of the hadith, and the HadeethEnc credit; the grade and narrator are on the last card; cards are
  numbered when there is more than one.
- `splitIntoPages` breaks the text only at spaces and never changes it: the pieces joined with single spaces equal the original with its spaces
  collapsed (tested); a word longer than a card gets a card of its own, uncut.
- `ImageSharer` (core) writes the PNGs to the app's temporary folder and opens the system share sheet; nothing is uploaded by the app. Every card is
  built (not only those on screen) so each one can be captured; the share button stays at the bottom of the screen.

## Verse videos

`features/verse_video` films verses with their recitation, on the phone, behind `verseVideos` (off in
`store()` until the owner has tried it on a real phone). The studio, the styles, the encoder and how to
add a style: [VERSE_VIDEO.md](VERSE_VIDEO.md).

## Salawat reminders and quiet hours (Phase 3 step 2)

- Settings live in `ReminderSettings` (saved under `reminders` with the prayer preferences, so Delete-all already clears them):
  `salawat` (`SalawatSettings`) and `quietEnabled`, `quietStartMinute`, `quietEndMinute`, `quietForPrayers`.
- One scheduling path: `ReminderCoordinator` plans prayer reminders (place zone) and salawat reminders (`DeviceTimeZone`) together.
  Salawat has a lower priority than prayers, so the 60-item cap can never push a prayer reminder out. It is planned two days ahead.
- Quiet hours are read on the phone's clock (`NotificationPlanner.quietZone`). They drop salawat reminders and never prayer
  reminders. With `quietForPrayers` on, a prayer reminder in quiet hours is delivered with `NotificationSound.silent` and no
  vibration. `ReminderStatus.heldBackByQuietHours` is shown on the Quiet hours page.
- The salawat text is the owner-approved Arabic, in `presentation/salawat_wording.dart`, and a test pins it.

## Daily hadith (Phase 3 step 3)

- Feature `lib/features/daily_hadith/`: `DailyHadithStore` (interface) with `PrefsDailyHadithStore` (shared preferences, key
  `daily_hadith_v1`), pure rules in `daily_selection.dart`, `DailyHadithService` (uses the categories and hadiths repositories, so
  the saved-copy cache applies), `DailyHadithCubit` and `DailyHadithSection` on the home screen.
- Behind `FeatureFlags.dailyHadith`. `AppDependencies.dailyHadithIfEnabled` and `dailyHadithServiceIfEnabled` are provided as
  nullable repositories; screens do nothing when they are null.
- `HadithListPage` records the category it opens. The pick is saved per day and language, so the hadith does not change during the
  day. Shown hadiths are avoided for 60 days. `UserDataEraser` clears the store.
- Stored in shared preferences rather than the user database, to avoid a schema clash with the Quran migration (PR #8). It can move
  to a migration after both are merged, if wanted.

## Android home-screen widget (Phase 3 step 4)

- Dart writes, Kotlin shows: `buildWidgetSnapshot` (lib/app) produces plain lines (header, heading, "then" label, then
  `millis\tname\ttime` for seven days). `WidgetUpdatingReminderService` wraps the reminder service, so every reconcile refreshes it
  and `cancelAll` (Delete-all) clears it. `HomeWidgetBridge` (core/platform) is the `hadeeths/home_widget` channel; it exists only on
  Android with the prayer section on.
- `NextPrayerWidget` (android/.../widget) parses with pure Kotlin (`WidgetSnapshot.kt`, unit-tested on the JVM), shows the next time
  and the one after it, and schedules its own redraw at the next prayer time: exact when the user allowed exact alarms, otherwise
  inexact. It also redraws after boot, time and time-zone changes, and app updates. The receiver is disabled in the manifest and
  switched on by `MainActivity.setWidgetEnabled` when the prayer section is on.
- No live countdown on the widget (see `docs/PHASE3_CHECKLIST.md`, step 4). No location data reaches the widget.
- A tap opens `MainActivity` with `hadeeths.route=prayer`; Flutter reads it with `takeLaunchRoute` (cold start) or receives `openRoute`
  (running), and `AppShell.requests` shows the Prayer section.
- **Links**: `sakina://ramadan` opens the Ramadan preparation and `sakina://khatma` the khatma being read, or the sheet to start one
  (for App Store events). They travel the same way as a widget's tap, passed whole, and `_requestsFrom` in `app.dart` is the list of
  those that are answered; any other opens the app and nothing else. Flutter's own deep linking is off on both platforms.

## Tips for new features

`lib/features/tips` introduces a feature where it is: the screen is blurred, the feature stays lit, and a note says what it does. To add one: a value in `Tip` (its `id` is saved, never change it), its words in `_Note`, and a `TipTarget` round the widget, on a screen that has a `TipHost`. Every section's first page and the reader have one. A tip is shown once, when its screen is in front and at rest, and a feature that is switched off has no target, so its tip waits. `AppDependencies.tips` is null in tests unless given, which shows none. "Delete all my data" forgets them.
