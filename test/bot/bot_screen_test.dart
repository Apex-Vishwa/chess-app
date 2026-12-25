import 'package:chess_app/bot/bot_player.dart';
import 'package:chess_app/game/game_setup.dart';
import 'package:chess_app/main.dart';
import 'package:chess_app/screens/play_screen.dart';
import 'package:chess_app/theme.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_engine.dart';

// "·" and "…" written as escapes so no editor or shell can garble them.
const dot = '·';
const ellipsis = '…';

Widget screen(GameSetup setup, BotProvider provider) => MaterialApp(
      theme: buildTheme(Brightness.light),
      home: PlayScreen(setup: setup, botProvider: provider, thinkPause: Duration.zero),
    );

/// A phone-sized, tall window so every button is on screen.
Future<void> phone(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(420, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the bot moves first when the person plays Black', (tester) async {
    await phone(tester);
    final engine = FakeEngine(
        onCommand: (c) => c.startsWith('go') ? ['bestmove e2e4'] : const []);
    await tester.pumpWidget(screen(
      GameSetup.bot(humanSide: Side.black, bot: const BotChoice.fixed(10)),
      () async => BotPlayer(engine),
    ));
    await tester.pumpAndSettle();

    expect(find.text('1. e4'), findsOneWidget);
    expect(find.text('Your move'), findsOneWidget);
    expect(find.text('Level 10'), findsOneWidget);
    expect(find.text('You $dot Black'), findsOneWidget);
  });

  testWidgets('against Maya the person is White and moves first', (tester) async {
    await phone(tester);
    final engine = FakeEngine();
    await tester.pumpWidget(screen(
      GameSetup.bot(humanSide: Side.white, bot: const BotChoice.adaptive()),
      () async => BotPlayer(engine),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Maya'), findsOneWidget);
    expect(find.text('Your move'), findsOneWidget);
    expect(find.text('Moves appear here'), findsOneWidget);
    // The bot must not have been asked for a move.
    expect(engine.sent.any((c) => c.startsWith('go')), isFalse);
  });

  testWidgets('the bot shows it is thinking, then the person can move', (tester) async {
    await phone(tester);
    // The engine takes its time: it only answers when we say so.
    final engine = FakeEngine();
    await tester.pumpWidget(screen(
      GameSetup.bot(humanSide: Side.black, bot: const BotChoice.fixed(10)),
      () async => BotPlayer(engine),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Level 10 is thinking$ellipsis'), findsOneWidget);
    expect(find.text('Thinking$ellipsis'), findsOneWidget);

    engine.emit('bestmove d2d4');
    await tester.pumpAndSettle();
    expect(find.text('1. d4'), findsOneWidget);
    expect(find.text('Your move'), findsOneWidget);
  });

  testWidgets('if the engine cannot start the game says so and nothing crashes',
      (tester) async {
    await phone(tester);
    await tester.pumpWidget(screen(
      GameSetup.bot(humanSide: Side.black, bot: const BotChoice.adaptive()),
      () async => throw StateError('no engine on this phone'),
    ));
    await tester.pumpAndSettle();

    expect(find.text("Maya can't play right now"), findsOneWidget);
    expect(find.textContaining("couldn't start"), findsOneWidget);
  });

  testWidgets('resigning to Maya makes her a little gentler next time', (tester) async {
    await phone(tester);
    await tester.pumpWidget(screen(
      GameSetup.bot(humanSide: Side.white, bot: const BotChoice.adaptive()),
      () async => BotPlayer(FakeEngine()),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Resign'));
    await tester.pumpAndSettle();
    expect(find.text('Resign this game?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Resign'));
    await tester.pumpAndSettle();

    expect(find.text('You resigned. Maya wins.'), findsOneWidget);
    expect(find.text('Maya adjusts a little for your next game.'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('maya_strength'), 600); // 700 start, -100
  });

  testWidgets('a fixed level does not change Maya', (tester) async {
    await phone(tester);
    await tester.pumpWidget(screen(
      GameSetup.bot(humanSide: Side.white, bot: const BotChoice.fixed(3)),
      () async => BotPlayer(FakeEngine()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resign'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Resign'));
    await tester.pumpAndSettle();

    expect(find.text('You resigned. Level 3 wins.'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('maya_strength'), isFalse);
  });

  testWidgets('pass and play keeps its own buttons', (tester) async {
    await phone(tester);
    await tester.pumpWidget(const ChessApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.text('Play a bot'), findsOneWidget);
    expect(find.text('Pass and play'), findsOneWidget);

    await tester.tap(find.text('Pass and play'));
    await tester.pumpAndSettle();
    expect(find.text('Draw'), findsOneWidget);
    expect(find.text('Flip board'), findsOneWidget);
  });

  testWidgets('the bot setup sheet offers Maya or a level', (tester) async {
    await phone(tester);
    await tester.pumpWidget(const ChessApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Play a bot'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play a bot'));
    await tester.pumpAndSettle();

    expect(find.text('Start game'), findsOneWidget);
    expect(find.textContaining('friendly bot'), findsOneWidget);
    await tester.tap(find.text('Pick a level'));
    await tester.pumpAndSettle();
    expect(find.text('Level 3 of 10'), findsOneWidget);
  });
}
