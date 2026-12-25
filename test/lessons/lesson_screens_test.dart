import 'package:chessground/chessground.dart';
import 'package:chess_app/lessons/bot_explainer.dart';
import 'package:chess_app/lessons/lessons.dart';
import 'package:chess_app/lessons/progress_store.dart';
import 'package:chess_app/screens/learn_screen.dart';
import 'package:chess_app/screens/lesson_screen.dart';
import 'package:chess_app/theme.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home) => MaterialApp(
      theme: buildTheme(Brightness.light),
      home: home,
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('progress keeps the best stars', () async {
    await ProgressStore.instance.record('s1-board', 2);
    await ProgressStore.instance.record('s1-board', 1);
    var p = await ProgressStore.instance.load();
    expect(p['s1-board'], 2);
    await ProgressStore.instance.record('s1-board', 3);
    p = await ProgressStore.instance.load();
    expect(p['s1-board'], 3);
    expect(nextLesson(p)!.id, isNot('s1-board'));
  });

  testWidgets('learning map lists the stages and marks the next lesson', (tester) async {
    await tester.pumpWidget(_app(const LearnScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Stage 1'), findsOneWidget);
    expect(find.text('The board'), findsOneWidget);
    expect(find.textContaining('Up next'), findsOneWidget);
  });

  testWidgets('the board lesson: teach, tap the squares, finish with stars', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final lesson = lessonById('s1-board')!;
    await tester.pumpWidget(_app(LessonScreen(lesson: lesson)));
    await tester.pumpAndSettle();
    expect(find.text('Try it'), findsOneWidget);
    await tester.tap(find.text('Try it'));
    await tester.pumpAndSettle();
    expect(find.text('Tap the square e4.'), findsOneWidget);
    expect(find.text('Hint'), findsOneWidget);

    // Tap the board at the right squares: the board is drawn with white at the bottom.
    final board = find.byType(Chessboard);
    final rect = tester.getRect(board);
    final sq = rect.width / 8;
    Offset at(String name) {
      final file = name.codeUnitAt(0) - 97;
      final rank = int.parse(name[1]) - 1;
      return Offset(rect.left + sq * (file + 0.5), rect.bottom - sq * (rank + 0.5));
    }

    for (final name in ['e4', 'a1', 'd5', 'h8']) {
      await tester.tapAt(at(name));
      await tester.pumpAndSettle();
    }
    expect(find.text('Continue'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Tap the square c6.'), findsOneWidget);
    for (final name in ['c6', 'g2', 'f7']) {
      await tester.tapAt(at(name));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Lesson complete'), findsOneWidget);
    expect(find.textContaining('Next:'), findsOneWidget);
    final saved = await ProgressStore.instance.load();
    expect(saved['s1-board'], 3);
  });

  group('bot explainer', () {
    Position start() => Chess.initial;
    String say(String fen, String uci) {
      final p = Chess.fromSetup(Setup.parseFen(fen));
      return explainBotMove(p, Move.parse(uci)!);
    }

    test('develops a knight', () {
      expect(say('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1', 'g1f3'),
          contains('knight'));
    });

    test('centre pawn', () {
      expect(say('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1', 'e2e4'),
          contains('centre'));
    });

    test('capture and checkmate', () {
      expect(
          say('rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2', 'e4d5'),
          contains('took your pawn'));
      expect(
          say('rnbqkbnr/pppp1ppp/8/4p3/6P1/5P2/PPPPP2P/RNBQKBNR b KQkq - 0 2', 'd8h4'),
          contains('checkmate'));
    });

    test('never throws on a plain move', () {
      expect(say('8/8/8/8/8/8/8/R3K2k w - - 0 1', 'a1a5'), contains('rook'));
      expect(start().turn, Side.white);
    });
  });
}
