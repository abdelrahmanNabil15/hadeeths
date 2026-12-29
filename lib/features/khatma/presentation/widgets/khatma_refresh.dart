import 'package:flutter/widgets.dart';
import 'package:mynewapp/features/khatma/presentation/state/khatma_cubit.dart';

/// Reads the khatmas again when its page is shown again: pages are counted in the mushaf, in
/// another section, while this page waits under it.
class KhatmaRefresh extends StatefulWidget {
  const KhatmaRefresh({super.key, required this.cubit, required this.child});

  final KhatmaCubit cubit;
  final Widget child;

  @override
  State<KhatmaRefresh> createState() => _KhatmaRefreshState();
}

class _KhatmaRefreshState extends State<KhatmaRefresh> {
  bool _shown = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown && !_shown) widget.cubit.load();
    _shown = shown;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
