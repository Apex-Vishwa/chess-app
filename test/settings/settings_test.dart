import 'package:chess_app/l10n/strings.dart';
import 'package:chess_app/main.dart';
import 'package:chess_app/screens/settings_screen.dart';
import 'package:chess_app/screens/placement_screen.dart';
import 'package:chess_app/settings/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('every key has a non-empty text in all six languages', () {
    expect(appLanguages.length, 6);
    for (final key in translationKeys) {
      final row = translationRow(key);
      expect(row.length, translationColumns, reason: key);
      for (final text in row) {
        expect(text.trim(), isNotEmpty, reason: key);
      }
    }
  });

  test('placeholders match the English text in every language', () {
    final re = RegExp(r'\{(\w+)\}');
    for (final key in translationKeys) {
      final row = translationRow(key);
      final want = re.allMatches(row.first).map((m) => m.group(1)).toSet();
      for (final text in row) {
        expect(re.allMatches(text).map((m) => m.group(1)).toSet(), want, reason: key);
      }
    }
  });

  test('translate fills placeholders and falls back to English', () {
    expect(translate('movesPlayed', 'en', args: {'n': 5}), contains('5'));
    expect(translate('againstBot', 'es', args: {'name': 'Maya'}), contains('Maya'));
    expect(translate('tagline', 'xx'), translate('tagline', 'en'));
  });

  test('settings are saved and loaded', () async {
    SharedPreferences.setMockInitialValues({});
    final a = AppSettings();
    await a.load();
    expect(a.themeMode, ThemeMode.system);
    expect(a.language, isNull);
    await a.update(themeMode: ThemeMode.dark, language: 'hi', boardId: 'contrast', haptics: false);
    final b = AppSettings();
    await b.load();
    expect(b.themeMode, ThemeMode.dark);
    expect(b.language, 'hi');
    expect(b.boardId, 'contrast');
    expect(b.haptics, false);
    await b.update(clearLanguage: true);
    final c = AppSettings();
    await c.load();
    expect(c.language, isNull);
  });

  test('placement skips only whole stages in order', () {
    expect(stagesSkipped([true, true, true, true, true, true]), 3);
    expect(stagesSkipped([true, true, true, false, true, true]), 1);
    expect(stagesSkipped([true, false, true, true, true, true]), 0);
    expect(stagesSkipped([false, false, true, true]), 0);
  });

  for (final lang in appLanguages) {
    testWidgets('settings screen opens in ${lang.code}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final s = AppSettings();
      await s.update(language: lang.code);
      await tester.pumpWidget(ChessApp(settings: s));
      await tester.pumpAndSettle();
      await tester.tap(find.text(translate('navSettings', lang.code)));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text(translate('appearance', lang.code)), findsOneWidget);
      expect(find.text(translate('navSettings', lang.code)), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}