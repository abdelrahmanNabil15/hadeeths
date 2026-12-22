import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/widgets/glass_controls.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/presentation/state/khatma_cubit.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_controls.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_text.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Asks for a new khatma and stores it. Returns true when one was started.
Future<bool> showKhatmaCreateSheet(
  BuildContext context,
  KhatmaCubit cubit,
) async =>
    await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: KhatmaCreateSheet(state: cubit.state),
      ),
    ) ??
    false;

enum _Plan { ramadan, twice, other }

/// The new-khatma form: the daily wird on top follows every choice under it.
class KhatmaCreateSheet extends StatefulWidget {
  const KhatmaCreateSheet({super.key, required this.state});

  final KhatmaState state;

  @override
  State<KhatmaCreateSheet> createState() => _KhatmaCreateSheetState();
}

class _KhatmaCreateSheetState extends State<KhatmaCreateSheet> {
  static const _lengths = [7, 30, 60, 90];

  /// Ramadan is suggested first from this many days before it.
  static const _soon = 30;

  final _name = TextEditingController();
  late final DayKey _today = widget.state.today!;
  late final KhatmaSeason? _season = widget.state.season;
  late _Plan _plan =
      _season == null || daysBetween(_today, _season.start) > _soon
      ? _Plan.other
      : _Plan.ramadan;
  late DayKey _start = _today;
  late DayKey _end = _today.addDays(29);
  bool _fromLast = false;
  bool _byPrayer = false;
  bool _saving = false;

  /// What went wrong; said here because a message on the page would be behind the sheet.
  KhatmaNotice? _problem;

  /// Two khatmas need at least two days of Ramadan.
  bool get _twiceFits {
    final season = _season;
    return season != null && daysBetween(season.start, season.end) > 0;
  }

  /// Where the user stopped; not offered on the first page, which is the same as Al-Fatihah.
  int? get _lastPage {
    final page = widget.state.lastPage;
    return page != null && page > 1 && _plan != _Plan.twice ? page : null;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// The khatmas these choices make: two, one after the other, for twice in Ramadan.
  List<KhatmaDraft> _drafts(BuildContext context) {
    final season = _season;
    if (_plan == _Plan.twice && season != null) {
      final first = (daysBetween(season.start, season.end) + 1) ~/ 2;
      final name =
          KhatmaDraft.cleanName(_name.text) ??
          khatmaDefaultName(context, KhatmaTemplate.ramadan);
      final short = String.fromCharCodes(
        name.runes.take(KhatmaDraft.maxNameLength - 4),
      );
      return [
        KhatmaDraft(
          name: '$short · 1',
          template: KhatmaTemplate.ramadan,
          startDay: season.start,
          endDay: season.start.addDays(first - 1),
          byPrayer: _byPrayer,
        ),
        KhatmaDraft(
          name: '$short · 2',
          template: KhatmaTemplate.ramadan,
          startDay: season.start.addDays(first),
          endDay: season.end,
          byPrayer: _byPrayer,
        ),
      ];
    }
    final ramadan = _plan == _Plan.ramadan && season != null;
    return [
      KhatmaDraft(
        name: _name.text,
        template: ramadan ? KhatmaTemplate.ramadan : KhatmaTemplate.days,
        startDay: ramadan ? season.start : _start,
        endDay: ramadan ? season.end : _end,
        startPage: _fromLast ? _lastPage ?? 1 : 1,
        byPrayer: _byPrayer,
      ),
    ];
  }

  Future<void> _save() async {
    if (_saving) return;
    _saving = true;
    final stored = await context.read<KhatmaCubit>().create(_drafts(context));
    _saving = false;
    if (stored && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _pick({required bool start}) async {
    final first = start ? _today : _start;
    final picked = await showDatePicker(
      context: context,
      initialDate: (start ? _start : _end).date,
      firstDate: first.date,
      lastDate: first.addDays(730).date,
    );
    if (picked == null || !mounted) return;
    final day = DayKey.fromWallClock(picked);
    setState(() {
      if (start) {
        // The length stays when the first day moves.
        final days = daysBetween(_start, _end);
        _start = day;
        _end = day.addDays(days);
      } else {
        _end = day;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final drafts = _drafts(context);
    final wird = drafts.first.wird;
    final other = _plan == _Plan.other;
    final days = daysBetween(drafts.first.startDay, drafts.last.endDay) + 1;
    return BlocListener<KhatmaCubit, KhatmaState>(
      listenWhen: (previous, current) => current.notice != null,
      listener: (context, state) => setState(() => _problem = state.notice),
      child: Padding(
        // Above the keyboard.
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  KhatmaRoundButton(
                    icon: Icons.close_rounded,
                    label: MaterialLocalizations.of(context).closeButtonLabel,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.khatmaNew,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: AppTextSize.heading,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  KhatmaRoundButton(
                    icon: Icons.check_rounded,
                    label: l10n.khatmaStart,
                    filled: true,
                    onTap: _save,
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                children: [
                  if (_problem case final problem?)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        khatmaNoticeText(context, problem),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  _Wird(wird),
                  const SizedBox(height: AppSpacing.md),
                  _NameField(_name),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final name in [
                        l10n.khatmaNameRamadan,
                        l10n.khatmaNameMine,
                        l10n.khatmaNameFamily,
                      ])
                        KhatmaChip(
                          label: name,
                          onTap: () => _name.value = TextEditingValue(
                            text: name,
                            selection: TextSelection.collapsed(
                              offset: name.length,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (_season != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    KhatmaSegments<_Plan>(
                      options: {
                        _Plan.ramadan: l10n.khatmaPlanRamadan,
                        if (_twiceFits) _Plan.twice: l10n.khatmaPlanTwice,
                        _Plan.other: l10n.khatmaPlanOther,
                      },
                      selected: _plan,
                      onSelected: (plan) => setState(() => _plan = plan),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  KhatmaGroup(
                    label: l10n.khatmaWhen,
                    children: [
                      KhatmaRow(
                        title: l10n.khatmaStarts,
                        value: khatmaDate(context, drafts.first.startDay),
                        onTap: other ? () => _pick(start: true) : null,
                      ),
                      KhatmaRow(
                        title: l10n.khatmaEnds,
                        value:
                            '${khatmaDate(context, drafts.last.endDay)} · '
                            '${l10n.khatmaDays(days)}',
                        onTap: other ? () => _pick(start: false) : null,
                      ),
                    ],
                  ),
                  if (other) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final length in _lengths)
                          KhatmaChip(
                            label: l10n.khatmaDays(length),
                            selected: days == length,
                            onTap: () => setState(
                              () => _end = _start.addDays(length - 1),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (_lastPage case final page?) ...[
                    const SizedBox(height: AppSpacing.lg),
                    KhatmaGroup(
                      label: l10n.khatmaFrom,
                      children: [
                        KhatmaRow(
                          title: l10n.khatmaFromStart,
                          selected: !_fromLast,
                          onTap: () => setState(() => _fromLast = false),
                        ),
                        KhatmaRow(
                          title: l10n.khatmaFromLast,
                          value: l10n.khatmaPageAt(page),
                          selected: _fromLast,
                          onTap: () => setState(() => _fromLast = true),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  KhatmaGroup(
                    children: [
                      KhatmaRow(
                        title: l10n.khatmaByPrayer,
                        subtitle: l10n.khatmaAfterPrayer(
                          l10n.khatmaPages((wird / 5).ceil()),
                        ),
                        trailing: AppSwitch(
                          value: _byPrayer,
                          onChanged: (on) => setState(() => _byPrayer = on),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Wird extends StatelessWidget {
  const _Wird(this.wird);

  final int wird;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    // A juz is about twenty pages; said only when the wird is close to a whole number of them.
    final about = switch (wird) {
      >= 18 && <= 23 => ' · ${l10n.khatmaAboutJuz(1)}',
      >= 37 && <= 44 => ' · ${l10n.khatmaAboutJuz(2)}',
      _ => '',
    };
    return MergeSemantics(
      child: Column(
        children: [
          Text(
            l10n.khatmaDailyWird,
            style: TextStyle(
              fontSize: AppTextSize.meta,
              color: scheme.onSurfaceVariant,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$wird',
              style: TextStyle(
                fontFamily: AppFonts.editorial,
                fontSize: 62,
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
          ),
          Text(
            '${l10n.khatmaPageUnit(wird)}$about',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: AppTextSize.body,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _NameField extends StatelessWidget {
  const _NameField(this.controller);

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(26),
      borderSide: BorderSide(color: color, width: width),
    );
    return TextField(
      controller: controller,
      maxLength: KhatmaDraft.maxNameLength,
      textInputAction: TextInputAction.done,
      style: const TextStyle(
        fontSize: AppTextSize.body,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: context.l10n.khatmaName,
        hintText: context.l10n.khatmaNameHint,
        counterText: '',
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        enabledBorder: border(scheme.outline, AppBorders.hairline),
        focusedBorder: border(scheme.primary, AppBorders.emphasis),
      ),
    );
  }
}
