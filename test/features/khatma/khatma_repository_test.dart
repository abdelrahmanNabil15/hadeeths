import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/features/khatma/data/khatma_repository_impl.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/domain/khatma_repository.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

import '../../support/time_support.dart';

void main() {
  late UserDatabase database;
  late SqliteKhatmaRepository repository;
  final today = DayKey(2026, 12, 22);

  setUp(() {
    database = UserDatabase.inMemory();
    repository = SqliteKhatmaRepository(
      database.db,
      clock: FakeClock(DateTime.utc(2026, 12, 22, 12)),
    );
  });
  tearDown(() => database.close());

  KhatmaDraft draft(String? name, {int startsIn = 0, int page = 1}) =>
      KhatmaDraft(
        name: name,
        template: KhatmaTemplate.days,
        startDay: today.addDays(startsIn),
        endDay: today.addDays(startsIn + 29),
        startPage: page,
        byPrayer: true,
      );

  Future<void> add(String? name, {int startsIn = 0, int page = 1}) =>
      repository.create([draft(name, startsIn: startsIn, page: page)], today);

  Future<Khatma> named(String name) async =>
      (await repository.load()).firstWhere((k) => k.name == name);

  test('stores what the user chose and makes it active', () async {
    expect(await repository.load(), isEmpty);
    await add('ختمة لأمي', page: 4);
    final k = (await repository.load()).single;
    expect(k.name, 'ختمة لأمي');
    expect(k.startDay, today);
    expect(k.endDay, today.addDays(29));
    expect(k.byPrayer, isTrue);
    expect(k.isActive, isTrue);
    expect(k.isComplete, isFalse);
    expect(k.pages, {1: null, 2: null, 3: null});
  });

  test('a new khatma takes over, unless it starts later', () async {
    await add('a');
    await add('later', startsIn: 40);
    expect((await named('a')).isActive, isTrue);
    await add('b');
    expect((await named('a')).isActive, isFalse);
    expect((await repository.load()).first.name, 'b');
    await repository.activate((await named('a')).id);
    expect((await repository.load()).where((k) => k.isActive).single.name, 'a');
  });

  test('five at once at most, and nothing is kept of a refused one', () async {
    for (var i = 0; i < 4; i++) {
      await add('$i');
    }
    await expectLater(
      repository.create([draft('x'), draft('y', startsIn: 15)], today),
      throwsA(isA<TooManyKhatmas>()),
    );
    expect(await repository.load(), hasLength(4));
    await add('4');
    await expectLater(add('5'), throwsA(isA<TooManyKhatmas>()));
  });

  test('a page keeps the day it was first read on', () async {
    await add('a');
    final id = (await repository.load()).single.id;
    await repository.markRead(id, 1, today);
    await repository.markRead(id, 1, today.addDays(1));
    await repository.markRead(id, 2, today.addDays(1));
    expect((await repository.load()).single.pages, {
      1: today,
      2: today.addDays(1),
    });
    expect(() => repository.markRead(id, 605, today), throwsRangeError);
    await repository.markRead('gone', 1, today);
    expect(await repository.load(), hasLength(1));
  });

  test('"I am at page" fills up to it and clears after it', () async {
    await add('a');
    final id = (await repository.load()).single.id;
    await repository.markRead(id, 1, today);
    await repository.markRead(id, 50, today);
    await repository.reached(id, 3, today.addDays(1));
    expect((await repository.load()).single.pages, {
      1: today,
      2: today.addDays(1),
      3: today.addDays(1),
    });
  });

  test('the last page completes it and hands over to the next', () async {
    await add('later', startsIn: 15);
    await add('a');
    final id = (await named('a')).id;
    await repository.reached(id, 603, today);
    expect((await named('a')).isComplete, isFalse);
    await repository.markRead(id, 604, today.addDays(3));
    final done = await named('a');
    expect(done.completedDay, today.addDays(3));
    expect(done.isActive, isFalse);
    expect((await named('later')).isActive, isTrue);
    expect((await repository.load()).last.name, 'a');

    // A completed one cannot be made active, and a correction reopens it.
    await repository.activate(id);
    expect((await named('a')).isActive, isFalse);
    await repository.reached(id, 600, today.addDays(4));
    expect((await named('a')).isComplete, isFalse);
  });

  test('renames, and a blank name goes back to the default', () async {
    await add('a');
    final id = (await repository.load()).single.id;
    await repository.rename(id, ' ختمتي ');
    expect((await repository.load()).single.name, 'ختمتي');
    await repository.rename(id, ' ');
    expect((await repository.load()).single.name, isNull);
  });

  test('moves the last day, never before the first', () async {
    await add('a');
    final id = (await repository.load()).single.id;
    await repository.reschedule(id, today.addDays(40), today.addDays(3));
    var k = (await repository.load()).single;
    expect(k.endDay, today.addDays(40));
    expect(k.adjustedDay, today.addDays(3));
    await repository.reschedule(id, today.addDays(-9), today);
    k = (await repository.load()).single;
    expect(k.endDay, today);
  });

  test('deleting takes its pages and activates another', () async {
    await add('a');
    await add('b');
    final id = (await named('b')).id;
    await repository.markRead(id, 1, today);
    await repository.delete(id);
    final k = (await repository.load()).single;
    expect(k.name, 'a');
    expect(k.isActive, isTrue);
    expect(database.db.select('SELECT 1 FROM khatma_page'), isEmpty);
  });
}
