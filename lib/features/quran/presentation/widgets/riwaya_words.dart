import 'package:flutter/widgets.dart';
import 'package:mynewapp/core/design_system/app_colors.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';
import 'package:mynewapp/features/quran/domain/word_difference.dart';

/// Has the words of a reading that differ from Hafs shown in colour below it, and a tap on one
/// told. Without one above, a page of another reading is all in the colour of the text.
class RiwayaWords extends InheritedWidget {
  const RiwayaWords({
    super.key,
    required this.onWord,
    this.chosen,
    required super.child,
  });

  /// Told the place (a verse of Hafs) and the word tapped.
  final void Function(VerseRef place, WordDifference word) onWord;

  /// The word that is open, marked in the text.
  final (VerseRef, int)? chosen;

  static RiwayaWords? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RiwayaWords>();

  static Color colourOf(BuildContext context, WordChange change) {
    final colors = AppColors.of(context);
    return switch (change) {
      WordChange.word => colors.otherWord,
      WordChange.sound => colors.otherSound,
    };
  }

  @override
  bool updateShouldNotify(RiwayaWords old) => chosen != old.chosen;
}
