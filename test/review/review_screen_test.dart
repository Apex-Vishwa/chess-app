import 'package:chess_app/bot/bot_player.dart';
import 'package:chess_app/review/game_reviewer.dart';
import 'package:chess_app/review/review_models.dart';
import 'package:chess_app/screens/review_screen.dart';
import 'package:chess_app/theme.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../bot/fake_engine.dart';

/// A stand-in engine that "likes" the first legal move of every position and
/// scores everything +30 for the side to move.
FakeEngine _engine() {
  Position? current;
  return FakeEngine(onCommand: (c) {
    if (c.startsWith('position fen ')) {
      current = Chess.fromSetup(Setup.parseFen(c.substring('position fen '.length)));
      return const [];
    }
    if (c.startsWith('go')) {
      final p = current!;
      final lines = <String>[];
      var rank = 1;
      for (final e in p.legalMoves.entries) {
        for (final to in e.value.squares) {
          if (rank > 3) break;
          final uci = NormalMove(from: e.key, to: to).uci;
          lines.add('info depth 10 multipv $rank score cp ${30 - rank} pv $uci');
          rank++;
        }
        if (rank > 3) break;
      }
      final first = lines.first.split(' pv ').last;
      return [...lines, 'bestmove $first'];
    }
    return const [];
  });
}

List<Move> _game(List<String> sans) {
  Position p = Chess.initial;
  final moves = <Move>[];
  for (final s in sans) {
    final m = p.parseSan(s)!;
    moves.add(m);
    p = p.play(m);
  }
  return moves;
}

Widget _app(ReviewScreen screen) => MaterialApp(
      theme: buildTheme(Brightness.light),
      home: screen,
    );

void main() {
  Future<void> phone(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  testWidgets('reviews a game, steps through it and tries a what-if',
      (tester) async {
    await phone(tester);
    final player = BotPlayer(_engine());
    await tester.pumpWidget(_app(ReviewScreen(
      moves: _game(['e4', 'e5', 'Nf3', 'Nc6']),
      humanSide: Side.white,
      opponentName: 'Maya',
      reviewerProvider: () async => GameReviewer(player, moveTimeMs: 10),
    )));
    await tester.pumpAndSettle();

    // Finished: summary and the list of moves are there.
    expect(find.text('How the game went'), findsOneWidget);
    expect(find.text('All moves'), findsOneWidget);
    expect(find.text('Start of the game'), findsOneWidget);
    expect(find.text('Maya'), findsOneWidget);

    // Step to the first move.
    await tester.tap(find.bySemanticsLabel('Next move'));
    await tester.pumpAndSettle();
    expect(find.text('You played e4'), findsOneWidget);
    expect(find.textContaining('Best moves for'), findsOneWidget);

    // Tap the engine's best move: it is not the game's move, so a what-if opens.
    await tester.tap(find.text('Best'));
    await tester.pumpAndSettle();
    expect(find.text('What if…'), findsOneWidget);
    expect(find.text('Back to the game'), findsOneWidget);

    // Back to the game: the what-if card goes away.
    await tester.tap(find.text('Back to the game'));
    await tester.pumpAndSettle();
    expect(find.text('What if…'), findsNothing);
    expect(find.text('You played e4'), findsOneWidget);
    expect(find.text('Open your what-if line'), findsOneWidget);

    // The engine thinks every move is fine, so there is nothing to re-try.
    expect(find.textContaining('No mistakes to look at'), findsOneWidget);
  });
  testWidgets('the engine failing shows a try-again message', (tester) async {
    await phone(tester);
    await tester.pumpWidget(_app(ReviewScreen(
      moves: _game(['e4', 'e5']),
      reviewerProvider: () async => throw StateError('no engine'),
    )));
    await tester.pumpAndSettle();
    expect(find.text('The review could not start'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('auto-play walks through the game on its own', (tester) async {
    await phone(tester);
    final player = BotPlayer(_engine());
    await tester.pumpWidget(_app(ReviewScreen(
      moves: _game(['e4', 'e5', 'Nf3']),
      autoPlayInterval: const Duration(milliseconds: 100),
      reviewerProvider: () async => GameReviewer(player, moveTimeMs: 10),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Play the game'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    // It stopped at the end, so the button offers to play again.
    expect(find.bySemanticsLabel('Play the game'), findsOneWidget);
    expect(find.text('White played Nf3'), findsOneWidget);
  });

  test('labels have plain titles', () {
    expect(MoveLabel.mistake.title, 'Mistake');
    expect(MoveLabel.great.title, 'Great move');
  });
}
