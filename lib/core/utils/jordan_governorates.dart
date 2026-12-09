/// Shipping is priced per governorate only: the 12 Jordan governorates, one
/// fee each, no sub-areas (owner decision 2026-12-08, backend U4).
///
/// [name] is the area name the shipping zones use (`shipping_zones.name`,
/// the SPEX name). It is what the API expects as the address `city`, so it
/// is never translated; only the label is.
class JordanGovernorate {
  const JordanGovernorate({
    required this.name,
    required this.ar,
    required this.en,
    this.aliases = const [],
  });

  final String name;
  final String ar;
  final String en;

  /// Other spellings customers, older app versions or map lookups use.
  final List<String> aliases;

  String label({required bool isArabic}) => isArabic ? ar : en;
}

abstract final class JordanGovernorates {
  /// Same names and order as the backend (`modules/shipping/governorates.ts`)
  /// and the website (`utils/governorates.js`).
  static const List<JordanGovernorate> all = [
    JordanGovernorate(
      name: 'Amman Governorate',
      ar: 'عمّان',
      en: 'Amman',
      aliases: ['Amman', 'عمان', 'العاصمة', 'Capital'],
    ),
    JordanGovernorate(
      name: 'Irbid',
      ar: 'إربد',
      en: 'Irbid',
      aliases: ['Irbid Governorate', 'اربد'],
    ),
    JordanGovernorate(
      name: 'Zarqa Governorate',
      ar: 'الزرقاء',
      en: 'Zarqa',
      aliases: ['Zarqa', 'Zarka', 'الزرقا'],
    ),
    JordanGovernorate(
      name: 'Balqa Governorate',
      ar: 'البلقاء',
      en: 'Balqa',
      aliases: ['Balqa', 'Al Balqa', 'Salt', 'السلط'],
    ),
    JordanGovernorate(
      name: 'Mafraq Governorate',
      ar: 'المفرق',
      en: 'Mafraq',
      aliases: ['Mafraq'],
    ),
    JordanGovernorate(
      name: 'Jerash Governorate',
      ar: 'جرش',
      en: 'Jerash',
      aliases: ['Jerash', 'Jarash'],
    ),
    JordanGovernorate(
      name: 'Ajloun Governorate',
      ar: 'عجلون',
      en: 'Ajloun',
      aliases: ['Ajloun', 'Ajlun'],
    ),
    JordanGovernorate(
      name: 'Madaba Governorate',
      ar: 'مادبا',
      en: 'Madaba',
      aliases: ['Madaba', 'مأدبا'],
    ),
    JordanGovernorate(
      name: 'Karak Governorate',
      ar: 'الكرك',
      en: 'Karak',
      aliases: ['Karak', 'Al Karak'],
    ),
    JordanGovernorate(
      name: 'Tafilah Governorate',
      ar: 'الطفيلة',
      en: 'Tafilah',
      aliases: ['Tafilah', 'Tafila'],
    ),
    JordanGovernorate(
      name: "Ma'an Governorate",
      ar: 'معان',
      en: "Ma'an",
      aliases: ["Ma'an", 'Maan'],
    ),
    JordanGovernorate(
      name: 'Aqaba Governorate',
      ar: 'العقبة',
      en: 'Aqaba',
      aliases: ['Aqaba'],
    ),
  ];

  /// Lower case, no Arabic diacritics/tatweel, one alef/ta-marbuta form, no
  /// "governorate"/"محافظة", no punctuation (same rule as the backend).
  static String normalize(String? value) {
    if (value == null) return '';
    return value
        .toLowerCase()
        .replaceAll(RegExp('[ً-ْـ]'), '')
        .replaceAll(RegExp('[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'\bgovernorate\b|محافظه'), ' ')
        .replaceAll(RegExp(r"['’`()\-_,.]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static final Map<String, JordanGovernorate> _byAlias = () {
    final map = <String, JordanGovernorate>{};
    for (final governorate in all) {
      for (final spelling in [
        governorate.name,
        governorate.ar,
        governorate.en,
        ...governorate.aliases,
      ]) {
        map[normalize(spelling)] = governorate;
      }
    }
    return map;
  }();

  /// The governorate a city / zone name means, or null.
  static JordanGovernorate? find(String? value) {
    final key = normalize(value);
    return key.isEmpty ? null : _byAlias[key];
  }

  /// [city] in the app's language when it is a governorate; anything else
  /// (an address saved before U4) is shown as it is.
  static String label(String city, {required bool isArabic}) =>
      find(city)?.label(isArabic: isArabic) ?? city.trim();

  /// The name to send as `city` for [city]: the governorate's zone name
  /// when it is one ("عمان" -> "Amman Governorate"), else [city] trimmed.
  static String zoneNameFor(String city) => find(city)?.name ?? city.trim();

  /// The governorate choices from `GET /shipping/zones`: active zones only
  /// (a missing `isActive` means active, as on servers before U4), in the
  /// usual governorate order. Empty when the list has no usable zone.
  static List<String> namesFromZones(List<Map<String, dynamic>> zones) {
    final names = <String>[];
    for (final zone in zones) {
      if (zone['isActive'] == false) continue;
      final name = zone['name']?.toString().trim() ?? '';
      if (name.isNotEmpty && !names.contains(name)) names.add(name);
    }
    int order(String name) {
      final index = all.indexOf(find(name) ?? const _Unknown());
      return index < 0 ? all.length : index;
    }

    names.sort((a, b) {
      final byOrder = order(a).compareTo(order(b));
      return byOrder != 0 ? byOrder : a.compareTo(b);
    });
    return names;
  }

  /// Built-in list used when the zones cannot be read.
  static List<String> get fallbackNames => [
    for (final governorate in all) governorate.name,
  ];
}

class _Unknown extends JordanGovernorate {
  const _Unknown() : super(name: '', ar: '', en: '');
}
