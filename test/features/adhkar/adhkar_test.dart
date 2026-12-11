import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/features/adhkar/data/asset_adhkar_repository.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';
import 'package:mynewapp/features/adhkar/presentation/state/adhkar_cubit.dart';

class _Haptics implements Haptics {
  final calls = <String>[];

  @override
  void selection() => calls.add('selection');

  @override
  void alignment() => calls.add('alignment');
}

class _Repository implements AdhkarRepository {
  _Repository(this.adhkar);

  final Map<AdhkarCategory, List<Dhikr>> adhkar;
  Object? fail;

  @override
  Future<Map<AdhkarCategory, List<Dhikr>>> load() async {
    if (fail != null) throw fail!;
    return adhkar;
  }
}

const _one = Dhikr(text: 'أ', count: 1);
const _three = Dhikr(text: 'ب', count: 3);

void main() {
  group('parseAdhkar', () {
    test('reads the categories it knows and skips the rest', () {
      final adhkar = parseAdhkar('''
{"version": 1, "categories": [
  {"id": "morning", "items": [
    {"text": "أ", "count": 3, "note": "ن", "translation": "t", "virtue": "",
     "reference": "r"}
  ]},
  {"id": "travel", "items": [{"text": "ب", "count": 1}]}
]}''');
      expect(adhkar.keys, [AdhkarCategory.morning]);
      final dhikr = adhkar[AdhkarCategory.morning]!.single;
      expect(dhikr.text, 'أ');
      expect(dhikr.count, 3);
      expect(dhikr.note, 'ن');
      expect(dhikr.translation, 't');
      expect(dhikr.virtue, isNull, reason: 'empty text counts as none');
      expect(dhikr.reference, 'r');
    });

    test('a dhikr without words or with a count below 1 is an error', () {
      for (final item in [
        '{"text": " ", "count": 1}',
        '{"text": "أ", "count": 0}',
      ]) {
        expect(
          () => parseAdhkar(
            '{"categories": [{"id": "sleep", "items": [$item]}]}',
          ),
          throwsFormatException,
        );
      }
    });
  });

  group('the bundled adhkar', () {
    final adhkar = parseAdhkar(
      File(AssetAdhkarRepository.path).readAsStringSync(),
    );

    test('every category is there, each dhikr said at least once', () {
      expect(adhkar.keys.toSet(), AdhkarCategory.values.toSet());
      for (final category in AdhkarCategory.values) {
        expect(adhkar[category], isNotEmpty, reason: category.name);
        for (final dhikr in adhkar[category]!) {
          expect(dhikr.count, greaterThanOrEqualTo(1));
          expect(dhikr.text, matches(RegExp(r'[؀-ۿ]')));
        }
      }
    });

    test('the morning and evening adhkar carry their references', () {
      for (final category in [AdhkarCategory.morning, AdhkarCategory.evening]) {
        final list = adhkar[category]!;
        expect(list.length, greaterThan(20));
        expect(list.where((d) => d.reference != null), hasLength(list.length));
        expect(list.where((d) => d.translation != null), isNotEmpty);
      }
    });

    test('Ayat al-Kursi is in the morning, the evening and before sleep', () {
      // Compared without the vowel marks, whose order varies between sources.
      String bare(String s) => s.replaceAll(RegExp('[\u064B-\u0652]'), '');
      bool hasKursi(AdhkarCategory c) =>
          adhkar[c]!.any((d) => bare(d.text).contains('الحي القيوم'));
      expect(hasKursi(AdhkarCategory.morning), isTrue);
      expect(hasKursi(AdhkarCategory.evening), isTrue);
      expect(hasKursi(AdhkarCategory.sleep), isTrue);
    });
  });

  group('AssetAdhkarRepository', () {
    test('reads the file once', () async {
      var reads = 0;
      final repository = AssetAdhkarRepository(
        loadString: (path) async {
          reads++;
          expect(path, 'assets/adhkar/adhkar.json');
          return '{"categories": [{"id": "waking", "items": [{"text": "أ", "count": 1}]}]}';
        },
      );
      await repository.load();
      await repository.load();
      expect(reads, 1);
    });

    test('tries again after a failed read', () async {
      var reads = 0;
      final repository = AssetAdhkarRepository(
        loadString: (_) async {
          if (reads++ == 0) throw StateError('no asset');
          return '{"categories": []}';
        },
      );
      await expectLater(repository.load(), throwsStateError);
      expect(await repository.load(), isEmpty);
    });
  });

  test('the adhkar for now follow the clock', () {
    AdhkarCategory at(int hour) => suggestedAdhkar(DateTime(2026, 1, 1, hour));
    expect(at(2), AdhkarCategory.sleep);
    expect(at(3), AdhkarCategory.morning);
    expect(at(11), AdhkarCategory.morning);
    expect(at(12), AdhkarCategory.afterPrayer);
    expect(at(15), AdhkarCategory.evening);
    expect(at(20), AdhkarCategory.evening);
    expect(at(21), AdhkarCategory.sleep);
    expect(at(23), AdhkarCategory.sleep);
  });

  group('AdhkarCubit', () {
    late _Haptics haptics;
    late _Repository repository;
    late AdhkarCubit cubit;

    setUp(() async {
      haptics = _Haptics();
      repository = _Repository({
        AdhkarCategory.sleep: [_three, _one],
      });
      cubit = AdhkarCubit(repository: repository, haptics: haptics);
      await cubit.load();
    });

    tearDown(() => cubit.close());

    test('loads the adhkar', () {
      expect(cubit.state.status, AdhkarStatus.ready);
      expect(cubit.state.of(AdhkarCategory.sleep), [_three, _one]);
      expect(cubit.state.of(AdhkarCategory.morning), isEmpty);
      expect(cubit.state.allDone(AdhkarCategory.morning), isFalse);
    });

    test('says so when the adhkar cannot be read, and can try again', () async {
      repository.fail = StateError('broken');
      await cubit.load();
      expect(cubit.state.status, AdhkarStatus.failed);
      repository.fail = null;
      await cubit.load();
      expect(cubit.state.status, AdhkarStatus.ready);
    });

    test('counts up to the dhikr\'s number and no further', () {
      expect(cubit.tap(AdhkarCategory.sleep, 0), isFalse);
      expect(cubit.tap(AdhkarCategory.sleep, 0), isFalse);
      expect(cubit.tap(AdhkarCategory.sleep, 0), isTrue);
      expect(cubit.state.saidOf(AdhkarCategory.sleep, 0), 3);
      expect(cubit.state.isDone(AdhkarCategory.sleep, 0), isTrue);
      expect(cubit.tap(AdhkarCategory.sleep, 0), isFalse);
      expect(cubit.state.saidOf(AdhkarCategory.sleep, 0), 3);
      expect(haptics.calls, ['selection', 'selection', 'alignment']);
    });

    test('tracks progress through the category', () {
      expect(cubit.state.doneIn(AdhkarCategory.sleep), 0);
      cubit.tap(AdhkarCategory.sleep, 1);
      expect(cubit.state.doneIn(AdhkarCategory.sleep), 1);
      expect(cubit.state.allDone(AdhkarCategory.sleep), isFalse);
      for (var i = 0; i < 3; i++) {
        cubit.tap(AdhkarCategory.sleep, 0);
      }
      expect(cubit.state.allDone(AdhkarCategory.sleep), isTrue);
    });

    test('ignores a position that does not exist', () {
      expect(cubit.tap(AdhkarCategory.sleep, 5), isFalse);
      expect(cubit.tap(AdhkarCategory.morning, 0), isFalse);
      expect(haptics.calls, isEmpty);
    });

    test('starting again clears only that category', () async {
      repository = _Repository({
        AdhkarCategory.sleep: [_one],
        AdhkarCategory.waking: [_one],
      });
      final cubit = AdhkarCubit(repository: repository, haptics: haptics);
      addTearDown(cubit.close);
      await cubit.load();
      cubit
        ..tap(AdhkarCategory.sleep, 0)
        ..tap(AdhkarCategory.waking, 0)
        ..restart(AdhkarCategory.sleep);
      expect(cubit.state.isDone(AdhkarCategory.sleep, 0), isFalse);
      expect(cubit.state.isDone(AdhkarCategory.waking, 0), isTrue);
    });
  });
}
