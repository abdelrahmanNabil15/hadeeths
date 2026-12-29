/// The features that introduce themselves, in the order they are shown on one screen.
enum Tip {
  khatma('khatma'),
  recitation('recitation'),
  riwayat('riwayat'),
  shareVerse('share_verse'),
  qada('qada'),
  greetings('greetings');

  const Tip(this.id);

  /// Saved; never change it.
  final String id;
}

/// Remembers which tips were shown, so each one is shown once.
abstract interface class TipStore {
  bool isSeen(Tip tip);

  Future<void> markSeen(Iterable<Tip> tips);

  /// Forgets them ("Delete all my data").
  Future<void> clear();
}
