# Release guide

Nothing here publishes to a store. Uploading to Google Play or App Store Connect is always a manual step by someone
who owns the account.

## Identity

| Platform | Identifier | Status |
|---|---|---|
| Android | `com.hadeeths.eg` (the existing Google Play listing) | confirmed by the owner |
| iOS | `com.hadeeths.eg` (Apple team `3AGYF7ULA8`, Abdelrahman Nabil) | registered with Apple; signed IPA built, not uploaded yet |

Debug builds install as `com.hadeeths.eg.debug`, so they never replace or clash with the release app.

## Versioning

`pubspec.yaml` has `version: x.y.z+N`. `x.y.z` is the version name; `N` becomes Android's `versionCode` and iOS's build
number. **`N` must be higher than the one already published.** The published value is not recorded in this repository;
check Play Console > App bundle explorer before the first release from this codebase, then set `N` above it.

## Local release build (Android)

```bash
flutter pub get
flutter analyze && flutter test
flutter build appbundle --release   # Play uploads
flutter build apk --release         # sideloading/testing
```

Without `android/key.properties` the artifact is left **unsigned** (the build never falls back to the debug key). To
sign, create `android/key.properties` (git-ignored) pointing at the upload keystore:

```properties
storeFile=C:/secure/path/upload-keystore.jks
storePassword=...
keyAlias=...
keyPassword=...
```

The listing already exists, so updates must be signed with the original upload key (or the key registered with Play App
Signing). Keep the keystore and passwords outside the repository and back them up; losing the key blocks future updates.

## Local release build (iOS)

```bash
flutter build ipa --release
```

iOS and Android release builds turn every section on by themselves (`FeatureFlags.store()`), except the qira'at comparison:
its proxy route answered 502 in production on 2026-12-09. Debug builds keep sections off unless
`--dart-define=HADEETHS_PREVIEW_SECTIONS=true` is given. (Android release builds were changed to match iOS on 2026-12-14
at the owner's request.)

### iOS home-screen widgets (once, before the first signed build that has them)

The widgets are a second target, `SakinaWidget` (`com.hadeeths.eg.widget`), which reads what the app writes through the app
group `group.com.hadeeths.eg`. Both need that group, so a signed build fails until it exists:

1. Open `ios/Runner.xcworkspace` in Xcode, signed in to team `3AGYF7ULA8`.
2. For the `Runner` target and then for `SakinaWidget`: Signing & Capabilities, App Groups, tick `group.com.hadeeths.eg`
   (press + to create it the first time). Xcode registers the new bundle ID and updates both profiles.
3. Run on an iPhone, set a place in the app, and add the widget from the home screen.

iOS lists every widget in the bundle whatever `FeatureFlags` say. The prayer widget is therefore in every release. The khatma
widget is compiled into Debug and Profile only; when `khatma` goes on in `FeatureFlags.store()`, add
`SWIFT_ACTIVE_COMPILATION_CONDITIONS = KHATMA_WIDGET` to the Release configuration of `SakinaWidget`.

## CI

`.github/workflows/ci.yml` runs on every pull request and branch push:

1. `flutter pub get`, then `flutter gen-l10n` and a `git diff --exit-code lib/l10n` freshness check
2. `dart format --set-exit-if-changed .`
3. `flutter analyze` (strict casts/inference/raw types plus extra lints)
4. `flutter test --coverage`, then `dart run tool/check_coverage.dart 80` (line coverage of domain, data, state and core
   logic must stay at or above 80%)
5. `tool/check_release_config.sh` (no debug-key release signing, `INTERNET` declared, no keystore or `key.properties`
   committed)
6. debug and unsigned release APK builds; a separate macOS job builds iOS without code signing

Pull requests need no secrets.

`.github/workflows/release.yml` (manual) builds a signed `.aab` and stores it as a workflow artifact. Add these secrets,
preferably to an environment named `production` with required reviewers: `ANDROID_KEYSTORE_BASE64`,
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. They are written to a temporary
`key.properties` that is removed at the end of the job and are never echoed.

> Status: these workflows were validated as YAML and every step that can run on a developer machine was run locally,
> but they have **not** been executed on GitHub yet. Watch the first run and fix anything runner-specific.

## Pre-release checklist

- [ ] `versionCode` is higher than the published one
- [ ] CI green on the release branch
- [ ] Android: installed the release APK on a real device; categories load, a hadith opens, share works
- [ ] Both languages and both themes checked (Settings > Language / Appearance)
- [ ] No stock imagery is bundled (guarded by `test/architecture_test.dart`; the Rawpixel backdrop was removed)
- [ ] HadeethEnc terms still say what the audit recorded; credit line is visible on every hadith
- [ ] Location (prayer times): declare it in Google Play's Data safety form (approximate and precise location, used on the device only, not
  collected or shared) and in Apple's privacy answers; keep the privacy text on the About page in step; the Prayer section flag
  stays off until the owner approves the release
- [ ] Offline reading was shipped **without** HadeethEnc's written permission (owner's decision): re-read their terms before release and keep the Settings switch and clear button
- [ ] Reminders: `POST_NOTIFICATIONS` and `SCHEDULE_EXACT_ALARM` are in the manifest; confirm Google Play accepts the exact-alarm permission (declaration form) or remove it, and note that without it reminders can be an hour late; reboot, timezone change and an actual reminder arriving were not run on a device yet; wording needs owner review
- [ ] iOS only: bundle ID confirmed, signing set up in Xcode, privacy strings reviewed
- [ ] Play Console data-safety answers match the app (no data collected; network use only)

## Phase 3 release checklist (before switching on any section)

The released app today is the hadith reader only: every Phase 3 section (prayer times, Qibla, reminders, tracker, counter, favourites) is behind
`HADEETHS_PREVIEW_SECTIONS` and absent from a normal build. Before turning any of them on in a release:

**Owner decisions still open**
- [ ] Wording reviewed: reminders (sunrise and test texts), tracker, tasbeeh counter, favourites, "Delete all my data", About additions.
- [ ] Google Play: exact-alarm declaration for `SCHEDULE_EXACT_ALARM` checked against the current policy (or the permission removed).
- [ ] Adhan audio: none bundled; only add a recording with a verified licence.
- [ ] Salawat reminders: owner-approved Arabic text (not built yet).
- [ ] World Magnetic Model: licence statement confirmed (credited in About when sections are on); Arabic city names reviewed; Jerusalem and Gaza handling.
- [ ] Egyptian General Authority of Survey official timetable obtained for validation (only press reports used so far).

**Store forms**
- [ ] Play Data safety: location (approximate and precise) used on the device only, not collected or shared; no other data collected. Tracker,
  counter, favourites and reminders are stored on the device only.
- [ ] Apple privacy answers: no data collected, no tracking. `ios/Runner/PrivacyInfo.xcprivacy` declares no tracking, no collected data, and the
  file-timestamp (C617.1, the saved-copies cache) and UserDefaults (CA92.1) API reasons; CI checks the file is in the built app.

**Permissions in the release APK** (checked with `aapt dump permissions`): INTERNET, ACCESS_COARSE_LOCATION, ACCESS_FINE_LOCATION,
RECEIVE_BOOT_COMPLETED, VIBRATE, POST_NOTIFICATIONS, SCHEDULE_EXACT_ALARM. iOS: location and motion usage strings in `Info.plist`.

**User data**
- [ ] User database migrations: every upgrade path from version 0 to the latest keeps its data (`test/core/database/upgrade_paths_test.dart`).
- [ ] "Delete all my data" (Settings, shown with the sections on): cancels reminders, forgets the place and prayer choices, empties the tracker,
  counter and favourites, removes saved copies, resets settings, and restarts the app on its first page (`test/app/delete_all_flow_test.dart`).

**Device checks still NOT RUN** (do them on a real phone and an iPhone before release)
- [ ] Reminders: one arriving at its time with and without exact timing; after a reboot; after a time-zone change.
- [ ] Compass accuracy away from magnets; the alignment vibration.
- [ ] TalkBack and VoiceOver passes on every new screen; predictive back and edge-to-edge insets.
- [ ] iOS: every screen once, notifications, location prompt, the platform slide and swipe-back.
- [ ] Profile-mode frame timing on a named device for the compass, the counter and page transitions.
