import 'dart:ui';

import 'en.dart';

/// Kullanıcının seçtiği dil. [system] telefonun diline uyar.
enum AppLanguage { system, tr, en }

AppLanguage appLanguageFromCode(String? code) => switch (code) {
      'tr' => AppLanguage.tr,
      'en' => AppLanguage.en,
      _ => AppLanguage.system,
    };

/// Uygulamanın o anki dili. Metinler Türkçe yazılır; İngilizcesi [enStrings]
/// tablosunda Türkçe metin anahtarıyla durur.
class L10n {
  L10n._();

  static bool english = false;

  /// Telefon dili Türkçe ise Türkçe, değilse İngilizce.
  static bool englishFor(AppLanguage choice, Locale device) => switch (choice) {
        AppLanguage.tr => false,
        AppLanguage.en => true,
        AppLanguage.system => device.languageCode != 'tr',
      };

  static void apply(AppLanguage choice, Locale device) {
    english = englishFor(choice, device);
  }

  /// `intl` tarih biçimleri için yerel ayar.
  static String get dateLocale => english ? 'en_US' : 'tr_TR';

  static Locale get locale => english ? const Locale('en') : const Locale('tr');
}

/// Türkçe metni o anki dile çevirir. `{ad}` yer tutucuları [args] ile dolar.
String t(String turkish, [Map<String, Object?> args = const {}]) {
  var text = L10n.english ? (enStrings[turkish] ?? turkish) : turkish;
  args.forEach((key, value) => text = text.replaceAll('{$key}', '$value'));
  return text;
}
