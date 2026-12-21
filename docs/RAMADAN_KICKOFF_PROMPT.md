# Kickoff prompt for Release A (paste into Claude Code on the local machine)

Before pasting: `git fetch origin && git checkout claude/trusting-carson-izpjus && git pull`

---

You are working on the Flutter app "سكينة" (Sakina) in this repo. Reply to me in Egyptian Arabic; keep code, commits and docs in English.

## Read first (in this order)
1. docs/RAMADAN_IMPLEMENTATION_PLAN.md — the approved detailed plan (work packages 0–16, data model, tests, risks).
2. PROGRESS.md — owner rules. They apply here, including: no new dependency or font file, no change to religious text, extend "Delete all my data" (lib/app/user_data_eraser.dart) for every new stored datum, and follow its commit/push rules (e.g. no co-author trailer). Note: PRs #8 and #10 are already merged into master and this branch contains them, so PROGRESS.md is stale on that point.
3. Mockups to match visually: marketing/mockups/ramadan/out/premium_overview.png (look and feel) and prep_overview.png (the Release A screens), plus prep_1.png … prep_12.png, prep_imsakiya_share.png.
4. lib/core/design_system/tokens.dart, lib/core/database/schema.dart (currently schema version 5), lib/app/feature_flags.dart, lib/app/app_dependencies.dart.

## Task: Release A of the plan, in this order
- WP 0 Groundwork: new flags `khatma`, `ramadanMode`, `ramadanPrep` in FeatureFlags (off by default; on in `FeatureFlags.all`; decide per release for `.store`), a Ramadan date helper (1 Ramadan 1448 from hijri_core + HijriSettings.adjustmentDays) with unit tests, l10n scaffolding (AR + EN).
- WP 9 Qada counter: migration 6 (qada, qada_log as in section 3 of the plan), repository, cubit, screen (prep_5.png / prep_6.png), optional reminder (off by default), eraser + tests.
- WP 8 Imsakiya: full-month offline table from the existing prayer-times calculator, today row highlighted, share as a 1080x1350 image (prep_7.png, prep_imsakiya_share.png).
- WP 10 Ramadan bag: migration for bag_habit and bag_log, habit picker and daily check-offs, vector bag art via flutter_svg (prep_3.png, prep_4.png).
- WP 14 Preparation hub screen (prep_1.png), and the entry card on Home (prep_2.png).
Do these one work package at a time; each one gets its own commit(s).

## Decisions already made
- No accounts, no server, no new data collection. Data stays on the device.
- Countdowns and the imsakiya table use Latin digits 0-9 (the Arabic-Indic zero renders as a dot in Cairo); other text keeps the app's existing digit setting.
- Every feature is behind its flag; religious wording (any dua, hadith, ruling, "reward") must not be invented. Use only neutral UI text from the mockups; the qada advice line is a placeholder pending my review.
- Everything is optional and simple: one or two taps for any daily action, sensible defaults, reminders off by default.

## Quality gates before every commit
```
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test --coverage
dart run tool/check_coverage.dart 80
bash tool/check_release_config.sh
```
Add tests for each new calculation, migration (upgrade from every earlier version keeps data), cubit, eraser, and new screen (Arabic + English, light + dark, 200% text).

## Process
- Work on branch claude/trusting-carson-izpjus. Commit after each work package. Do not push, open a PR or merge until I say so.
- After each work package, tell me: what was built, files touched, test results, what was not run on a device, and any decision you need from me.
- If something in the plan conflicts with the real code, stop and tell me instead of guessing.
- Do not start Release B (khatma, reader, audio) or Release C yet. Release C includes WP 16 (Ramadan atmosphere: animated lanterns and glow, switched on 10 days before Ramadan); read it in the plan so Release A leaves room for it (for example, put the Ramadan date helper where WP 16 can reuse it), but build nothing of it now.

## Model guidance (for the person running this)
- Opus 5.5 for WP 0 and WP 9 (first migration, eraser pattern, date helper): they set the pattern for everything after.
- Sonnet 5.5 is fine for WP 8, 10, 14 once that pattern is established (screens, tests, l10n).

Start with WP 0 and show me your short implementation plan for it before writing code.
