import 'package:chess_app/bot/uci.dart';
import 'package:chess_app/review/game_reviewer.dart';
import 'package:chess_app/review/review_models.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';

Position _play(List<String> sans) {
  Position p = Chess.initial;
  for (final s in sans) {
    p = p.play(p.parseSan(s)!);
  }
  return p;
}

UciInfo _line(Position p, List<String> sans, int score, {int rank = 1}) {
  Position cur = p;
  final ucis = <String>[];
  for (final s in sans) {
    final m = cur.parseSan(s)!;
    ucis.add(m.uci);
    cur = cur.play(m);
  }
  return UciInfo(
      multiPv: rank, scoreCp: score, firstMove: ucis.first, pv: ucis, depth: 12);
}

/// Reviews a single move given scripted engine answers.
MoveReview _reviewOne(
  List<String> before,
  String played,
  PositionEval evalBefore,
  PositionEval evalAfter,
) {
  final p0 = _play(before);
  final m = p0.parseSan(played)!;
  final p1 = p0.play(m);
  return GameReviewer.assemble([m], [p0, p1], [evalBefore, evalAfter]).moves.single;
}

void main() {
  test('parseInfo keeps the whole line and the depth', () {
    final i = parseInfo(
        'info depth 14 seldepth 20 multipv 2 score cp 35 nodes 1 pv e2e4 e7e5 g1f3')!;
    expect(i.multiPv, 2);
    expect(i.depth, 14);
    expect(i.pv, ['e2e4', 'e7e5', 'g1f3']);
    expect(i.firstMove, 'e2e4');
  });

  test('win percent: equal is 50, a queen up is nearly won, symmetric', () {
    expect(winPercent(0), closeTo(50, 0.01));
    expect(winPercent(900), greaterThan(90));
    expect(winPercent(-300) + winPercent(300), closeTo(100, 0.01));
    expect(winPercent(100000), greaterThan(97));
  });

  test('repeated first moves from the engine are listed once', () {
    final Position p = Chess.initial;
    final eval = GameReviewer.fromLines(p, [
      _line(p, ['e4', 'e5'], 30, rank: 1),
      _line(p, ['e4', 'c5'], 25, rank: 2),
      _line(p, ['d4', 'd5'], 20, rank: 3),
    ]);
    expect(eval.suggestions.map((s) => s.san), ['e4', 'd4']);
  });

  group('labels', () {
    final Position start = Chess.initial;
    PositionEval ev(Position p, List<(List<String>, int)> lines) =>
        GameReviewer.fromLines(p, [
          for (var i = 0; i < lines.length; i++)
            _line(p, lines[i].$1, lines[i].$2, rank: i + 1),
        ]);

    test('the engine\'s first choice is a great move', () {
      final after = _play(['e4']);
      final r = _reviewOne(
        [],
        'e4',
        ev(start, [(['e4', 'e5'], 30), (['d4', 'd5'], 25), (['Nf3', 'd5'], 20)]),
        ev(after, [(['e5', 'Nf3'], -30)]),
      );
      expect(r.label, MoveLabel.great);
      expect(r.wasBest, isTrue);
      expect(r.reason, contains('strongest'));
    });

    test('a slightly weaker move is good', () {
      final after = _play(['d4']);
      final r = _reviewOne(
        [],
        'd4',
        ev(start, [(['e4', 'e5'], 60), (['d4', 'd5'], 40), (['Nf3', 'd5'], 20)]),
        ev(after, [(['d5', 'c4'], -20)]),
      );
      expect(r.label, anyOf(MoveLabel.great, MoveLabel.good));
      expect(r.wasBest, isFalse);
    });

    test('losing about a pawn of advantage is an inaccuracy', () {
      final after = _play(['a3']);
      final r = _reviewOne(
        [],
        'a3',
        ev(start, [(['e4', 'e5'], 200), (['d4', 'd5'], 190), (['Nf3', 'd5'], 180)]),
        ev(after, [(['e5', 'e4'], -60)]),
      );
      expect(r.label, MoveLabel.inaccuracy);
      expect(r.reason, contains('e4'));
    });

    test('throwing away a lead is a mistake', () {
      final after = _play(['h4']);
      final r = _reviewOne(
        [],
        'h4',
        ev(start, [(['e4', 'e5'], 400), (['d4', 'd5'], 380), (['Nf3', 'd5'], 370)]),
        ev(after, [(['e5', 'e4'], 350)]),
      );
      expect(r.label, MoveLabel.mistake);
    });
  });

  group('plain-words reasons', () {
    test('a missed checkmate in one is named', () {
      final seq = ['e4', 'e5', 'Qh5', 'Nc6', 'Bc4', 'Nf6'];
      final p0 = _play(seq);
      final p1 = _play([...seq, 'Nf3']);
      final r = _reviewOne(
        seq,
        'Nf3',
        GameReviewer.fromLines(p0, [_line(p0, ['Qxf7#'], 99999)]),
        GameReviewer.fromLines(p1, [_line(p1, ['Nxe4', 'Nxe5'], -150)]),
      );
      expect(r.label, MoveLabel.mistake);
      expect(r.reason, contains('missed a checkmate in 1'));
      expect(r.reason, contains('Qxf7#'));
    });

    test('allowing checkmate is called out', () {
      // 1.f3 e5 2.g4 : Black has Qh4#.
      final seq = ['f3', 'e5'];
      final p0 = _play(seq);
      final p1 = _play([...seq, 'g4']);
      final r = _reviewOne(
        seq,
        'g4',
        GameReviewer.fromLines(p0, [_line(p0, ['e4', 'd5'], -10)]),
        GameReviewer.fromLines(p1, [_line(p1, ['Qh4#'], 99999)]),
      );
      expect(r.label, MoveLabel.mistake);
      expect(r.reason, contains('checkmate in 1'));
    });

    test('hanging the queen says which piece is lost and to what', () {
      final seq = ['e4', 'e5', 'Qh5', 'Nc6'];
      final p0 = _play(seq);
      final p1 = _play([...seq, 'Qxe5+']);
      final r = _reviewOne(
        seq,
        'Qxe5+',
        GameReviewer.fromLines(p0, [_line(p0, ['Bc4', 'Nf6'], 120)]),
        GameReviewer.fromLines(p1, [_line(p1, ['Nxe5'], 700)]),
      );
      expect(r.label, MoveLabel.mistake);
      expect(r.reason, contains('Nxe5'));
      expect(r.reason, contains('queen'));
      expect(r.reason, contains('Bc4'));
    });

    test('a capture the player passed up is mentioned', () {
      // After 1.e4 d5, White can take on d5 but plays a quiet move.
      final seq = ['e4', 'd5'];
      final p0 = _play(seq);
      final p1 = _play([...seq, 'a3']);
      final r = _reviewOne(
        seq,
        'a3',
        GameReviewer.fromLines(p0, [_line(p0, ['exd5', 'Qxd5'], 150)]),
        GameReviewer.fromLines(p1, [_line(p1, ['dxe4', 'a4'], 20)]),
      );
      expect(r.isError, isTrue);
      expect(r.reason, contains('exd5'));
    });
  });

  test('a whole game: counts, accuracy and the list of mistakes', () {
    final sans = ['e4', 'e5', 'Qh5', 'Nc6'];
    final positions = <Position>[Chess.initial];
    final moves = <Move>[];
    for (final s in sans) {
      final m = positions.last.parseSan(s)!;
      moves.add(m);
      positions.add(positions.last.play(m));
    }
    final evals = [
      for (final p in positions)
        GameReviewer.fromLines(p, [
          _line(p, [_firstSan(p)], 0),
        ]),
    ];
    final review = GameReviewer.assemble(moves, positions, evals);
    expect(review.moves.length, 4);
    expect(review.evalsWhiteCp.length, 5);
    expect(review.accuracyFor(Side.white), inInclusiveRange(0, 100));
    expect(review.mistakeIndexes, everyElement(lessThan(4)));
  });
}

String _firstSan(Position p) {
  for (final e in p.legalMoves.entries) {
    if (e.value.squares.isNotEmpty) {
      return p.makeSan(NormalMove(from: e.key, to: e.value.squares.first)).$2;
    }
  }
  throw StateError('no legal move');
}