import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/quran/domain/quran_user_data.dart';

/// What is kept of one reciter on the device.
class KeptRecitation extends Equatable {
  const KeptRecitation({required this.verses, required this.bytes});

  static const none = KeptRecitation(verses: {}, bytes: 0);

  /// How many verses of each sura.
  final Map<int, int> verses;
  final int bytes;

  int get total => verses.values.fold(0, (sum, n) => sum + n);

  @override
  List<Object?> get props => [verses, bytes];
}

/// Recordings kept in the app's own private storage, a file for each verse. They are kept because
/// the user asked, by downloading them or by choosing to keep what they listen to, and until they
/// remove them; the files themselves are never
/// shared out of the app: a verse film carries the recitation as part of it (docs/VERSE_VIDEO.md).
abstract interface class RecitationLibrary {
  /// Reads what is kept; the rest answers "nothing" until it is done. Safe to call again.
  Future<void> open();

  /// By reciter.
  Map<int, KeptRecitation> get kept;

  /// The file of [verse], if it is kept.
  Uri? find(int reciterId, VerseRef verse);

  /// Whether what is kept of [verse] came from [source]; false when nothing is.
  bool isFrom(int reciterId, VerseRef verse, Uri source);

  /// Downloads [source] and keeps it as [verse]; returns its file. Throws a `Failure` when it
  /// cannot be had, or a [RecitationStorageException] when it cannot be stored.
  Future<Uri> keep(int reciterId, VerseRef verse, Uri source);

  /// The same, to be heard now and not kept: [source] is a part of a longer recording, and only
  /// that part is fetched.
  Future<Uri> borrow(int reciterId, VerseRef verse, Uri source);

  Future<void> removeVerse(int reciterId, VerseRef verse);

  /// Removes [sura], or everything of the reciter.
  Future<void> remove(int reciterId, {int? sura});

  Future<void> clear();
}

/// The device would not take the file: most often because it is full.
class RecitationStorageException implements Exception {
  const RecitationStorageException();
}

/// What the user chose about downloads, and what is still to be downloaded.
abstract interface class RecitationDownloadsStore {
  /// Whether verses listened to are kept.
  bool get keepListened;
  Future<void> setKeepListened(bool on);

  /// Whether downloads may use a connection that is paid for by the megabyte.
  bool get mobileData;
  Future<void> setMobileData(bool on);

  /// Suras still to be downloaded, in order.
  List<RecitationJob> get queue;
  Future<void> setQueue(List<RecitationJob> queue);

  /// When what is kept was last compared with the source.
  DateTime? get checkedAt;
  Future<void> setCheckedAt(DateTime at);

  Future<void> clear();
}

/// A sura, or one verse of it, to download.
class RecitationJob extends Equatable {
  const RecitationJob(this.reciterId, this.sura, {this.verse});

  final int reciterId;
  final int sura;
  final int? verse;

  @override
  List<Object?> get props => [reciterId, sura, verse];
}
