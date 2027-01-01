import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/verse_video/domain/video_look.dart';

/// The verses of a film: a few of one sura, one after another.
class Passage extends Equatable {
  const Passage(this.sura, this.first, [int? last]) : last = last ?? first;

  final int sura;
  final int first;
  final int last;

  @override
  List<Object?> get props => [sura, first, last];
}

/// The verses that go with each day of [VideoFamily.occasions], numbered as Hafs is.
const occasionPassages = <VideoStyle, List<Passage>>{
  VideoStyle.ramadan: [Passage(2, 183), Passage(2, 185), Passage(2, 186)],
  VideoStyle.friday: [Passage(33, 56)],
  VideoStyle.lastTen: [Passage(97, 1, 3), Passage(44, 3)],
  VideoStyle.eidFitr: [Passage(87, 14, 15), Passage(10, 58)],
};

/// Where today stands among the occasions.
class OccasionDay extends Equatable {
  const OccasionDay({
    this.daysToRamadan,
    this.inRamadan = false,
    this.inLastTen = false,
    this.eid = false,
    this.friday = false,
  });

  /// To the coming Ramadan, by the calendar: the moon may move it a day. Null in Ramadan and Eid, and
  /// where the calendar does not know.
  final int? daysToRamadan;
  final bool inRamadan;
  final bool inLastTen;
  final bool eid;
  final bool friday;

  /// Further than this nobody counts yet.
  static const _countFrom = 99;

  /// The number a film counts down to, or null when there is nothing to count.
  int? get countdown => switch (daysToRamadan) {
    final days? when days > 0 && days <= _countFrom => days,
    _ => null,
  };

  /// The occasion to offer first.
  VideoStyle get nearest => eid
      ? VideoStyle.eidFitr
      : inLastTen
      ? VideoStyle.lastTen
      : friday
      ? VideoStyle.friday
      : inRamadan || countdown != null
      ? VideoStyle.ramadan
      : VideoStyle.friday;

  @override
  List<Object?> get props => [daysToRamadan, inRamadan, inLastTen, eid, friday];
}
