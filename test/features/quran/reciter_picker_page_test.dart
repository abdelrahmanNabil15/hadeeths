import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/quran/domain/quran_editions.dart';
import 'package:mynewapp/features/quran/domain/reciter_names.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';
import 'package:mynewapp/features/quran/presentation/pages/reciter_picker_page.dart';
import 'package:mynewapp/features/quran/presentation/state/quran_content_cubit.dart';
import 'package:mynewapp/features/quran/presentation/widgets/reciter_art.dart';
import 'package:mynewapp/features/settings/domain/app_settings.dart';
import 'package:mynewapp/features/settings/presentation/state/settings_cubit.dart';
import 'package:mynewapp/l10n/app_localizations.dart';
import '../../support/quran_fakes.dart';
import '../../support/test_app.dart';

void main() {
  final everyone = [
    const Reciter(id: 7, name: 'Mishari Rashid al-`Afasy'),
    for (final r in SuraRecitations.all)
      Reciter(id: r.id, name: r.latin, style: r.style),
  ];
  final l10n = lookupAppLocalizations(const Locale('ar'));
  late SettingsCubit settings;

  Future<void> open(WidgetTester tester) async {
    settings = SettingsCubit(InMemorySettingsRepository(), const AppSettings());
    addTearDown(settings.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: settings),
          BlocProvider(
            create: (_) => QuranContentCubit(
              FakeQuranContentRepository(reciters: everyone),
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MultiBlocProvider(
                    providers: [
                      BlocProvider.value(
                        value: context.read<QuranContentCubit>(),
                      ),
                    ],
                    child: const ReciterPickerPage(),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder inRows(Object name) => find.descendant(
    of: find.byType(ReciterRow),
    matching: find.text('$name'),
  );

  testWidgets('only what is near the screen is built', (tester) async {
    await open(tester);
    expect(tester.widgetList(find.byType(ReciterRosette)).length, lessThan(40));
    expect(find.text(l10n.quranRecitersKnown), findsOneWidget);
  });

  testWidgets('one is found by either name, however it is spaced', (
    tester,
  ) async {
    await open(tester);
    for (final typed in ['عبد الله الجهني', 'الجهني', 'juhani', 'johany']) {
      await tester.enterText(find.byType(TextField), typed);
      await tester.pumpAndSettle();
      expect(
        inRows('عبدالله عواد الجهني'),
        typed == 'juhani' ? findsNothing : findsOneWidget,
        reason: typed,
      );
      // The field has not lost the keyboard to the cards going away.
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).focusNode,
        isA<FocusNode>().having((f) => f.hasFocus, 'focus', isTrue),
      );
    }
    expect(find.text(l10n.quranReciterSearchNone), findsNothing);
    await tester.enterText(find.byType(TextField), 'قققق');
    await tester.pumpAndSettle();
    expect(find.text(l10n.quranReciterSearchNone), findsOneWidget);
    await tester.tap(find.byTooltip(l10n.searchClear));
    await tester.pumpAndSettle();
    expect(find.text(l10n.quranReciterChoose), findsOneWidget);
  });

  testWidgets('one found is brought to the middle, and chosen', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'المعيقلي');
    await tester.pumpAndSettle();
    await tester.tap(inRows('ماهر المعيقلي'));
    await tester.pumpAndSettle();
    // The way he teaches is of the last suras only, and says so.
    expect(find.text('معلّم · 38 سورة'), findsOneWidget);
    await tester.tap(find.text(l10n.quranReciterChoose));
    await tester.pumpAndSettle();
    final maher = SuraRecitations.all.firstWhere(
      (r) => r.code == 'maher-muaiqly/r1',
    );
    expect(settings.state.quranReciterId, maher.id);
    expect(find.byType(ReciterPickerPage), findsNothing);
  });

  testWidgets('after the well-known, the others are by name', (tester) async {
    await open(tester);
    await tester.scrollUntilVisible(
      find.text(l10n.quranRecitersAll),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    // Spelt with a hamza or without, the alef comes first.
    expect(
      tester
          .widgetList<ReciterRow>(find.byType(ReciterRow))
          .expand((row) => row.voices)
          .map((v) => ReciterNames.arabic(v.voice.name)),
      contains('إبراهيم الأخضر'),
    );
  });
}
