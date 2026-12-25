import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chess_app/champions/champions.dart';
import 'package:chess_app/lessons/lessons.dart';
import 'package:chess_app/review/review_models.dart';
import 'package:chess_app/screens/champion_screens.dart';
import 'package:chess_app/theme.dart';

Future<PositionEval> fakeEngine(Position p) async => PositionEval(
      suggestions: [
        Suggestion(
          uci: 'b1c3',
          san: 'Nc3',
          scoreCp: 80,
          lineSan: const ['Nc3'],
          lineUci: const ['b1c3'],
        )
      ],
      scoreCp: 80,
    );

Widget app(Widget home) => MaterialApp(theme: buildTheme(Brightness.light), home: home);

void play(WidgetTester tester, String uci) {
  final board = tester.widget<Chessboard>(find.byType(Chessboard));
  board.onMove!(Move.parse(uci)!, viaDragAndDrop: false);
}

void main() {
  testWidgets('champion list and a champion page', (tester) async {
    await tester.pumpWidget(app(const ChampionsScreen(engine: fakeEngine)));
    expect(find.text('Paul Morphy'), findsOneWidget);
    expect(find.text('Bobby Fischer'), findsOneWidget);
    await tester.tap(find.text('Bobby Fischer'));
    await tester.pumpAndSettle();
    expect(find.text('The Game of the Century'), findsOneWidget);
    expect(find.text('World Championship, game 6'), findsOneWidget);
  });

  testWidgets('replay stops at a key moment and asks for the move', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final game = gameById('morphy-opera')!;
    StudyResult? result;
    await tester.pumpWidget(app(Builder(
      builder: (context) => TextButton(
        onPressed: () async => result = await Navigator.of(context).push(
          MaterialPageRoute<StudyResult>(builder: (_) => GameStudyScreen(game: game, engine: fakeEngine)),
        ),
        child: const Text('open'),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Opera Game'), findsWidgets);
    await tester.tap(find.text('Start the replay'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.text('Next move'));
      await tester.pumpAndSettle();
    }
    // Ply 12 is a key moment: the question appears.
    await tester.tap(find.text('Next move'));
    await tester.pumpAndSettle();
    expect(find.textContaining('What would Morphy play?'), findsOneWidget);

    play(tester, 'a2a3');
    await tester.pumpAndSettle();
    expect(find.textContaining('Not the move'), findsOneWidget);

    play(tester, 'f3b3');
    await tester.pumpAndSettle();
    expect(find.textContaining('Morphy played Qb3'), findsOneWidget);
    expect(find.textContaining("Engine's view"), findsOneWidget);
    await tester.tap(find.text('Continue the game'));
    await tester.pumpAndSettle();
    expect(find.text('Next move'), findsOneWidget);
    expect(find.textContaining('13 of'), findsOneWidget);

    // Leaving early reports no finish.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.finished, isFalse);
    expect(result!.found, 0); // second try does not count as found
    expect(result!.asked, 1);
  });

  testWidgets('guess screen: show me reveals the answer', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(const GuessMoveScreen(engine: fakeEngine)));
    await tester.pumpAndSettle();
    expect(find.textContaining('What would'), findsOneWidget);
    await tester.tap(find.text('Show me'));
    await tester.pumpAndSettle();
    expect(find.text('Next position'), findsOneWidget);
    await tester.tap(find.text('Next position'));
    await tester.pumpAndSettle();
    expect(find.text('Show me'), findsOneWidget);
  });

  test('stage 4 lessons point at real games and stars follow the guesses', () {
    final lessons = allLessons.where((l) => l.stage == 4).toList();
    expect(lessons.length, champions.fold<int>(0, (n, c) => n + c.games.length));
    for (final l in lessons) {
      expect(gameById(l.gameId!), isNotNull, reason: l.id);
      expect(l.kind, LessonKind.champion);
    }
    expect(stages.length, 4);
    expect(const StudyResult(finished: true, found: 3, asked: 4).stars, 3);
    expect(const StudyResult(finished: true, found: 1, asked: 3).stars, 2);
    expect(const StudyResult(finished: true, found: 0, asked: 4).stars, 1);
  });
}