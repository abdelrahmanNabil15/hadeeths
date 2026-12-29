import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:sqlite3/sqlite3.dart';

/// The counter in the user's own database (tables `qada` and `qada_log`).
class SqliteQadaRepository implements QadaRepository {
  SqliteQadaRepository(this._db, {this.clock = const SystemClock()});

  final Database _db;
  final Clock clock;

  /// How many logged days [load] returns.
  static const recentLimit = 5;

  int get _now => clock.now().millisecondsSinceEpoch;

  @override
  Future<QadaSnapshot?> load() async {
    final rows = _db.select('SELECT owed FROM qada WHERE id = 1');
    if (rows.isEmpty) return null;
    final done = _done();
    final recent = _db.select(
      'SELECT day FROM qada_log ORDER BY day DESC LIMIT ?',
      [recentLimit],
    );
    return QadaSnapshot(
      owed: rows.first['owed'] as int,
      done: done,
      recent: [for (final r in recent) DayKey.parse(r['day'] as String)],
    );
  }

  @override
  Future<void> setTotal(int total) async {
    RangeError.checkValueInInterval(total, 0, QadaSnapshot.maxTotal, 'total');
    _transaction(() {
      final owed = (total - _done()).clamp(0, QadaSnapshot.maxTotal);
      _writeOwed(owed);
    });
  }

  @override
  Future<bool> markFasted(DayKey day) async {
    var changed = false;
    _transaction(() {
      final owed = _owed();
      final logged = _db.select('SELECT 1 FROM qada_log WHERE day = ?', [
        day.id,
      ]);
      if (owed == null || owed <= 0 || logged.isNotEmpty) return;
      _db.execute('INSERT INTO qada_log (day, delta) VALUES (?, 1)', [day.id]);
      _writeOwed(owed - 1);
      changed = true;
    });
    return changed;
  }

  @override
  Future<DayKey?> undoLast() async {
    DayKey? undone;
    _transaction(() {
      final rows = _db.select(
        'SELECT day, delta FROM qada_log ORDER BY day DESC LIMIT 1',
      );
      if (rows.isEmpty) return;
      final day = rows.first['day'] as String;
      _db.execute('DELETE FROM qada_log WHERE day = ?', [day]);
      _writeOwed((_owed() ?? 0) + (rows.first['delta'] as int));
      undone = DayKey.parse(day);
    });
    return undone;
  }

  /// Days made up so far: the sum of what the log holds.
  int _done() =>
      _db.select('SELECT COALESCE(SUM(delta), 0) AS n FROM qada_log').first['n']
          as int;

  int? _owed() {
    final rows = _db.select('SELECT owed FROM qada WHERE id = 1');
    return rows.isEmpty ? null : rows.first['owed'] as int;
  }

  void _writeOwed(int owed) {
    _db.execute(
      'INSERT INTO qada (id, owed, updated_at) VALUES (1, ?, ?) '
      'ON CONFLICT(id) DO UPDATE SET owed = excluded.owed, '
      'updated_at = excluded.updated_at',
      [owed, _now],
    );
  }

  void _transaction(void Function() body) {
    _db.execute('BEGIN');
    try {
      body();
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }
}
