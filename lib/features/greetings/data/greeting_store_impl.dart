import 'package:mynewapp/core/share/card_format.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GreetingStoreImpl implements GreetingStore {
  const GreetingStoreImpl(this._prefs);

  final SharedPreferences _prefs;

  static const designKey = 'greeting.design';
  static const formatKey = 'greeting.format';
  static const fromKey = 'greeting.from';

  @override
  GreetingChoice load() {
    // A value of another type or an unknown name falls back to the default.
    T? named<T extends Enum>(List<T> values, String key) {
      final name = _prefs.get(key);
      return values.where((v) => v.name == name).firstOrNull;
    }

    final from = _prefs.get(fromKey);
    const start = GreetingChoice();
    return GreetingChoice(
      design: named(GreetingDesign.values, designKey) ?? start.design,
      format: named(CardFormat.values, formatKey) ?? start.format,
      from: from is String ? from : start.from,
    );
  }

  @override
  Future<void> save(GreetingChoice choice) async {
    await _prefs.setString(designKey, choice.design.name);
    await _prefs.setString(formatKey, choice.format.name);
    await _prefs.setString(fromKey, choice.from);
  }

  @override
  Future<void> clear() async {
    for (final key in [designKey, formatKey, fromKey]) {
      await _prefs.remove(key);
    }
  }
}
