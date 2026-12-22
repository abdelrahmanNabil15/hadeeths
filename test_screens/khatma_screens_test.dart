// Renders the khatma screens for visual review (not part of the normal test run).
//
//   flutter test test_screens/khatma_screens_test.dart
//
// Images land in `build/screens/khatma/app/`.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/core/database/user_database.dart';
import 'package:mynewapp/core/design_system/app_theme.dart';
import 'package:mynewapp/features/khatma/data/khatma_repository_impl.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/presentation/pages/khatma_list_page.dart';
import 'package:mynewapp/features/khatma/presentation/pages/khatma_page.dart';
import 'package:mynewapp/features/khatma/presentation/state/khatma_cubit.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_actions.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_home_entry.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/app_localizations.dart';

import '../test/support/time_support.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
    );
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Cairo', ['assets/fonts/Cairo.ttf']);
    await _loadFont('Amiri', [
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ]);
  });

  final today = DayKey(2027, 2, 17);

  for (final (name, locale, dark, scale) in [
    ('ar_light', 'ar', false, 1.0),
    ('ar_dark', 'ar', true, 1.0),
    ('en_light', 'en', false, 1.0),
    ('ar_light_200', 'ar', false, 2.0),
  ]) {
    for (final screen in [
      'start',
      'create',
      'home',
      'home_done',
      'home_waiting',
      'home_after',
      'page',
      'late',
      'adjust',
      'list',
      'done',
    ]) {
      testWidgets('$screen $name', (tester) async {
        tester.view.physicalSize = const Size(780, 1688);
        tester.view.devicePixelRatio = 2;
        tester.view.padding = const FakeViewPadding(top: 80);
        addTearDown(tester.view.reset);
        final database = UserDatabase.inMemory();
        addTearDown(database.close);
        final clock = FakeClock(DateTime.utc(2027, 2, 17, 12));
        final repository = SqliteKhatmaRepository(database.db, clock: clock);
        Future<String> add(String khatma, int start, int read, int days) async {
          await repository.create([
            KhatmaDraft(
              name: khatma,
              template: KhatmaTemplate.ramadan,
              startDay: today.addDays(start),
              endDay: today.addDays(start + 29),
            ),
          ], today);
          final id = (await repository.load())
              .firstWhere((k) => k.name == khatma)
              .id;
          for (var i = 1; i <= read; i++) {
            final day = -days + ((i - 1) * days) ~/ (read < 9 ? 9 : read - 8);
            await repository.markRead(id, i, today.addDays(day > 0 ? 0 : day));
          }
          return id;
        }

        final ar = locale == 'ar';
        final cubit = KhatmaCubit(
          repository: repository,
          clock: clock,
          seasonOf: (_) async => (start: today, end: today.addDays(29)),
          lastReadPage: () async => 77,
        );
        addTearDown(cubit.close);
        var id = '';
        if (screen == 'home_waiting') {
          await add(ar ? 'ختمة العائلة' : 'Family', 12, 0, 1);
        } else if (screen == 'home_after') {
          final only = await add(ar ? 'ختمتي' : 'Mine', -9, 9, 9);
          await repository.reached(only, 604, today);
        } else if (screen != 'start' && screen != 'create') {
          await add(ar ? 'ختمة العائلة' : 'Family', 12, 0, 1);
          await add(ar ? 'ختمتي' : 'Mine', -3, 90, 3);
          id = screen == 'late' || screen == 'adjust'
              ? await add(ar ? 'ختمة لأمي' : 'For my mother', -12, 0, 1)
              : await add(ar ? 'ختمة لأمي' : 'For my mother', -9, 222, 9);
          if (id.isNotEmpty && (screen == 'late' || screen == 'adjust')) {
            await repository.reached(id, 160, today.addDays(-4));
          }
          if (screen == 'done') await repository.reached(id, 604, today);
          if (screen == 'home_done') await repository.reached(id, 260, today);
        }
        await cubit.load();
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: Locale(locale),
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: switch (screen) {
                'start' ||
                'create' ||
                'home' ||
                'home_done' ||
                'home_waiting' ||
                'home_after' => Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 80, 16, 16),
                    children: [
                      KhatmaHomeEntry(
                        repository: repository,
                        clock: clock,
                        seasonOf: cubit.seasonOf,
                        lastReadPage: cubit.lastReadPage,
                        onRead: (_) {},
                      ),
                    ],
                  ),
                ),
                'list' => KhatmaListPage(cubit: cubit, onRead: (_) {}),
                _ => KhatmaPage(cubit: cubit, id: id, onRead: (_) {}),
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(Scaffold).first);
        if (screen == 'create') {
          startKhatma(context, cubit).ignore();
        } else if (screen == 'adjust') {
          final k = cubit.state.byId(id)!;
          adjustKhatma(
            context,
            cubit,
            k,
            KhatmaCatchUp.of(k, KhatmaProgress.of(k, today), today)!,
          ).ignore();
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1.6);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/screens/khatma/app/${name}_$screen.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      });
    }
  }
}
