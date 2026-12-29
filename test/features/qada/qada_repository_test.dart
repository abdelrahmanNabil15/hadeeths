import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/features/qada/data/qada_repository_impl.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

import '../../support/time_support.dart';

void main() {
  late UserDatabase database;
  late SqliteQadaRepository repository;

  setUp(() {
    database = UserDatabase.inMemory();
    repository = SqliteQadaRepository(
      database.db,
      clock: FakeClock(DateTime.utc(2026, 12, 21)),
    );
  });
  tearDown(() => database.close());

  final d1 = DayKey(2026, 12, 21);
  final d2 = DayKey(2026, 12, 22);

  test('nothing is stored until the user enters a number', () async {
    expect(await repository.load(), isNull);
  });

  test('setTotal stores what is owed', () async {
    await repository.setTotal(7);
    final s = (await repository.load())!;
    expect((s.owed, s.done, s.total), (7, 0, 7));
    expect(s.recent, isEmpty);
  });

  test('setTotal(0) records that nothing is owed', () async {
    await repository.setTotal(0);
    final s = (await repository.load())!;
    expect(s.hasPlan, isFalse);
  });

  test('marking a day takes one off and remembers the day', () async {
    await repository.setTotal(3);
    expect(await repository.markFasted(d1), isTrue);
    final s = (await repository.load())!;
    expect((s.owed, s.done, s.total), (2, 1, 3));
    expect(s.recent, [d1]);
  });

  test('a day can only be logged once', () async {
    await repository.setTotal(3);
    expect(await repository.markFasted(d1), isTrue);
    expect(await repository.markFasted(d1), isFalse);
    expect((await repository.load())!.owed, 2);
  });

  test('nothing can be logged when nothing is owed or never entered', () async {
    expect(await repository.markFasted(d1), isFalse);
    await repository.setTotal(1);
    expect(await repository.markFasted(d1), isTrue);
    expect(await repository.markFasted(d2), isFalse);
    final s = (await repository.load())!;
    expect(s.finished, isTrue);
    expect(s.done, 1);
  });

  test('undo gives back the latest day only', () async {
    await repository.setTotal(3);
    await repository.markFasted(d1);
    await repository.markFasted(d2);
    expect(await repository.undoLast(), d2);
    final s = (await repository.load())!;
    expect((s.owed, s.done), (2, 1));
    expect(s.recent, [d1]);
    expect(await repository.undoLast(), d1);
    expect(await repository.undoLast(), isNull);
    expect((await repository.load())!.owed, 3);
  });

  test('changing the total keeps what was made up', () async {
    await repository.setTotal(5);
    await repository.markFasted(d1);
    await repository.markFasted(d2);
    await repository.setTotal(9);
    var s = (await repository.load())!;
    expect((s.owed, s.done, s.total), (7, 2, 9));
    await repository.setTotal(1);
    s = (await repository.load())!;
    expect((s.owed, s.done, s.total), (0, 2, 2));
  });

  test('rejects totals outside 0..999', () async {
    expect(() => repository.setTotal(-1), throwsRangeError);
    expect(
      () => repository.setTotal(QadaSnapshot.maxTotal + 1),
      throwsRangeError,
    );
  });

  test('recent holds the latest few, newest first', () async {
    await repository.setTotal(20);
    for (var i = 1; i <= 8; i++) {
      await repository.markFasted(DayKey(2026, 12, i));
    }
    final s = (await repository.load())!;
    expect(s.done, 8);
    expect(s.recent.length, SqliteQadaRepository.recentLimit);
    expect(s.recent.first, DayKey(2026, 12, 8));
  });

  test('every change stamps updated_at from the clock', () async {
    await repository.setTotal(2);
    final at = database.db
        .select('SELECT updated_at FROM qada')
        .first
        .values
        .first;
    expect(at, DateTime.utc(2026, 12, 21).millisecondsSinceEpoch);
  });
}
