import 'dart:math';

import 'package:dartchess/dartchess.dart';

/// How good a played move was, in plain words.
enum MoveLabel {
  great('Great move'),
  good('Good move'),
  inaccuracy('Inaccuracy'),
  mistake('Mistake');

  const MoveLabel(this.title);
  final String title;
}

/// Chance of winning, 0 to 100, for a score in centipawns (for one side).
/// The same shape of curve other chess sites use, so "a pawn up" feels right.
double winPercent(int cp) {
  final c = cp.clamp(-1000, 1000).toDouble();
  return 50 + 50 * (2 / (1 + exp(-0.00368208 * c)) - 1);
}

/// Anything at or above this magnitude is a forced mate, not a normal score.
const int mateThreshold = 90000;

bool isMateScore(int cp) => cp.abs() >= mateThreshold;

/// Moves until mate for a mate score (1 = mate next move).
int mateIn(int cp) => (100000 - cp.abs());

/// One suggested move (a line from the engine) in a position.
class Suggestion {
  const Suggestion({
    required this.uci,
    required this.san,
    required this.scoreCp,
    required this.lineSan,
    required this.lineUci,
  });

  final String uci;
  final String san;

  /// Score for the side to move in that position.
  final int scoreCp;

  /// The expected continuation, in SAN, starting with [san].
  final List<String> lineSan;

  /// The same continuation in UCI.
  final List<String> lineUci;

  Move get move => Move.parse(uci)!;
}

/// The engine's view of one position.
class PositionEval {
  const PositionEval({required this.suggestions, required this.scoreCp});

  /// Best first. Empty if the game is over in this position.
  final List<Suggestion> suggestions;

  /// Score for the side to move.
  final int scoreCp;

  int whiteCp(Side turn) => turn == Side.white ? scoreCp : -scoreCp;
}

/// The verdict on one move of a finished game.
class MoveReview {
  const MoveReview({
    required this.ply,
    required this.side,
    required this.san,
    required this.uci,
    required this.label,
    required this.wasBest,
    required this.reason,
    required this.top,
    required this.winLoss,
  });

  /// 0 for White's first move, 1 for Black's reply, and so on.
  final int ply;
  final Side side;
  final String san;
  final String uci;
  final MoveLabel label;

  /// The move was the engine's first choice.
  final bool wasBest;

  /// A sentence or two in plain words.
  final String reason;

  /// The engine's top moves in the position before this move.
  final List<Suggestion> top;

  /// How many percentage points of winning chances the move cost.
  final double winLoss;

  bool get isError =>
      label == MoveLabel.inaccuracy || label == MoveLabel.mistake;
}

/// A whole reviewed game.
class GameReview {
  const GameReview({
    required this.moves,
    required this.evalsWhiteCp,
    required this.positionEvals,
  });

  /// The engine's view of every position, after 0, 1, 2 ... moves.
  final List<PositionEval> positionEvals;

  final List<MoveReview> moves;

  /// Score for White after 0, 1, 2 ... moves. One longer than [moves].
  final List<int> evalsWhiteCp;

  int countFor(Side side, MoveLabel label) => moves
      .where((m) => m.side == side && m.label == label)
      .length;

  /// Share of a side's moves that were great or good, 0 to 100.
  int accuracyFor(Side side) {
    final mine = moves.where((m) => m.side == side).toList();
    if (mine.isEmpty) return 100;
    final ok = mine
        .where((m) => m.label == MoveLabel.great || m.label == MoveLabel.good)
        .length;
    return (ok * 100 / mine.length).round();
  }

  /// Indexes (into [moves]) of the moves worth a second look.
  List<int> get mistakeIndexes => [
        for (var i = 0; i < moves.length; i++)
          if (moves[i].isError) i,
      ];
}
