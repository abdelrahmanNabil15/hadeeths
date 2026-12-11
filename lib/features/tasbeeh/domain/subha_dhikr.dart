/// The words said with the subha: the tasbih after the prayer, as taught in Sahih Muslim (597) and
/// given in "Hisn al-Muslim" by Sa'id ibn Ali ibn Wahf al-Qahtani (what to say after the prayer,
/// dhikr 4). The Arabic is copied from that text as published; the only change is that the "wa"
/// ("and") joining the three phrases is left off when each is shown on its own. The English is the
/// book's English edition.
///
/// This is the one file of the counter with religious text in it, so the text is easy to check
/// against its source and nothing else in the feature can add words of its own.
enum SubhaDhikr {
  tasbih(arabic: 'سُبْحَانَ اللَّهِ', english: 'How perfect Allah is'),
  tahmid(arabic: 'الْحَمْدُ لِلَّهِ', english: 'All praise is for Allah'),
  takbir(arabic: 'اللَّهُ أَكْبَرُ', english: 'Allah is the greatest'),
  tahleel(
    arabic:
        'لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
    english:
        'None has the right to be worshipped except Allah, alone, without partner, to Him belongs '
        'all sovereignty and praise and He is over all things omnipotent.',
  );

  const SubhaDhikr({required this.arabic, required this.english});

  final String arabic;
  final String english;

  /// The hadith number in Sahih Muslim, shown under the text as its source.
  static const muslimNumber = 597;

  /// What to say with the next bead, after [count] taps: thirty-three of each of the first three in
  /// turn, and with a target of 100 the hundredth is the tahleel that completes it.
  static SubhaDhikr next({required int count, int? target}) {
    if (target == 100 && count % 100 == 99) return tahleel;
    final inRound = target == 100 ? count % 100 : count;
    return values[(inRound ~/ 33) % 3];
  }
}
