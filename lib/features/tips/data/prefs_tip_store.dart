import 'package:mynewapp/features/tips/domain/tip.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrefsTipStore implements TipStore {
  PrefsTipStore(this._preferences);

  final SharedPreferences _preferences;

  static const storageKey = 'tips_seen_v1';

  List<String> get _seen => _preferences.getStringList(storageKey) ?? const [];

  @override
  bool isSeen(Tip tip) => _seen.contains(tip.id);

  @override
  Future<void> markSeen(Iterable<Tip> tips) async {
    await _preferences.setStringList(storageKey, [
      ...{..._seen, for (final tip in tips) tip.id},
    ]);
  }

  @override
  Future<void> clear() async {
    await _preferences.remove(storageKey);
  }
}
