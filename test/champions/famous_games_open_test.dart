import 'package:chess_app/champions/champions.dart';
import 'package:chess_app/l10n/strings.dart';
import 'package:chess_app/screens/app_shell.dart';
import 'package:chess_app/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'champion_screens_test.dart' show fakeEngine;

Widget _app() => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: supportedAppLocales,
      home: const AppShell(),
    );

void main() {
  testWidgets('from the tab bar: champion, then a famous game opens', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app());
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Champions').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paul Morphy'));
    await tester.pumpAndSettle();
    final game = champions.first.games.first;
    expect(find.text(game.title), findsOneWidget);
    await tester.tap(find.text(game.title));
    await tester.pumpAndSettle();
    expect(find.text('Start the replay'), findsOneWidget);
    expect(fakeEngine, isNotNull);
  });
}
