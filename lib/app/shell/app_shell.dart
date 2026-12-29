import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mynewapp/app/feature_flags.dart';
import 'package:mynewapp/app/shell/coming_soon_page.dart';
import 'package:mynewapp/app/shell/glass_navigation_bar.dart';
import 'package:mynewapp/app/shell/more_page.dart';
import 'package:mynewapp/core/design_system/motion.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/core/widgets/art_icon.dart';
import 'package:mynewapp/core/widgets/hides_bar_on_scroll.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';
import 'package:mynewapp/features/adhkar/presentation/state/adhkar_cubit.dart';
import 'package:mynewapp/features/categories/presentation/pages/home_page.dart';
import 'package:mynewapp/features/favorites/domain/favorites_repository.dart';
import 'package:mynewapp/features/home/presentation/pages/today_page.dart';
import 'package:mynewapp/features/prayer_times/domain/prayer_services.dart';
import 'package:mynewapp/features/prayer_times/presentation/pages/prayer_page.dart';
import 'package:mynewapp/features/quran/domain/mushaf_lines.dart';
import 'package:mynewapp/features/quran/domain/quran_audio_player.dart';
import 'package:mynewapp/features/quran/domain/quran_content_repository.dart';
import 'package:mynewapp/features/quran/domain/quran_source.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/riwaya_text.dart';
import 'package:mynewapp/features/quran/presentation/pages/quran_page.dart';
import 'package:mynewapp/features/tasbeeh/domain/tasbeeh_repository.dart';
import 'package:mynewapp/features/tips/presentation/tip_host.dart';
import 'package:mynewapp/features/tracker/domain/prayer_log_repository.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// The top-level sections.
enum ShellTab { home, hadiths, quran, prayer, more }

/// Pages that can be asked for from outside the app.
enum ShellPage { ramadan, khatma }

/// A section to show and, on top of it, one of its pages.
class ShellRequest {
  const ShellRequest(this.tab, {this.page});

  final ShellTab tab;
  final ShellPage? page;
}

class _KhatmaRequests extends ChangeNotifier {
  void ask() => notifyListeners();
}

/// Bottom navigation with one independent navigation stack per section.
///
/// - A section keeps its place when you switch away and back.
/// - Pages pushed inside a section (a category, a hadith) keep the bar visible.
/// - Tapping the current section's button returns to its first page.
/// - System back closes the open page, then returns to the first section, then leaves the app.
/// - Sections are built the first time they are opened.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.features,
    this.prayer,
    this.prayerLog,
    this.tasbeeh,
    this.adhkar,
    this.favorites,
    this.onDeleteAll,
    this.ramadanSection,
    this.ramadanEntry,
    this.greetingPage,
    this.khatmaEntry,
    this.ramadanPage,
    this.requests,
    this.quran,
    this.quranLines,
    this.quranRiwayat,
    this.quranUserData,
    this.quranContent,
    this.quranAudioPlayerFactory,
    this.onHomeReturn,
  });

  final FeatureFlags features;

  /// The prayer section's services; without them that section shows its placeholder.
  final PrayerServices? prayer;

  /// The prayer tracker's storage; without it (or without the prayer section) "More" does not
  /// offer the tracker.
  final PrayerLogRepository? prayerLog;

  /// The tasbeeh counter's storage; without it "More" does not offer the counter.
  final TasbeehRepository? tasbeeh;

  /// The bundled adhkar; without them "More" does not offer them.
  final AdhkarRepository? adhkar;

  /// Favourite hadiths; without them More does not offer the list.
  final FavoritesRepository? favorites;

  /// Deletes everything the app keeps about the user.
  final Future<bool> Function()? onDeleteAll;

  /// What "More" lists for Ramadan, when the preparation set is on.
  final Widget? ramadanSection;

  /// The preparation entry on Home (card and row), when the preparation set is on.
  final Widget? ramadanEntry;

  /// The greeting cards; null when they are not offered.
  final WidgetBuilder? greetingPage;

  /// Builds the khatma's card for Home, given how to open the mushaf at a verse (null while the
  /// Quran section is off); null when khatmas are off.
  /// It opens the khatma, or the way to start one, whenever the listenable fires.
  final Widget Function(ValueChanged<VerseRef>? open, Listenable openRequests)?
  khatmaEntry;

  /// The Ramadan preparation; null when it is off.
  final WidgetBuilder? ramadanPage;

  /// Places to show, asked for from outside the app (a widget's tap, a link).
  final Stream<ShellRequest>? requests;

  /// The Quran text; without it the Quran section shows its placeholder.
  final QuranSource? quran;

  /// The mushaf's lines; without them the reader runs each page as one paragraph.
  final MushafLinesSource? quranLines;
  final RiwayaSource? quranRiwayat;
  final QuranUserData? quranUserData;

  /// Translation, tafsir and recitation-audio content; `null` when the flag is off.
  final QuranContentRepository? quranContent;

  /// Builds a fresh audio player for the reader's mini player; `null` when the flag is off.
  final QuranAudioPlayer Function()? quranAudioPlayerFactory;

  /// The user is back on the hadith home screen (a page above it closed, or its section was
  /// selected while it showed its first page).
  final VoidCallback? onHomeReturn;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final List<ShellTab> _tabs = [
    ShellTab.home,
    ShellTab.hadiths,
    if (widget.features.quran) ShellTab.quran,
    if (widget.features.prayer) ShellTab.prayer,
    ShellTab.more,
  ];
  late final List<GlobalKey<NavigatorState>> _navigators = [
    for (final _ in _tabs) GlobalKey<NavigatorState>(),
  ];
  late final List<_StackObserver> _observers = [
    for (final tab in _tabs)
      _StackObserver(
        _stackChanged,
        onFirstPageShown: tab == ShellTab.hadiths ? _homeReturned : null,
      ),
  ];
  final Set<int> _opened = {0};
  int _index = 0;

  /// Whether the bar has slid away while the reader scrolls down a page. It comes back on any
  /// scroll up, at the top of the page, and whenever the page or section changes.
  bool _barHidden = false;

  NavigatorState? get _currentNavigator => _navigators[_index].currentState;

  StreamSubscription<ShellRequest>? _requests;

  /// Fires when the khatma was asked for from outside the app.
  final _KhatmaRequests _khatmaRequests = _KhatmaRequests();

  /// The adhkar progress, shared by the home section and the adhkar page so a dhikr counts in
  /// both. Kept while the app is open, like the page's own was.
  late final AdhkarCubit? _adhkar = widget.adhkar == null
      ? null
      : (AdhkarCubit(repository: widget.adhkar!, haptics: const SystemHaptics())
          ..load());

  /// Where the home section asked the Quran section to open the reader.
  final ValueNotifier<VerseRef?> _quranOpen = ValueNotifier(null);

  @override
  void initState() {
    super.initState();
    _requests = widget.requests?.listen(_onRequest);
  }

  @override
  void dispose() {
    _requests?.cancel();
    _adhkar?.close();
    _quranOpen.dispose();
    _khatmaRequests.dispose();
    super.dispose();
  }

  void _onRequest(ShellRequest request) {
    if (!mounted) return;
    _show(request.tab);
    // The request may come before the section's first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      switch (request.page) {
        case ShellPage.ramadan:
          final page = widget.ramadanPage;
          if (page != null) {
            _navigators[_tabs.indexOf(request.tab)].currentState?.push(
              appRoute<void>(builder: page),
            );
          }
        case ShellPage.khatma:
          _khatmaRequests.ask();
        case null:
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _homeReturned() => widget.onHomeReturn?.call();

  /// Shows [tab]'s first page, as a tap on its button would.
  void _show(ShellTab tab) {
    final index = _tabs.indexOf(tab);
    if (index < 0) return;
    if (index == _index) {
      _currentNavigator?.popUntil((route) => route.isFirst);
    } else {
      _navigators[index].currentState?.popUntil((route) => route.isFirst);
      _select(index);
    }
  }

  void _continueQuran(VerseRef place) {
    _show(ShellTab.quran);
    // Set afresh, so the same place asked for twice is still opened.
    _quranOpen.value = null;
    _quranOpen.value = place;
  }

  void _stackChanged() {
    // Navigator callbacks can arrive while the tree is building; update afterwards.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // A page opened or closed: the bar is back for it.
      if (mounted) setState(() => _barHidden = false);
    });
  }

  void _showBar(bool show) {
    if (_barHidden == !show) return;
    setState(() => _barHidden = !show);
  }

  /// Scrolling down a page slides the bar away so nothing is read through it; scrolling up, or
  /// reaching the top, brings it back. Only vertical scrolling counts (turning mushaf pages does
  /// not), only the reader's own drags (not a page jumping to a place), and never while a screen
  /// reader is on, which must always find the sections.
  /// Only pages that ask for it (the mushaf, through `HidesBarOnScroll`) move the bar. With a
  /// screen reader on it never hides, so its buttons stay where they were found.
  bool _onBarVisibility(BarVisibilityNotification notification) {
    _showBar(
      notification.visible || MediaQuery.accessibleNavigationOf(context),
    );
    return true;
  }

  void _select(int index) {
    if (index == _index) {
      _currentNavigator?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      _index = index;
      _opened.add(index);
      _barHidden = false;
    });
    // Selecting the hadith section while it shows its first page is also being back on the home screen.
    if (_tabs[index] == ShellTab.hadiths &&
        !(_navigators[index].currentState?.canPop() ?? false)) {
      _homeReturned();
    }
  }

  Future<void> _handleBack(bool didPop, Object? result) async {
    if (didPop) return;
    if (await (_currentNavigator?.maybePop() ?? Future.value(false))) return;
    if (_index != 0) _select(0);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The system may leave the app only from the first section with nothing open on top of
    // it; that also keeps the system's back animation for leaving the app.
    final canLeave = _index == 0 && !(_currentNavigator?.canPop() ?? false);
    return PopScope(
      canPop: canLeave,
      onPopInvokedWithResult: _handleBack,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        // The bar floats: pages run under it and get its height as bottom padding.
        extendBody: true,
        body: NotificationListener<BarVisibilityNotification>(
          onNotification: _onBarVisibility,
          child: Stack(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Offstage(
                  offstage: i != _index,
                  child: TickerMode(
                    enabled: i == _index,
                    child: TabFade(
                      active: i == _index,
                      child: _opened.contains(i)
                          ? Navigator(
                              key: _navigators[i],
                              observers: [_observers[i]],
                              onGenerateRoute: (_) => _rootRoute(_tabs[i]),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Slid away, not removed: the pages keep the same bottom padding, so nothing jumps.
        bottomNavigationBar: AnimatedSlide(
          // A screen reader turned on while it was away brings it back.
          offset: _barHidden && !MediaQuery.accessibleNavigationOf(context)
              ? const Offset(0, 1.3)
              : Offset.zero,
          duration: context.motion(AppMotion.medium),
          curve: AppMotion.standard,
          child: Semantics(
            container: true,
            label: l10n.navigationLabel,
            child: GlassNavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: [
                for (final tab in _tabs)
                  GlassDestination(
                    glyph: _glyph(tab),
                    label: _label(l10n, tab),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Every section starts with the app's own transition, so a whole stack moves the same way
  /// (a page under another one is moved by its own route).
  Route<void> _rootRoute(ShellTab tab) => appRoute<void>(
    settings: const RouteSettings(name: '/'),
    builder: (_) => TipHost(child: _root(tab)),
  );

  Widget _root(ShellTab tab) => switch (tab) {
    ShellTab.home => TodayPage(
      prayer: widget.prayer,
      prayerLog: widget.prayerLog,
      adhkar: _adhkar,
      tasbeeh: widget.tasbeeh,
      quranUserData: widget.quran == null ? null : widget.quranUserData,
      riwayat: widget.features.quranRiwayat ? widget.quranRiwayat : null,
      onContinueQuran: _tabs.contains(ShellTab.quran) ? _continueQuran : null,
      ramadanEntry: widget.ramadanEntry,
      ramadanMode: widget.features.ramadanMode,
      greetingPage: widget.greetingPage,
      khatmaEntry: widget.khatmaEntry?.call(
        _tabs.contains(ShellTab.quran) && widget.quran != null
            ? _continueQuran
            : null,
        _khatmaRequests,
      ),
      onChoosePlace: _tabs.contains(ShellTab.prayer)
          ? () => _show(ShellTab.prayer)
          : null,
    ),
    ShellTab.hadiths => const HomePage(inShell: true),
    ShellTab.quran =>
      widget.quran == null
          ? ComingSoonPage(
              title: context.l10n.navQuran,
              icon: Icons.auto_stories_outlined,
            )
          : QuranPage(
              source: widget.quran!,
              lines: widget.quranLines,
              riwayat: widget.quranRiwayat,
              userData: widget.quranUserData,
              content: widget.quranContent,
              features: widget.features,
              audioPlayerFactory: widget.quranAudioPlayerFactory,
              openRequests: _quranOpen,
            ),
    ShellTab.prayer =>
      widget.prayer == null
          ? ComingSoonPage(
              title: context.l10n.navPrayer,
              icon: Icons.mosque_outlined,
            )
          : PrayerPage(services: widget.prayer!),
    ShellTab.more => MorePage(
      tracker: widget.prayer != null && widget.prayerLog != null
          ? (log: widget.prayerLog!, services: widget.prayer!)
          : null,
      tasbeeh: widget.tasbeeh,
      adhkar: widget.adhkar,
      adhkarProgress: _adhkar,
      favorites: widget.favorites,
      onDeleteAll: widget.onDeleteAll,
      ramadanSection: widget.ramadanSection,
      ramadanLights: widget.features.ramadanMode,
    ),
  };

  static String _label(AppLocalizations l10n, ShellTab tab) => switch (tab) {
    ShellTab.home => l10n.navHome,
    ShellTab.hadiths => l10n.navHadiths,
    ShellTab.quran => l10n.navQuran,
    ShellTab.prayer => l10n.navPrayer,
    ShellTab.more => l10n.navMore,
  };

  static ArtGlyph _glyph(ShellTab tab) => switch (tab) {
    ShellTab.home => ArtGlyph.home,
    ShellTab.hadiths => ArtGlyph.hadith,
    ShellTab.quran => ArtGlyph.mushaf,
    ShellTab.prayer => ArtGlyph.prayer,
    ShellTab.more => ArtGlyph.more,
  };
}

/// Tells the shell when a section's stack changes, so back handling stays correct.
class _StackObserver extends NavigatorObserver {
  _StackObserver(this._onChange, {this.onFirstPageShown});

  final VoidCallback _onChange;

  /// Called when a page above the first one closes, so the first page is showing again.
  final VoidCallback? onFirstPageShown;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _onChange();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _onChange();
    if (previousRoute != null && previousRoute.isFirst) {
      onFirstPageShown?.call();
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _onChange();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _onChange();
}

/// Fades a section in when it is selected. The section is built and usable straight away; only its
/// opacity animates (150 ms), and with "remove animations" on it simply appears.
class TabFade extends StatefulWidget {
  const TabFade({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<TabFade> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.short,
    value: 1,
  );

  @override
  void didUpdateWidget(TabFade old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && !context.reduceMotion) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: CurvedAnimation(parent: _controller, curve: AppMotion.enter),
    child: widget.child,
  );
}
