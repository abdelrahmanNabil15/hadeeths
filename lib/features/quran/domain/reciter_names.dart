import 'package:mynewapp/features/quran/domain/sura_recitations.dart';

/// Quran Foundation names its reciters in English only; these are the names they are known by in both
/// languages.
abstract final class ReciterNames {
  static const _known = <String, (String, String)>{
    'abdulbasetabdulsamad': ('عبد الباسط عبد الصمد', 'Abdul Basit Abdul Samad'),
    'abdurrahmanassudais': ('عبد الرحمن السديس', 'Abdur-Rahman as-Sudais'),
    'abubakralshatri': ('أبو بكر الشاطري', 'Abu Bakr al-Shatri'),
    'haniarrifai': ('هاني الرفاعي', 'Hani ar-Rifai'),
    'mahmoudkhalilalhusary': ('محمود خليل الحصري', 'Mahmoud Khalil al-Husary'),
    'misharirashidalafasy': ('مشاري راشد العفاسي', 'Mishari Rashid al-Afasy'),
    'mohamedsiddiqalminshawi': (
      'محمد صديق المنشاوي',
      'Mohamed Siddiq al-Minshawi',
    ),
    'saudashshuraym': ('سعود الشريم', 'Saud ash-Shuraym'),
    'mohamedaltablawi': ('محمد الطبلاوي', 'Mohamed al-Tablawi'),
  };

  static final _listed = {
    for (final recitation in SuraRecitations.all)
      _key(recitation.latin): (recitation.arabic, recitation.latin),
  };

  static String _key(String name) =>
      name.toLowerCase().replaceAll(RegExp('[^a-z]'), '');

  static (String, String)? _find(String name) {
    final key = _key(name);
    return _known[key] ?? _listed[key];
  }

  /// [name], as the source gives it, in Arabic; the source's own when it is not a known one.
  static String arabic(String name) => _find(name)?.$1 ?? name;

  static String latin(String name) => _find(name)?.$2 ?? name;

  /// The letter for [name]'s seal: the first of the family name, without its article.
  static String initial(String name) {
    final family = arabic(name).trim().split(RegExp(r'\s+')).last;
    final bare = family.startsWith('ال') ? family.substring(2) : family;
    return bare.isEmpty ? '' : String.fromCharCode(bare.runes.first);
  }
}
