import 'package:mynewapp/features/quran/domain/recitation_library.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrefsRecitationDownloadsStore implements RecitationDownloadsStore {
  PrefsRecitationDownloadsStore(this._prefs);

  final SharedPreferences _prefs;

  static const _keepKey = 'recitations.keepListened';
  static const _dataKey = 'recitations.mobileData';
  static const _queueKey = 'recitations.queue';
  static const _checkedKey = 'recitations.checkedAt';

  T? _read<T>(T? Function() get) {
    try {
      return get();
    } on Object {
      return null;
    }
  }

  @override
  bool get keepListened => _read(() => _prefs.getBool(_keepKey)) ?? false;

  @override
  Future<void> setKeepListened(bool on) => _prefs.setBool(_keepKey, on);

  @override
  bool get mobileData => _read(() => _prefs.getBool(_dataKey)) ?? false;

  @override
  Future<void> setMobileData(bool on) => _prefs.setBool(_dataKey, on);

  @override
  List<RecitationJob> get queue => [
    for (final job
        in _read(() => _prefs.getStringList(_queueKey)) ?? const <String>[])
      if (job.split(':').map(int.tryParse).toList() case [
        final int reciter,
        final int sura,
        ...final rest,
      ] when sura >= 1 && sura <= 114)
        RecitationJob(reciter, sura, verse: rest.firstOrNull),
  ];

  @override
  Future<void> setQueue(List<RecitationJob> queue) =>
      _prefs.setStringList(_queueKey, [
        for (final RecitationJob(:reciterId, :sura, :verse) in queue)
          verse == null ? '$reciterId:$sura' : '$reciterId:$sura:$verse',
      ]);

  @override
  DateTime? get checkedAt {
    final at = _read(() => _prefs.getInt(_checkedKey));
    return at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
  }

  @override
  Future<void> setCheckedAt(DateTime at) =>
      _prefs.setInt(_checkedKey, at.millisecondsSinceEpoch);

  @override
  Future<void> clear() async {
    for (final key in [_keepKey, _dataKey, _queueKey, _checkedKey]) {
      await _prefs.remove(key);
    }
  }
}
