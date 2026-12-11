import 'dart:convert';

import 'package:mynewapp/features/adhkar/domain/adhkar.dart';

/// Reads `assets/adhkar/adhkar.json` (built by `tool/build_adhkar.py`) once and keeps it.
class AssetAdhkarRepository implements AdhkarRepository {
  AssetAdhkarRepository({required this.loadString});

  static const path = 'assets/adhkar/adhkar.json';

  final Future<String> Function(String path) loadString;

  Future<Map<AdhkarCategory, List<Dhikr>>>? _loaded;

  @override
  Future<Map<AdhkarCategory, List<Dhikr>>> load() =>
      _loaded ??= _read().catchError((Object error) {
        _loaded = null;
        throw error;
      });

  Future<Map<AdhkarCategory, List<Dhikr>>> _read() async =>
      parseAdhkar(await loadString(path));
}

/// Turns the bundled JSON into adhkar. Categories the app does not know are skipped; a dhikr
/// without words or with a count below 1 is an error in the data, not something to show.
Map<AdhkarCategory, List<Dhikr>> parseAdhkar(String source) {
  final json = jsonDecode(source) as Map<String, dynamic>;
  final byName = {for (final c in AdhkarCategory.values) c.name: c};
  final result = <AdhkarCategory, List<Dhikr>>{};
  for (final category in json['categories'] as List<dynamic>) {
    final map = category as Map<String, dynamic>;
    final key = byName[map['id']];
    if (key == null) continue;
    result[key] = [
      for (final item in map['items'] as List<dynamic>)
        _dhikr(item as Map<String, dynamic>),
    ];
  }
  return result;
}

Dhikr _dhikr(Map<String, dynamic> item) {
  final text = item['text'] as String;
  final count = item['count'] as int;
  if (text.trim().isEmpty || count < 1) {
    throw FormatException('Bad dhikr: $item');
  }
  String? optional(String key) {
    final value = item[key] as String?;
    return value == null || value.trim().isEmpty ? null : value;
  }

  return Dhikr(
    text: text,
    count: count,
    note: optional('note'),
    translation: optional('translation'),
    virtue: optional('virtue'),
    virtueEn: optional('virtueEn'),
    reference: optional('reference'),
    referenceEn: optional('referenceEn'),
  );
}
