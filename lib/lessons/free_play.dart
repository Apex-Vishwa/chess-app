import 'package:dartchess/dartchess.dart';

/// Movement on a bare board, for the one-piece mini-games. No kings and no
/// check rules: a piece simply moves the way its type moves, may capture
/// the other colour, and is blocked by its own colour.
Set<Square> freeMoves(Board board, Square from) {
  final piece = board.pieceAt(from);
  if (piece == null) return {};
  final own = piece.color == Side.white ? board.white : board.black;
  final enemy = piece.color == Side.white ? board.black : board.white;
  final occupied = board.occupied;

  if (piece.role == Role.pawn) {
    final result = <Square>{};
    final dir = piece.color == Side.white ? 8 : -8;
    final one = from.offset(dir);
    if (one != null && !occupied.has(one)) {
      result.add(one);
      final startRank = piece.color == Side.white ? 1 : 6;
      if (from.rank.value == startRank) {
        final two = from.offset(dir * 2);
        if (two != null && !occupied.has(two)) result.add(two);
      }
    }
    for (final sq in pawnAttacks(piece.color, from).squares) {
      if (enemy.has(sq)) result.add(sq);
    }
    return result;
  }

  return {
    for (final sq in attacks(piece, from, occupied).squares)
      if (!own.has(sq)) sq,
  };
}

/// Moves of every [side] piece on the board, in the shape the board widget
/// wants.
Map<Square, Set<Square>> freeValidMoves(Board board, Side side) {
  final mine = side == Side.white ? board.white : board.black;
  return {
    for (final sq in mine.squares) sq: freeMoves(board, sq),
  }..removeWhere((_, v) => v.isEmpty);
}

/// The board after [piece] moves from [from] to [to] (capturing if needed).
Board freeApply(Board board, Square from, Square to) {
  final piece = board.pieceAt(from)!;
  return board.removePieceAt(from).removePieceAt(to).setPieceAt(to, piece);
}

/// The first square of a shortest route for the [side] piece on [from] to any
/// of [targets], or null if none can be reached. Other pieces stay where they
/// are while the route is worked out.
Square? firstStepToward(
  Board board,
  Square from,
  Set<Square> targets, {
  int maxDepth = 8,
}) {
  final piece = board.pieceAt(from);
  if (piece == null || targets.isEmpty) return null;
  final without = board.removePieceAt(from);
  // Breadth-first search; remember the first step of each route.
  final first = <Square, Square>{};
  var frontier = <Square>[from];
  final seen = <Square>{from};
  for (var depth = 0; depth < maxDepth; depth++) {
    final next = <Square>[];
    for (final sq in frontier) {
      final here = without.setPieceAt(sq, piece);
      for (final to in freeMoves(here, sq)) {
        if (!seen.add(to)) continue;
        first[to] = depth == 0 ? to : first[sq]!;
        if (targets.contains(to)) return first[to];
        next.add(to);
      }
    }
    if (next.isEmpty) return null;
    frontier = next;
  }
  return null;
}
