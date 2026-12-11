/// The adhkar the app offers, in the order they are listed.
enum AdhkarCategory { morning, evening, afterPrayer, sleep, waking }

/// One dhikr as published: its words, how many times it is said, and what the source adds.
class Dhikr {
  const Dhikr({
    required this.text,
    required this.count,
    this.note,
    this.translation,
    this.virtue,
    this.virtueEn,
    this.reference,
    this.referenceEn,
  });

  /// The words to say, in Arabic, exactly as the source gives them.
  final String text;

  /// How many times it is said (at least 1).
  final int count;

  /// The source's own instruction that goes with it, such as when to say it.
  final String? note;

  /// The meaning in English.
  final String? translation;

  /// Its virtue, in Arabic and in English, where the source gives one.
  final String? virtue;
  final String? virtueEn;

  /// Where it is narrated and how it is graded, as the source gives it.
  final String? reference;
  final String? referenceEn;

  @override
  bool operator ==(Object other) =>
      other is Dhikr && other.text == text && other.count == count;

  @override
  int get hashCode => Object.hash(text, count);
}

/// The adhkar, read once from the bundled data.
abstract interface class AdhkarRepository {
  Future<Map<AdhkarCategory, List<Dhikr>>> load();
}

/// Which adhkar fit the time of day, by the clock alone: the morning's from 3 until noon, after
/// the prayer in the early afternoon, the evening's from 3 pm, and before sleeping from 9 pm.
AdhkarCategory suggestedAdhkar(DateTime localTime) {
  final hour = localTime.hour;
  if (hour >= 3 && hour < 12) return AdhkarCategory.morning;
  if (hour < 15 && hour >= 12) return AdhkarCategory.afterPrayer;
  if (hour >= 15 && hour < 21) return AdhkarCategory.evening;
  return AdhkarCategory.sleep;
}
