import 'package:dartchess/dartchess.dart';

import '../bot/bot_player.dart';
import '../bot/uci.dart';
import 'move_reasons.dart';
import 'review_models.dart';

/// Turns a finished (or half-finished) game into a move-by-move review using
/// Stockfish at full strength. Everything runs on the phone.
class GameReviewer {
  GameReviewer(this._player, {this.moveTimeMs = 450});

  final BotPlayer _player;
  final int moveTimeMs;

  /// The engine's view of [position]: top three moves and the score.
  Future<PositionEval> evaluate(Position position) async {
    if (position.isGameOver) {
      final score = position.isCheckmate ? -100000 : 0; // for the side to move
      return PositionEval(suggestions: const [], scoreCp: score);
    }
    final lines = await _player.analyze(position, multiPv: 3, moveTimeMs: moveTimeMs);
    return fromLines(position, lines);
  }

  /// Builds a [PositionEval] from engine lines (also used by tests).
  static PositionEval fromLines(Position position, List<UciInfo> lines) {
    final suggestions = <Suggestion>[];
    final seen = <String>{};
    for (final line in lines) {
      // Engine lines from different search depths can repeat a first move.
      if (!seen.add(line.firstMove)) continue;
      final pv = line.pv.isEmpty ? [line.firstMove] : line.pv;
      final sans = <String>[];
      final ucis = <String>[];
      var p = position;
      for (final uci in pv.take(6)) {
        final m = Move.parse(uci);
        if (m == null || !p.isLegal(m)) break;
        final (next, san) = p.makeSan(m);
        sans.add(san);
        ucis.add(uci);
        p = next;
      }
      if (sans.isEmpty) continue;
      suggestions.add(Suggestion(
        uci: ucis.first,
        san: sans.first,
        scoreCp: line.scoreCp,
        lineSan: sans,
        lineUci: ucis,
      ));
    }
    return PositionEval(
      suggestions: suggestions,
      scoreCp: suggestions.isEmpty ? 0 : suggestions.first.scoreCp,
    );
  }

  /// Reviews every move. [onProgress] gets (positions done, total positions).
  /// Returns null if [isCancelled] turns true.
  Future<GameReview?> review(
    List<Move> moves, {
    void Function(int done, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final positions = <Position>[Chess.initial];
    for (final m in moves) {
      positions.add(positions.last.play(m));
    }
    final evals = <PositionEval>[];
    for (var i = 0; i < positions.length; i++) {
      if (isCancelled?.call() ?? false) return null;
      evals.add(await evaluate(positions[i]));
      onProgress?.call(i + 1, positions.length);
    }
    if (isCancelled?.call() ?? false) return null;
    return assemble(moves, positions, evals);
  }

  /// Combines positions and their evaluations into the review.
  static GameReview assemble(
    List<Move> moves,
    List<Position> positions,
    List<PositionEval> evals,
  ) {
    final reviews = <MoveReview>[];
    for (var i = 0; i < moves.length; i++) {
      final before = positions[i];
      final move = moves[i];
      final top = evals[i].suggestions;
      final afterEval = evals[i + 1];

      // Score for the mover: before (best play) and after the played move.
      final bestBefore = top.isEmpty ? 0 : top.first.scoreCp;
      final afterForMover = -afterEval.scoreCp;
      final loss = (winPercent(bestBefore) - winPercent(afterForMover))
          .clamp(0.0, 100.0);

      final wasBest = top.isNotEmpty && top.first.uci == move.uci;
      final label = wasBest || loss <= 2
          ? MoveLabel.great
          : loss <= 6
              ? MoveLabel.good
              : loss <= 14
                  ? MoveLabel.inaccuracy
                  : MoveLabel.mistake;

      final (_, san) = before.makeSan(move);
      reviews.add(MoveReview(
        ply: i,
        side: before.turn,
        san: san,
        uci: move.uci,
        label: label,
        wasBest: wasBest,
        top: top,
        winLoss: loss.toDouble(),
        reason: explainMove(
          before: before,
          played: move,
          label: label,
          wasBest: wasBest,
          top: top,
          afterEval: afterEval,
        ),
      ));
    }
    return GameReview(
      positionEvals: evals,
      moves: reviews,
      evalsWhiteCp: [
        for (var i = 0; i < positions.length; i++)
          evals[i].whiteCp(positions[i].turn),
      ],
    );
  }
}
