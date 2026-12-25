import 'package:dartchess/dartchess.dart';

import 'review_models.dart';

const _pieceValue = {
  Role.pawn: 1,
  Role.knight: 3,
  Role.bishop: 3,
  Role.rook: 5,
  Role.queen: 9,
  Role.king: 0,
};

String roleName(Role r) => switch (r) {
      Role.pawn => 'pawn',
      Role.knight => 'knight',
      Role.bishop => 'bishop',
      Role.rook => 'rook',
      Role.queen => 'queen',
      Role.king => 'king',
    };

String _a(String noun) => 'aeiou'.contains(noun[0]) ? 'an $noun' : 'a $noun';

int materialOf(Position p, Side side) {
  var total = 0;
  for (final (_, piece) in p.board.pieces) {
    if (piece.color == side) total += _pieceValue[piece.role]!;
  }
  return total;
}

/// Plays up to [plies] moves of [uciLine] from [from]. Stops at the first
/// move that is not legal.
Position playLine(Position from, List<String> uciLine, int plies) {
  var p = from;
  for (final uci in uciLine.take(plies)) {
    final m = Move.parse(uci);
    if (m == null || !p.isLegal(m)) break;
    p = p.play(m);
  }
  return p;
}

/// The piece taken by [move] in [p], if any.
Role? capturedBy(Position p, Move move) {
  if (move is! NormalMove) return null;
  final target = p.board.roleAt(move.to);
  if (target != null) return target;
  // En passant: a pawn moving diagonally onto an empty square.
  if (p.board.roleAt(move.from) == Role.pawn && move.from.file != move.to.file) {
    return Role.pawn;
  }
  return null;
}

/// A short plain-words description of what a move does, or null if it is
/// quiet. "Captures a pawn", "Gives check", "Castles".
String? describeMove(Position before, Move move) {
  final (after, san) = before.makeSan(move);
  if (san.startsWith('O-O')) return 'Castles, which tucks the king away safely.';
  final parts = <String>[];
  final taken = capturedBy(before, move);
  if (taken != null) parts.add('captures ${_a(roleName(taken))}');
  if (move is NormalMove && move.promotion != null) {
    parts.add('promotes to ${_a(roleName(move.promotion!))}');
  }
  if (after.isCheckmate) {
    parts.add('gives checkmate');
  } else if (after.isCheck) {
    parts.add('gives check');
  }
  if (parts.isEmpty) return null;
  final text = parts.join(' and ');
  return '${text[0].toUpperCase()}${text.substring(1)}.';
}

/// Words for one move of the review. [before] is the position the move was
/// played in. [afterEval] is the engine's view of the position after the move
/// (scored for the opponent, who is now to move). [top] are the engine's best
/// moves in [before].
String explainMove({
  required Position before,
  required Move played,
  required MoveLabel label,
  required bool wasBest,
  required List<Suggestion> top,
  required PositionEval afterEval,
}) {
  final mover = before.turn;
  final (afterPos, playedSan) = before.makeSan(played);
  final best = top.isEmpty ? null : top.first;
  final bestScore = best?.scoreCp ?? 0;

  if (label == MoveLabel.great || label == MoveLabel.good) {
    if (afterPos.isCheckmate) return 'Checkmate! That ends the game.';
    final note = describeMove(before, played);
    if (wasBest) {
      if (isMateScore(bestScore) && bestScore > 0) {
        return 'You found the best move, and it leads to checkmate in ${mateIn(bestScore)}.';
      }
      return note == null
          ? 'This was the strongest move in the position.'
          : 'This was the strongest move. $note';
    }
    final second = best == null ? '' : ' ${best.san} was a little stronger.';
    return note == null
        ? 'A solid move.$second'
        : 'A solid move. $note$second';
  }

  // Something went wrong: find the plainest reason.
  final bestSan = best?.san;
  final better = bestSan == null ? '' : ' Better was $bestSan.';

  // 1. You walked into a forced checkmate.
  final replyScore = afterEval.scoreCp; // for the opponent
  if (isMateScore(replyScore) && replyScore > 0) {
    return 'This lets your opponent force checkmate in ${mateIn(replyScore)}.$better';
  }

  // 2. You had a checkmate and missed it.
  if (isMateScore(bestScore) && bestScore > 0) {
    return 'You missed a checkmate in ${mateIn(bestScore)}.$better';
  }

  // 3. You lose material in the next few moves.
  final replyLine = afterEval.suggestions.isEmpty
      ? const <String>[]
      : afterEval.suggestions.first.lineUci;
  if (replyLine.isNotEmpty) {
    final reply = Move.parse(replyLine.first);
    if (reply != null && afterPos.isLegal(reply)) {
      final taken = capturedBy(afterPos, reply);
      final replySan = afterPos.makeSan(reply).$2;
      final endPos = playLine(afterPos, replyLine, 4);
      final lost = (materialOf(before, mover) - materialOf(endPos, mover)) -
          (materialOf(before, mover.opposite) -
              materialOf(endPos, mover.opposite));
      if (taken != null && taken != Role.pawn && lost >= 2) {
        return 'After $replySan, you lose ${_a(roleName(taken))}.$better';
      }
      if (lost >= 3) {
        return 'This costs you material: after the likely replies you are about $lost points down.$better';
      }
      if (taken != null && _pieceValue[taken]! >= 1 && lost >= 1) {
        return 'After $replySan, you lose ${_a(roleName(taken))} for nothing.$better';
      }
    }
  }

  // 4. You missed winning something.
  if (best != null) {
    final bestMove = best.move;
    final won = capturedBy(before, bestMove);
    final playedTook = capturedBy(before, played);
    if (won != null && (playedTook == null ||
        _pieceValue[won]! > _pieceValue[playedTook]!)) {
      return 'You missed a chance to win ${_a(roleName(won))} with $bestSan.';
    }
    final (bestAfter, _) = before.makeSan(bestMove);
    if (bestAfter.isCheckmate) return 'You missed checkmate with $bestSan.';
  }

  // 5. General.
  if (label == MoveLabel.mistake) {
    return '$playedSan gives away a lot of your advantage.$better';
  }
  return '$playedSan is playable, but there was a stronger option.$better';
}
