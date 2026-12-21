import 'package:mynewapp/core/database/migration.dart';

/// Every released version of the user-data schema, oldest first.
///
/// Feature tables are added by the feature that needs them (favourites, tracker,
/// bookmarks, reminder plan, downloads), each as a new numbered migration.
final List<Migration> userDatabaseMigrations = [
  Migration(1, 'key-value metadata', (db) {
    db.execute('''
CREATE TABLE app_meta (
  key TEXT NOT NULL PRIMARY KEY,
  value TEXT NOT NULL
) WITHOUT ROWID''');
  }),
  Migration(2, 'prayer log', (db) {
    // One row per prayer marked as prayed on a calendar day (yyyy-MM-dd). Nothing else is
    // kept: no time, no place. Unmarking deletes the row.
    db.execute('''
CREATE TABLE prayer_log (
  day TEXT NOT NULL,
  prayer TEXT NOT NULL CHECK (prayer IN ('fajr', 'dhuhr', 'asr', 'maghrib', 'isha')),
  PRIMARY KEY (day, prayer)
) WITHOUT ROWID''');
  }),
  Migration(3, 'tasbeeh counter', (db) {
    // A single row: the count the user has reached and the target they chose (none if null).
    db.execute('''
CREATE TABLE tasbeeh_counter (
  id INTEGER NOT NULL PRIMARY KEY CHECK (id = 1),
  count INTEGER NOT NULL CHECK (count >= 0),
  target INTEGER CHECK (target IS NULL OR target IN (33, 99, 100))
) WITHOUT ROWID''');
  }),
  Migration(4, 'favourite hadiths', (db) {
    // Ids only (no text from the source), with when they were added, for the order of the list.
    db.execute('''
CREATE TABLE favorites (
  hadith_id TEXT NOT NULL PRIMARY KEY,
  added_at INTEGER NOT NULL
) WITHOUT ROWID''');
  }),
  Migration(5, 'quran reading places', (db) {
    // Positions only (sura and verse), never Quran text.
    db.execute('''
CREATE TABLE quran_last_read (
  id INTEGER NOT NULL PRIMARY KEY CHECK (id = 1),
  sura INTEGER NOT NULL CHECK (sura BETWEEN 1 AND 114),
  verse INTEGER NOT NULL CHECK (verse BETWEEN 1 AND 286),
  updated_at INTEGER NOT NULL
) WITHOUT ROWID''');
    db.execute('''
CREATE TABLE quran_bookmarks (
  sura INTEGER NOT NULL CHECK (sura BETWEEN 1 AND 114),
  verse INTEGER NOT NULL CHECK (verse BETWEEN 1 AND 286),
  added_at INTEGER NOT NULL,
  PRIMARY KEY (sura, verse)
) WITHOUT ROWID''');
  }),
  Migration(6, 'make-up fasts (qada)', (db) {
    // How many days are still owed (a single row) and one row per calendar day (yyyy-MM-dd) on
    // which a make-up fast was logged. Counts and dates only; nothing else is kept.
    db.execute('''
CREATE TABLE qada (
  id INTEGER NOT NULL PRIMARY KEY CHECK (id = 1),
  owed INTEGER NOT NULL CHECK (owed >= 0),
  updated_at INTEGER NOT NULL
) WITHOUT ROWID''');
    db.execute('''
CREATE TABLE qada_log (
  day TEXT NOT NULL PRIMARY KEY,
  delta INTEGER NOT NULL
) WITHOUT ROWID''');
  }),
  Migration(7, 'Ramadan bag', (db) {
    // Which of the three habits the user put in the bag (one row each, enabled or not) and one
    // row per habit ticked on a calendar day (yyyy-MM-dd). The prayer habit is not ticked by
    // hand: it follows the prayer log. Nothing else is kept.
    db.execute('''
CREATE TABLE bag_habit (
  habit TEXT NOT NULL PRIMARY KEY CHECK (habit IN ('wird', 'prayer_on_time', 'adhkar')),
  enabled INTEGER NOT NULL CHECK (enabled IN (0, 1)),
  updated_at INTEGER NOT NULL
) WITHOUT ROWID''');
    db.execute('''
CREATE TABLE bag_log (
  day TEXT NOT NULL,
  habit TEXT NOT NULL CHECK (habit IN ('wird', 'prayer_on_time', 'adhkar')),
  PRIMARY KEY (day, habit)
) WITHOUT ROWID''');
  }),
];
