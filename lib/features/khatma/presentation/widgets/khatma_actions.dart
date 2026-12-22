import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mynewapp/core/design_system/tokens.dart';
import 'package:mynewapp/core/navigation/app_route.dart';
import 'package:mynewapp/features/khatma/domain/khatma.dart';
import 'package:mynewapp/features/khatma/presentation/state/khatma_cubit.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_controls.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_create_sheet.dart';
import 'package:mynewapp/features/khatma/presentation/widgets/khatma_text.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';
import 'package:mynewapp/l10n/l10n.dart';

/// Opens the new-khatma form, or says why no more can be started.
Future<bool> startKhatma(BuildContext context, KhatmaCubit cubit) async {
  if (cubit.state.open.length >= Khatma.maxOpen) {
    showKhatmaNotice(context, KhatmaNotice.tooMany);
    return false;
  }
  return showKhatmaCreateSheet(context, cubit);
}

Future<void> renameKhatma(
  BuildContext context,
  KhatmaCubit cubit,
  Khatma khatma,
) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _AskDialog(
      title: context.l10n.khatmaRename,
      initial: khatma.name ?? '',
      hint: khatmaDefaultName(context, khatma.template),
      maxLength: KhatmaDraft.maxNameLength,
    ),
  );
  if (name != null) await cubit.rename(khatma.id, name);
}

Future<void> reachedKhatmaPage(
  BuildContext context,
  KhatmaCubit cubit,
  Khatma khatma,
) async {
  final text = await showDialog<String>(
    context: context,
    builder: (_) => _AskDialog(
      title: context.l10n.khatmaReached,
      note: context.l10n.khatmaReachedHint,
      page: true,
    ),
  );
  final page = int.tryParse(text ?? '');
  if (page != null && context.mounted) {
    // The number was typed, so it is asked about only when it ends the khatma.
    page == KhatmaProgress.total
        ? await markKhatmaReached(context, cubit, khatma, page)
        : await cubit.reached(khatma.id, page);
  }
}

/// More pages than this at once (about a juz) are asked about before they are marked.
const _jump = 20;

/// Marks everything up to [page] as read, asking first when that is a lot. A wrong place can be
/// put right from the khatma's menu, but not once the khatma is complete, so that is said.
/// Returns whether it was done.
Future<bool> markKhatmaReached(
  BuildContext context,
  KhatmaCubit cubit,
  Khatma khatma,
  int page,
) async {
  var added = 0;
  for (var p = 1; p <= page; p++) {
    if (!khatma.pages.containsKey(p)) added++;
  }
  if (added > _jump) {
    final l10n = context.l10n;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(l10n.khatmaJumpTitle(page)),
        content: Text(
          [
            l10n.khatmaJumpBody(l10n.khatmaPages(added)),
            if (page == KhatmaProgress.total) l10n.khatmaJumpEnds,
          ].join(' '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l10n.khatmaJumpYes),
          ),
        ],
      ),
    );
    if (sure != true) return false;
  }
  return cubit.reached(khatma.id, page);
}

Future<void> changeKhatmaEnd(
  BuildContext context,
  KhatmaCubit cubit,
  Khatma khatma,
) async {
  final today = cubit.state.today!;
  final first = khatma.startDay.isAfter(today) ? khatma.startDay : today;
  final shown = khatma.endDay.isBefore(first) ? first : khatma.endDay;
  final picked = await showDatePicker(
    context: context,
    initialDate: shown.date,
    firstDate: first.date,
    lastDate: shown.addDays(730).date,
  );
  if (picked != null) {
    await cubit.reschedule(khatma.id, DayKey.fromWallClock(picked));
  }
}

/// Returns whether it was deleted.
Future<bool> deleteKhatma(
  BuildContext context,
  KhatmaCubit cubit,
  Khatma khatma,
) async {
  final l10n = context.l10n;
  final sure = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(l10n.khatmaDeleteTitle(khatmaName(context, khatma))),
      content: Text(l10n.khatmaDeleteBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(dialog).colorScheme.error,
          ),
          onPressed: () => Navigator.of(dialog).pop(true),
          child: Text(l10n.khatmaDelete),
        ),
      ],
    ),
  );
  return sure == true && await cubit.delete(khatma.id);
}

/// After missed days: spread what is left, or finish later at the planned pace.
Future<void> adjustKhatma(
  BuildContext context,
  KhatmaCubit cubit,
  Khatma khatma,
  KhatmaCatchUp catchUp,
) async {
  final extend = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => _AdjustSheet(
      catchUp: catchUp,
      canSpread: !khatma.endDay.isBefore(cubit.state.today!),
    ),
  );
  if (extend == null) return;
  await cubit.reschedule(
    khatma.id,
    extend ? catchUp.extendedEnd : khatma.endDay,
  );
}

class _AdjustSheet extends StatefulWidget {
  const _AdjustSheet({required this.catchUp, required this.canSpread});

  final KhatmaCatchUp catchUp;

  /// False once the last day has passed: there are no days left to spread over.
  final bool canSpread;

  @override
  State<_AdjustSheet> createState() => _AdjustSheetState();
}

class _AdjustSheetState extends State<_AdjustSheet> {
  late bool _extend = !widget.canSpread;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = widget.catchUp;
    return SingleChildScrollView(
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KhatmaLargeTitle(l10n.khatmaAdjustTitle, size: 28),
              Text(
                '${khatmaBehind(context, c)}. ${l10n.khatmaAdjustBody}',
                style: TextStyle(
                  height: 1.6,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              KhatmaGroup(
                children: [
                  if (widget.canSpread)
                    KhatmaRow(
                      title: l10n.khatmaSpread,
                      subtitle: l10n.khatmaSpreadHint(
                        l10n.khatmaPages(c.spreadWird),
                      ),
                      selected: !_extend,
                      onTap: () => setState(() => _extend = false),
                    ),
                  KhatmaRow(
                    title: l10n.khatmaExtend(c.extraDays),
                    subtitle: l10n.khatmaExtendHint(
                      l10n.khatmaPages(c.extendedWird),
                    ),
                    selected: _extend,
                    onTap: () => setState(() => _extend = true),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              KhatmaButton(
                label: l10n.khatmaSave,
                onTap: () => Navigator.of(context).pop(_extend),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "You missed 3 days", or that the last day has passed.
String khatmaBehind(BuildContext context, KhatmaCatchUp catchUp) =>
    catchUp.missedDays == 0
    ? context.l10n.khatmaOverdue
    : context.l10n.khatmaMissed(catchUp.missedDays);

/// Asks for one line: a name, or (with [page]) a page number.
class _AskDialog extends StatefulWidget {
  const _AskDialog({
    required this.title,
    this.note,
    this.initial = '',
    this.hint,
    this.maxLength,
    this.page = false,
  });

  final String title;
  final String? note;
  final String initial;
  final String? hint;
  final int? maxLength;
  final bool page;

  @override
  State<_AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<_AskDialog> {
  late final _text = TextEditingController(text: widget.initial);
  bool _wrong = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    // Arabic-Indic digits are numbers too.
    final text = !widget.page
        ? _text.text
        : _text.text.replaceAllMapped(
            RegExp('[٠-٩]'),
            (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
          );
    if (widget.page) {
      final page = int.tryParse(text);
      if (page == null || page < 1 || page > KhatmaProgress.total) {
        setState(() => _wrong = true);
        return;
      }
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.note != null) ...[
            Text(widget.note!),
            const SizedBox(height: AppSpacing.md),
          ],
          TextField(
            controller: _text,
            autofocus: true,
            maxLength: widget.maxLength,
            keyboardType: widget.page ? TextInputType.number : null,
            inputFormatters: [
              if (widget.page)
                FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩]')),
              if (widget.page) LengthLimitingTextInputFormatter(3),
            ],
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              hintText: widget.hint,
              counterText: '',
              errorMaxLines: 3,
              errorText: _wrong ? l10n.khatmaPageRange : null,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        TextButton(onPressed: _save, child: Text(l10n.khatmaSave)),
      ],
    );
  }
}

/// Pushes a khatma page that shares [cubit].
Future<T?> pushKhatmaPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push(appRoute<T>(builder: (_) => page));
