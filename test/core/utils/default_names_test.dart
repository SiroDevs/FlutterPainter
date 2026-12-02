import 'package:flutter/widgets.dart';
import 'package:flutter_painter/core/utils/default_names.dart';
import 'package:flutter_painter/l10n/gen/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('systemLocaleFor', () {
    test('chooses the first supported system locale', () {
      final locale = systemLocaleFor([
        const Locale('pl', 'PL'),
        const Locale('ja', 'JP'),
      ]);

      expect(locale, const Locale('ja', 'JP'));
    });

    test('falls back to English when no system locale is supported', () {
      final locale = systemLocaleFor([const Locale('pl', 'PL')]);

      expect(locale, const Locale('en'));
    });
  });

  test('supports every requested language', () {
    final languageCodes = AppLocalizations.supportedLocales
        .map((locale) => locale.languageCode)
        .toSet();

    expect(
      languageCodes,
      containsAll({
        'ar',
        'de',
        'es',
        'fr',
        'hi',
        'id',
        'it',
        'ja',
        'ko',
        'pt',
        'ru',
        'tr',
        'vi',
        'zh',
      }),
    );
  });
}
