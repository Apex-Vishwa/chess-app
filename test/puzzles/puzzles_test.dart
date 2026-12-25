import 'dart:io' as io;

import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chess_app/puzzles/mistake_store.dart';
import 'package:chess_app/lessons/lessons.dart';
import 'package:chess_app/puzzles/puzzle.dart';
import 'package:chess_app/puzzles/puzzle_run.dart';
import 'package:chess_app/puzzles/puzzle_store.dart';
import 'package:chess_app/review/review_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

const backRank = Puzzle(
  id: 't1',
  fen: '6k1/5ppp/8/8/8/8/5PPP/R5K1 b - - 0 1',
  moves: ['g8h8', 'a1a8'],
  rating: 600,
  themes: ['mateIn1'],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('puzzle parses and validates', () {
    final p = Puzzle.parse('t1,6k1/5ppp/8/8/8/8/5PPP/R5K1 b - - 0 1,g8h8 a1a8,600,mateIn1;backRankMate');
    expect(p, isNotNull);
    expect(p!.themes, ['mateIn1', 'backRankMate']);
    expect(p.isValid, isTrue);
    expect(p.solverMoves, 1);
    expect(Puzzle(id: 'x', fen: backRank.fen, moves: ['a1a8']).isValid, isFalse);
  });

  test('run plays the opponent first, then accepts the right move', () async {
    final run = PuzzleRun(backRank);
    expect(run.userSide, Side.white);
    expect(run.orientation, Side.white);
    expect(run.validMoves, isNotEmpty);
    await run.onMove(const NormalMove(from: Square.a1, to: Square.a7));
    expect(run.mistakes, 1);
    expect(run.done, isFalse);
    await run.onMove(const NormalMove(from: Square.a1, to: Square.a8));
    expect(run.done, isTrue);
    expect(run.result, PuzzleResult.helped);
  });

  test('clean solve, hint makes it helped, give up fails', () async {
    final clean = PuzzleRun(backRank);
    await clean.onMove(const NormalMove(from: Square.a1, to: Square.a8));
    expect(clean.result, PuzzleResult.clean);

    final hinted = PuzzleRun(backRank)..hint();
    expect(hinted.hintView!.piece, Square.a1);
    await hinted.onMove(const NormalMove(from: Square.a1, to: Square.a8));
    expect(hinted.result, PuzzleResult.helped);

    final gave = PuzzleRun(backRank)..giveUp();
    expect(gave.gaveUp, isTrue);
    expect(gave.validMoves, isEmpty);
    expect(gave.result, PuzzleResult.failed);
  });

  test('multi-move puzzle: opponent replies between your moves', () async {
    // White to find Qxh7+ ... use a ladder mate in two instead.
    const p = Puzzle(
      id: 't2',
      fen: '7k/8/8/8/8/8/R7/1R4K1 b - - 0 1',
      moves: ['h8g8', 'a2a7', 'g8f8', 'b1b8'],
    );
    expect(p.isValid, isTrue);
    final run = PuzzleRun(p);
    expect(run.progressLabel, 'Move 1 of 2');
    await run.onMove(const NormalMove(from: Square.a2, to: Square.a7));
    expect(run.done, isFalse);
    expect(run.position.turn, Side.white);
    await run.onMove(const NormalMove(from: Square.b1, to: Square.b8));
    expect(run.done, isTrue);
  });

  test('a different checkmate is accepted', () async {
    const p = Puzzle(
      id: 't3',
      fen: '6k1/5ppp/8/8/8/8/5PPP/R2R2K1 b - - 0 1',
      moves: ['g8h8', 'a1a8'],
    );
    final run = PuzzleRun(p);
    await run.onMove(const NormalMove(from: Square.d1, to: Square.d8));
    expect(run.done, isTrue);
    expect(run.result, PuzzleResult.clean);
  });

  test('store picks near skill, skips solved, moves skill', () async {
    SharedPreferences.setMockInitialValues({});
    final store = PuzzleStore(puzzles: [
      backRank,
      const Puzzle(id: 'hard', fen: '6k1/5ppp/8/8/8/8/5PPP/R5K1 b - - 0 1', moves: ['g8h8', 'a1a8'], rating: 2200, themes: ['pin']),
    ]);
    await store.load();
    expect(store.next(theme: 'pin')!.id, 'hard');
    expect(store.next(theme: 'nothing'), isNull);
    final before = store.skill;
    await store.record(backRank, PuzzleResult.clean);
    expect(store.skill, greaterThan(before));
    expect(store.isSolved('t1'), isTrue);
    expect(store.next()!.id, 'hard');
    await store.record(backRank, PuzzleResult.failed);
    final store2 = PuzzleStore(puzzles: store.puzzles);
    await store2.load();
    expect(store2.solvedCount, 1);
  });

  test('csv loading skips comments and bad lines', () {
    final list = PuzzleStore.parse('# header\nbad line\n${'t1,${backRank.fen},g8h8 a1a8,600,mateIn1'}\n');
    expect(list.length, 1);
  });

  test('mistakes are saved from a review, once', () async {
    SharedPreferences.setMockInitialValues({});
    final store = MistakeStore();
    final pos = Chess.initial;
    const top = Suggestion(uci: 'e2e4', san: 'e4', scoreCp: 30, lineSan: ['e4'], lineUci: ['e2e4']);
    const alt = Suggestion(uci: 'd2d4', san: 'd4', scoreCp: 20, lineSan: ['d4'], lineUci: ['d2d4']);
    const bad = MoveReview(
      ply: 0,
      side: Side.white,
      san: 'f3',
      uci: 'f2f3',
      label: MoveLabel.mistake,
      wasBest: false,
      reason: 'It weakens your king.',
      top: [top, alt],
      winLoss: 20,
    );
    final n = await store.addFromReview(moves: [bad], positions: [pos], human: Side.white);
    expect(n, 1);
    expect(await store.addFromReview(moves: [bad], positions: [pos], human: Side.white), 0);
    expect(await store.addFromReview(moves: [bad], positions: [pos], human: Side.black), 0);
    final p = store.next()!;
    expect(p.alternatives, {'d2d4'});
    final run = PuzzleRun(p);
    await run.onMove(const NormalMove(from: Square.d2, to: Square.d4));
    expect(run.done, isTrue);
    await store.markSolved(p.id);
    final again = MistakeStore();
    await again.load();
    expect(again.count, 1);
    expect(again.next(), isNull);
  });

  test('the shipped library is large, valid and covers every theme', () {
    final list = PuzzleStore.parse(io.File('assets/puzzles/puzzles.csv').readAsStringSync());
    expect(list.length, greaterThan(2500));
    expect(list.every((p) => p.isValid), isTrue);
    expect(list.map((p) => p.id).toSet().length, list.length);
    final store = PuzzleStore(puzzles: list);
    for (final t in puzzleThemes) {
      expect(store.countFor(t.id), greaterThan(100), reason: t.id);
    }
    for (final lesson in allLessons) {
      final theme = lesson.puzzleTheme;
      if (theme != null) expect(themeById(theme), isNotNull, reason: lesson.id);
    }
  });
}