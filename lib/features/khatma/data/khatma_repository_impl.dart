import 'dart:math';

import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/domain/khatma_repository.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:sqlite3/sqlite3.dart';

/// The khatmas in the user's own database (tables `khatma` and `khatma_page`).
class SqliteKhatmaRepository implements KhatmaRepository {
  SqliteKhatmaRepository(this._db, {this.clock = const SystemClock()});

  final Database _db;
  final Clock clock;
  final _random = Random.secure();

  @override
  Future<List<Khatma>> load() async {
    final pages = <String, Map<int, DayKey?>>{};
    for (final r in _db.select(
      'SELECT khatma_id, page, read_day FROM khatma_page',
    )) {
      (pages[r['khatma_id'] as String] ??= {})[r['page'] as int] = _day(
        r['read_day'],
      );
    }
    return [
      for (final r in _db.select(
        'SELECT * FROM khatma ORDER BY is_active DESC, '
        'completed_day IS NOT NULL, completed_day DESC, start_day, created_at, '
        'rowid',
      ))
        Khatma(
          id: r['id'] as String,
          name: r['name'] as String?,
          template: KhatmaTemplate.fromId(r['template'] as String),
          startDay: DayKey.parse(r['start_day'] as String),
          endDay: DayKey.parse(r['end_day'] as String),
          byPrayer: r['by_prayer'] == 1,
          isActive: r['is_active'] == 1,
          completedDay: _day(r['completed_day']),
          adjustedDay: _day(r['adjusted_day']),
          pages: pages[r['id']] ?? const {},
        ),
    ];
  }

  @override
  Future<void> create(List<KhatmaDraft> drafts, DayKey today) async =>
      _transaction(() {
        final open =
            _db
                    .select(
                      'SELECT COUNT(*) AS n FROM khatma '
                      'WHERE completed_day IS NULL',
                    )
                    .first['n']
                as int;
        if (open + drafts.length > Khatma.maxOpen) throw const TooManyKhatmas();
        String? first;
        for (final draft in drafts) {
          final id = _newId();
          first ??= id;
          _db.execute(
            'INSERT INTO khatma (id, name, template, start_day, end_day, '
            'by_prayer, is_active, created_at, updated_at) '
            'VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?)',
            [
              id,
              draft.name,
              draft.template.id,
              draft.startDay.id,
              draft.endDay.id,
              draft.byPrayer ? 1 : 0,
              _now,
              _now,
            ],
          );
          for (var page = 1; page < draft.startPage; page++) {
            _db.execute(
              'INSERT INTO khatma_page (khatma_id, page) VALUES (?, ?)',
              [id, page],
            );
          }
        }
        if (first != null &&
            (!_hasActive || !drafts.first.startDay.isAfter(today))) {
          _activate(first);
        }
      });

  @override
  Future<void> activate(String id) async => _transaction(() => _activate(id));

  @override
  Future<void> rename(String id, String? name) async => _db.execute(
    'UPDATE khatma SET name = ?, updated_at = ? WHERE id = ?',
    [KhatmaDraft.cleanName(name), _now, id],
  );

  @override
  Future<void> reschedule(String id, DayKey endDay, DayKey today) async =>
      _db.execute(
        'UPDATE khatma SET end_day = max(start_day, ?), adjusted_day = ?, '
        'updated_at = ? WHERE id = ?',
        [endDay.id, today.id, _now, id],
      );

  @override
  Future<void> markRead(String id, int page, DayKey today) async =>
      _transaction(() {
        _db.execute(
          'INSERT OR IGNORE INTO khatma_page (khatma_id, page, read_day) '
          'SELECT id, ?, ? FROM khatma WHERE id = ?',
          [_checked(page), today.id, id],
        );
        _settle(id, today);
      });

  @override
  Future<void> reached(String id, int page, DayKey today) async =>
      _transaction(() {
        _db.execute(
          'DELETE FROM khatma_page WHERE khatma_id = ? AND page > ?',
          [id, _checked(page)],
        );
        for (var p = 1; p <= page; p++) {
          _db.execute(
            'INSERT OR IGNORE INTO khatma_page (khatma_id, page, read_day) '
            'SELECT id, ?, ? FROM khatma WHERE id = ?',
            [p, today.id, id],
          );
        }
        _settle(id, today);
      });

  @override
  Future<void> delete(String id) async => _transaction(() {
    _db
      ..execute('DELETE FROM khatma_page WHERE khatma_id = ?', [id])
      ..execute('DELETE FROM khatma WHERE id = ?', [id]);
    _activateNext();
  });

  /// Completes the khatma once every page is read, and reopens it if one no longer is.
  void _settle(String id, DayKey today) {
    final read =
        _db.select(
              'SELECT COUNT(*) AS n FROM khatma_page WHERE khatma_id = ?',
              [id],
            ).first['n']
            as int;
    if (read == KhatmaProgress.total) {
      _db.execute(
        'UPDATE khatma SET completed_day = COALESCE(completed_day, ?), '
        'is_active = 0, updated_at = ? WHERE id = ?',
        [today.id, _now, id],
      );
    } else {
      _db.execute(
        'UPDATE khatma SET completed_day = NULL, updated_at = ? WHERE id = ?',
        [_now, id],
      );
    }
    _activateNext();
  }

  /// With none active, the unfinished khatma that starts first takes its place.
  void _activateNext() {
    if (_hasActive) return;
    final next = _db.select(
      'SELECT id FROM khatma WHERE completed_day IS NULL '
      'ORDER BY start_day, created_at, rowid LIMIT 1',
    );
    if (next.isNotEmpty) _activate(next.first['id'] as String);
  }

  void _activate(String id) {
    final open = _db.select(
      'SELECT 1 FROM khatma WHERE id = ? AND completed_day IS NULL',
      [id],
    );
    if (open.isEmpty) return;
    _db
      ..execute('UPDATE khatma SET is_active = 0 WHERE is_active = 1')
      ..execute('UPDATE khatma SET is_active = 1 WHERE id = ?', [id]);
  }

  bool get _hasActive =>
      _db.select('SELECT 1 FROM khatma WHERE is_active = 1').isNotEmpty;

  int get _now => clock.now().millisecondsSinceEpoch;

  String _newId() => [
    for (var i = 0; i < 16; i++)
      _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();

  static int _checked(int page) =>
      RangeError.checkValueInInterval(page, 1, KhatmaProgress.total, 'page');

  static DayKey? _day(Object? id) => id == null ? null : DayKey.parse('$id');

  void _transaction(void Function() change) {
    _db.execute('BEGIN');
    try {
      change();
      _db.execute('COMMIT');
    } on Object {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }
}
