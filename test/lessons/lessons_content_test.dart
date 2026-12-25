import 'package:chess_app/lessons/exercise.dart';
import 'package:chess_app/lessons/free_play.dart';
import 'package:chess_app/lessons/lessons.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lesson ids are unique and every stage has lessons', () {
    final ids = allLessons.map((l) => l.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final s in stages) {
      expect(lessonsOfStage(s.number), isNotEmpty);
    }
  });

  for (final lesson in allLessons) {
    group(lesson.id, () {
      test('has teaching text and either exercises or a game', () {
        expect(lesson.teach, isNotEmpty);
        if (lesson.kind == LessonKind.practice) {
          expect(lesson.exercises, isNotEmpty);
        }
      });

      if (lesson.demoFen != null && lesson.demoFen!.contains(' ')) {
        test('demo position is legal', () {
          Chess.fromSetup(Setup.parseFen(lesson.demoFen!));
        });
      }
      for (final arrow in lesson.demoArrows) {
        test('demo arrow $arrow is two squares', () {
          expect(Move.parse(arrow), isNotNull);
        });
      }

      for (var i = 0; i < lesson.exercises.length; i++) {
        final exercise = lesson.exercises[i];
        test('exercise ${i + 1} can be solved', () async {
          switch (exercise) {
            case TapExercise():
              final run = exercise.start() as TapRun;
              for (final t in exercise.targets) {
                run.onTap(t);
              }
              expect(run.done, isTrue);
            case CollectExercise():
              final run = exercise.start() as CollectRun;
              var guard = 0;
              while (!run.done && guard++ < 40) {
                run.hint();
                final h = run.hintView!;
                run.hint();
                run.hint(); // level 3 has the move
                final view = run.hintView!;
                expect(view.piece, isNotNull, reason: 'a hint is always available');
                await run.onMove(NormalMove(from: view.piece!, to: view.target!));
                run.hintView = null;
                expect(h.level, 1);
              }
              expect(run.done, isTrue, reason: 'every star can be reached');
            case RulesExercise():
              final run = exercise.start() as RulesRun;
              // The exercise position is legal (constructed in start) and has
              // a hint move that really solves it.
              var guard = 0;
              while (!run.done && guard++ < 12) {
                final m = exercise.goal.hintMove(run.position, exercise.opponent, userMoves: run.userMoves);
                expect(m, isNotNull, reason: 'a solution exists from ${run.fen}');
                await run.onMove(m!);
              }
              expect(run.done, isTrue, reason: 'following the hints solves it');
              expect(run.starsEarned, 3);
          }
        });
      }
    });
  }

  group('free play movement', () {
    test('a rook slides but is stopped by its own pieces', () {
      final b = Board.parseFen('8/8/8/8/8/8/P7/R7');
      final m = freeMoves(b, Square.fromName('a1'));
      expect(m, contains(Square.fromName('h1')));
      expect(m, isNot(contains(Square.fromName('a2')))); // own pawn
      expect(m, isNot(contains(Square.fromName('a3')))); // cannot jump
    });

    test('a knight jumps', () {
      final b = Board.parseFen('8/8/8/8/8/8/5PPP/5BNR');
      final m = freeMoves(b, Square.fromName('g1'));
      expect(m, containsAll([Square.fromName('f3'), Square.fromName('h3'), Square.fromName('e2')]));
    });

    test('a pawn pushes, takes diagonally and cannot take straight ahead', () {
      final b = Board.parseFen('8/8/4p3/3p4/4P3/8/8/8');
      final m = freeMoves(b, Square.fromName('e4'));
      expect(m, {Square.fromName('e5'), Square.fromName('d5')});
    });

    test('a pawn on its first square may go two', () {
      final b = Board.parseFen('8/8/8/8/8/8/3P4/8');
      expect(freeMoves(b, Square.fromName('d2')),
          {Square.fromName('d3'), Square.fromName('d4')});
    });
  });

  group('exercise behaviour', () {
    test('a wrong move in a rules exercise snaps back and counts', () async {
      final ex = allLessons.firstWhere((l) => l.id == 's2-values').exercises.first
          as RulesExercise;
      final run = ex.start() as RulesRun;
      final start = run.fen;
      await run.onMove(NormalMove(from: Square.fromName('c3'), to: Square.fromName('b5')));
      expect(run.done, isFalse);
      expect(run.mistakes, 1);
      expect(run.fen, start);
      expect(run.message, contains('rook'));
      await run.onMove(NormalMove(from: Square.fromName('c3'), to: Square.fromName('d5')));
      expect(run.done, isTrue);
      expect(run.starsEarned, 2);
    });

    test('hints get more specific and cost stars', () {
      final ex = allLessons.firstWhere((l) => l.id == 's2-values').exercises.first
          as RulesExercise;
      final run = ex.start();
      run.hint();
      expect(run.hintView!.level, 1);
      expect(run.hintView!.piece, Square.fromName('c3'));
      expect(run.hintView!.target, isNull);
      run.hint();
      expect(run.hintView!.target, Square.fromName('d5'));
      run.hint();
      expect(run.hintView!.level, 3);
      run.hint(); // no level 4
      expect(run.hintsUsed, 3);
      expect(run.starsEarned, 1);
    });

    test('stalemate is called out in the checkmate lesson', () async {
      final ex = allLessons.firstWhere((l) => l.id == 's1-draws').exercises.single
          as RulesExercise;
      final run = ex.start() as RulesRun;
      await run.onMove(NormalMove(from: Square.fromName('c1'), to: Square.fromName('c7')));
      expect(run.message, contains('stalemate'));
      expect(run.done, isFalse);
    });

    test('tapping the wrong square explains where the right one is', () {
      final run = TapExercise('x', targets: ['e4']).start() as TapRun;
      run.onTap(Square.fromName('e5'));
      expect(run.message, contains('e5'));
      expect(run.mistakes, 1);
      run.onTap(Square.fromName('e4'));
      expect(run.done, isTrue);
    });

    test('losing the queen to the king ends the attempt gently', () async {
      final ex = allLessons.firstWhere((l) => l.id == 's2-queen-mate').exercises.last
          as RulesExercise;
      final run = ex.start() as RulesRun;
      // Put the queen next to the black king, where it can be taken.
      await run.onMove(NormalMove(from: Square.fromName('h2'), to: Square.fromName('b2')));
      // Whatever happens, the exercise never ends in a loss that counts.
      expect(run.done, isFalse);
    });
  });
}
