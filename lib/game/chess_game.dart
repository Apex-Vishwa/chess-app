import 'package:dartchess/dartchess.dart';

/// Why a game is over (or [playing] if it is not).
enum GameStatus {
  playing,
  checkmate,
  stalemate,
  insufficientMaterial,
  fiftyMoves,
  repetition,
  resigned,
  drawAgreed,
}

/// One chess game: the full move list plus every position reached, so moves
/// can be undone and the game saved as a plain list of UCI moves ("e2e4").
///
/// All rules (legal moves, castling, en passant, promotion, check, checkmate,
/// stalemate, insufficient material) come from dartchess. Fifty-move and
/// threefold-repetition draws are detected here.
class ChessGame {
  ChessGame() {
    _positions.add(Chess.initial);
    _repetitionKeys.add(_repetitionKey(Chess.initial));
  }

  /// Rebuilds a game from saved data. Throws [FormatException] if a saved move
  /// is not legal, so a damaged save is never silently loaded.
  factory ChessGame.fromSaved(
    List<String> uciMoves, {
    Side? resignedSide,
    bool drawAgreed = false,
  }) {
    final game = ChessGame();
    for (final uci in uciMoves) {
      final move = Move.parse(uci);
      if (move == null || !game.play(move)) {
        throw FormatException('Saved game has an illegal move: $uci');
      }
    }
    game.resignedSide = resignedSide;
    game.drawAgreed = drawAgreed;
    return game;
  }

  final List<Position> _positions = [];
  final List<Move> _moves = [];
  final List<String> _sans = [];
  final List<String> _repetitionKeys = [];

  Side? resignedSide;
  bool drawAgreed = false;

  Position get position => _positions.last;
  Side get turn => position.turn;
  List<Move> get moves => List.unmodifiable(_moves);
  List<String> get sans => List.unmodifiable(_sans);
  Move? get lastMove => _moves.isEmpty ? null : _moves.last;
  bool get canUndo => _moves.isNotEmpty;
  bool get isOver => status != GameStatus.playing;

  /// Plays [move] if it is legal and the game is still going. Returns whether
  /// the move was played.
  bool play(Move rawMove) {
    if (isOver || !position.isLegal(rawMove)) return false;
    // A pawn reaching the last rank must say what it becomes.
    if (rawMove is NormalMove &&
        rawMove.promotion == null &&
        position.board.roleAt(rawMove.from) == Role.pawn &&
        (rawMove.to.rank == Rank.first || rawMove.to.rank == Rank.eighth)) {
      return false;
    }
    // One canonical form for castling (king takes own rook), so saved games
    // always replay the same way whichever way the board reported the move.
    final move = position.normalizeMove(rawMove);
    final (next, san) = position.makeSan(move);
    _moves.add(move);
    _sans.add(san);
    _positions.add(next);
    _repetitionKeys.add(_repetitionKey(next));
    return true;
  }

  /// Takes back the last move. Also reopens a game that ended by resignation or
  /// agreed draw, so a mis-tap is never final.
  bool undo() {
    resignedSide = null;
    drawAgreed = false;
    if (_moves.isEmpty) return false;
    _moves.removeLast();
    _sans.removeLast();
    _positions.removeLast();
    _repetitionKeys.removeLast();
    return true;
  }

  void resign(Side side) => resignedSide = side;
  void agreeDraw() => drawAgreed = true;

  GameStatus get status {
    if (resignedSide != null) return GameStatus.resigned;
    if (drawAgreed) return GameStatus.drawAgreed;
    final p = position;
    if (p.isCheckmate) return GameStatus.checkmate;
    if (p.isStalemate) return GameStatus.stalemate;
    if (p.isInsufficientMaterial) return GameStatus.insufficientMaterial;
    if (p.halfmoves >= 100) return GameStatus.fiftyMoves;
    final key = _repetitionKeys.last;
    if (_repetitionKeys.where((k) => k == key).length >= 3) {
      return GameStatus.repetition;
    }
    return GameStatus.playing;
  }

  /// The winner, or null for a draw or a game still in progress.
  Side? get winner {
    switch (status) {
      case GameStatus.checkmate:
        return turn.opposite; // the side to move has been mated
      case GameStatus.resigned:
        return resignedSide!.opposite;
      default:
        return null;
    }
  }

  bool get isDraw => isOver && winner == null;

  /// The moves as space-separated UCI, for saving.
  String get movesAsText => _moves.map((m) => m.uci).join(' ');

  static List<String> splitSavedMoves(String text) =>
      text.trim().isEmpty ? <String>[] : text.trim().split(RegExp(r'\s+'));

  /// Board part, side to move, castling and en passant: what makes two
  /// positions "the same" for the repetition rule.
  static String _repetitionKey(Position p) =>
      p.fen.split(' ').take(4).join(' ');
}
