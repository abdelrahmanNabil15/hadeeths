import 'package:equatable/equatable.dart';

/// The pictures a greeting card can have, in the order they are offered.
enum GreetingDesign {
  lanterns,
  arches,
  tent,
  crescent,
  glass,
  sunset,
  ivory,
  light,
}

/// The customary greetings; no other wording is offered.
enum GreetingWords {
  ramadanKareem,
  ramadanMubarak,
  everyYear,
  eidMubarak,
  eidSaid;

  bool get forEid => this == eidMubarak || this == eidSaid;

  /// Those for the time of year first.
  static List<GreetingWords> ordered({required bool eid}) => [
    for (final words in values)
      if (words.forEid == eid) words,
    for (final words in values)
      if (words.forEid != eid) words,
  ];
}

/// The shape of the image: a post, or a phone's whole screen for a status or story.
enum GreetingFormat {
  post(360, 450),
  story(360, 640);

  const GreetingFormat(this.width, this.height);

  /// In logical pixels; the image is three times as large.
  final double width;
  final double height;
}

/// What the user last chose, so the next card starts from it. It stays on the phone.
class GreetingChoice extends Equatable {
  const GreetingChoice({
    this.design = GreetingDesign.lanterns,
    this.format = GreetingFormat.story,
    this.from = '',
  });

  final GreetingDesign design;
  final GreetingFormat format;

  /// The name the card is signed with; empty for none.
  final String from;

  static const longestName = 40;

  GreetingChoice copyWith({
    GreetingDesign? design,
    GreetingFormat? format,
    String? from,
  }) => GreetingChoice(
    design: design ?? this.design,
    format: format ?? this.format,
    from: from ?? this.from,
  );

  @override
  List<Object?> get props => [design, format, from];
}

abstract interface class GreetingStore {
  GreetingChoice load();
  Future<void> save(GreetingChoice choice);
  Future<void> clear();
}
