import 'package:flutter/widgets.dart';
import 'de_de.dart';
import 'en_us.dart';
import 'es_es.dart';
import 'fr_fr.dart';
import 'ja_jp.dart';
import 'ko_kr.dart';
import 'pt_pt.dart';
import 'ru_ru.dart';
import 'zh_cn.dart';
import 'zh_tw.dart';

// Keep the indices used by previously saved language preferences.
const languages = [
  (Locale('en', 'US'), 'English', enUS),
  (Locale('zh', 'CN'), '简体中文', zhCN),
  (Locale('zh', 'TW'), '繁體中文', zhTW),
  (Locale('ja', 'JP'), '日本語', jaJP),
  (Locale('ko', 'KR'), '한국어', koKR),
  (Locale('de', 'DE'), 'Deutsch', deDE),
  (Locale('ru', 'RU'), 'Русский', ruRU),
  (Locale('es', 'ES'), 'Español', esES),
  (Locale('pt', 'PT'), 'Português', ptPT),
  (Locale('fr', 'FR'), 'Français', frFR),
];

int systemLanguage(Locale locale) {
  if (locale.languageCode == 'zh') {
    return locale.scriptCode == 'Hant' ||
            ['TW', 'HK', 'MO'].contains(locale.countryCode)
        ? 2
        : 1;
  }
  final i = languages.indexWhere(
    (l) => l.$1.languageCode == locale.languageCode,
  );
  return i < 0 ? 0 : i;
}

extension Translation on BuildContext {
  String tr(String key) {
    final locale = Localizations.localeOf(this);
    return languages[systemLanguage(locale)].$3[key] ?? enUS[key] ?? key;
  }
}
