import 'package:dartchess/dartchess.dart';

import '../review/move_reasons.dart';

const _value = {
  Role.pawn: 1,
  Role.knight: 3,
  Role.bishop: 3,
  Role.rook: 5,
  Role.queen: 9,
  Role.king: 0,
};

/// A friendly sentence about a move the bot just played, for the first-game
/// lesson. [before] is the position the move was played in.
String explainBotMove(Position before, Move move) {
  final (after, san) = before.makeSan(move);
  if (move is! NormalMove) return 'I played $san.';
  final mover = before.board.pieceAt(move.from)!;
  final name = roleName(mover.role);
  final captured = capturedBy(before, move);

  if (after.isCheckmate) {
    return 'That is checkmate, so I win this one. Good game! Use the review afterwards to see how it happened.';
  }
  if (san.startsWith('O-O')) {
    return 'I castled to put my king in a safe corner and bring my rook into the game.';
  }
  if (move.promotion != null) {
    return 'My pawn reached the end of the board, so I turned it into ${_a(roleName(move.promotion!))}.';
  }
  if (captured != null) {
    final text = 'I took your ${roleName(captured)} with my $name.';
    return after.isCheck ? '$text That gives check too.' : text;
  }
  if (after.isCheck) {
    return 'I gave check with my $name. Your king has to deal with it.';
  }

  final backRank = mover.color == Side.white ? 0 : 7;
  if ((mover.role == Role.knight || mover.role == Role.bishop) &&
      move.from.rank.value == backRank) {
    return 'I brought out my $name so it can join the game. Pieces on their starting squares do nothing.';
  }
  if (mover.role == Role.pawn) {
    final centreFile = move.to.file.value == 3 || move.to.file.value == 4;
    final centreRank = move.to.rank.value == 3 || move.to.rank.value == 4;
    if (centreFile && centreRank) {
      return 'I moved a pawn into the centre to claim space for my pieces.';
    }
  }

  // Does the moved piece now attack something worth a lot?
  final enemy = mover.color.opposite;
  Role? target;
  for (final sq in attacks(mover, move.to, after.board.occupied).squares) {
    final piece = after.board.pieceAt(sq);
    if (piece == null || piece.color != enemy || piece.role == Role.king) continue;
    if (target == null || _value[piece.role]! > _value[target]!) target = piece.role;
  }
  if (target != null && _value[target]! >= 3) {
    return 'My $name now attacks your ${roleName(target)}. Can you keep it safe?';
  }

  return 'I moved my $name to ${move.to.name}.';
}

String _a(String noun) => 'aeiou'.contains(noun[0]) ? 'an $noun' : 'a $noun';
