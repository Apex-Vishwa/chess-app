import 'package:chess_app/game/chess_game.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';

/// Plays space-separated UCI moves, failing the test on any rejected move.
ChessGame play(String uciMoves, {ChessGame? on}) {
  final game = on ?? ChessGame();
  for (final uci in uciMoves.split(' ')) {
    final move = Move.parse(uci);
    expect(move, isNotNull, reason: 'cannot parse $uci');
    expect(game.play(move!), isTrue, reason: 'move $uci was rejected');
  }
  return game;
}

void main() {
  group('basic rules', () {
    test('new game: white to move, 20 legal first moves', () {
      final g = ChessGame();
      expect(g.turn, Side.white);
      expect(g.status, GameStatus.playing);
      final count = g.position.legalMoves.values
          .fold<int>(0, (n, squares) => n + squares.squares.length);
      expect(count, 20);
    });

    test('illegal moves are rejected and change nothing', () {
      final g = ChessGame();
      expect(g.play(Move.parse('e2e5')!), isFalse); // pawn cannot jump 3
      expect(g.play(Move.parse('e7e5')!), isFalse); // black piece, white to move
      expect(g.play(Move.parse('a1a3')!), isFalse); // rook blocked by pawn
      expect(g.moves, isEmpty);
    });

    test("can't move into check or leave the king attacked", () {
      // 1.e4 e5 2.Qh5 Nc6 3.Bc4 Nf6?? 4.Qxf7# -- and before that, white's king
      // pinned pieces. Simple pin: 1.e4 d5 2.Bb5+ and black must answer check.
      final g = play('e2e4 d7d5 f1b5');
      expect(g.position.isCheck, isTrue);
      expect(g.play(Move.parse('a7a6')!), isFalse); // ignores the check
      expect(g.play(Move.parse('c7c6')!), isTrue); // blocks the check
    });
  });

  group('special moves', () {
    test('castling kingside, whichever way the board reports it', () {
      final g = play('e2e4 e7e5 g1f3 b8c6 f1c4 g8f6');
      expect(g.play(Move.parse('e1g1')!), isTrue); // king two squares
      expect(g.position.fen.split(' ').first,
          'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQ1RK1');
      expect(g.sans.last, 'O-O');

      final h = play('e2e4 e7e5 g1f3 b8c6 f1c4 g8f6');
      expect(h.play(Move.parse('e1h1')!), isTrue); // king takes own rook
      expect(h.position.fen, g.position.fen);
    });

    test('castling is refused through an attacked square, allowed otherwise', () {
      // The black rook on f8 attacks f1, so white cannot castle kingside,
      // but queenside is still fine.
      final pos = Chess.fromSetup(Setup.parseFen('r3kr2/8/8/8/8/8/8/R3K2R w KQ - 0 1'));
      expect(pos.isLegal(Move.parse('e1g1')!), isFalse);
      expect(pos.isLegal(Move.parse('e1c1')!), isTrue);
    });

    test('castling is refused out of check', () {
      final pos = Chess.fromSetup(Setup.parseFen('4r1k1/8/8/8/8/8/8/R3K2R w KQ - 0 1'));
      expect(pos.isCheck, isTrue);
      expect(pos.isLegal(Move.parse('e1g1')!), isFalse);
      expect(pos.isLegal(Move.parse('e1c1')!), isFalse);
    });

    test('en passant capture', () {
      final g = play('e2e4 a7a6 e4e5 d7d5');
      expect(g.play(Move.parse('e5d6')!), isTrue);
      // The black pawn on d5 is gone.
      expect(g.position.board.pieceAt(Square.d5), isNull);
      expect(g.position.board.pieceAt(Square.d6)?.role, Role.pawn);
    });

    test('en passant is only allowed right away', () {
      final g = play('e2e4 a7a6 e4e5 d7d5 b1c3 a6a5');
      expect(g.play(Move.parse('e5d6')!), isFalse);
    });

    test('promotion needs a piece choice and can be a knight', () {
      final g = play('a2a4 b7b5 a4b5 a7a6 b5a6 c8b7 a6b7 g8f6');
      expect(g.play(Move.parse('b7a8')!), isFalse); // no piece chosen: not legal
      expect(g.play(Move.parse('b7a8n')!), isTrue);
      expect(g.position.board.pieceAt(Square.a8)?.role, Role.knight);
    });
  });

  group('game endings', () {
    test("scholar's mate is checkmate and white wins", () {
      final g = play('e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7');
      expect(g.status, GameStatus.checkmate);
      expect(g.winner, Side.white);
      expect(g.isOver, isTrue);
      expect(g.sans.last, 'Qxf7#');
      // No more moves once the game is over.
      expect(g.play(Move.parse('a7a6')!), isFalse);
    });

    test("fool's mate: black wins", () {
      final g = play('f2f3 e7e5 g2g4 d8h4');
      expect(g.status, GameStatus.checkmate);
      expect(g.winner, Side.black);
    });

    test('stalemate is a draw, not a win', () {
      // Famous 10-move stalemate (Sam Loyd).
      final g = play('e2e3 a7a5 d1h5 a8a6 h5a5 h7h5 h2h4 a6h6 a5c7 f7f6'
          ' c7d7 e8f7 d7b7 d8d3 b7b8 d3h7 b8c8 f7g6 c8e6');
      expect(g.status, GameStatus.stalemate);
      expect(g.winner, isNull);
      expect(g.isDraw, isTrue);
    });

    test('king and bishop against king is a draw', () {
      // Only kings and one bishop left after trades is dead drawn.
      final g = ChessGame();
      expect(g.status, GameStatus.playing);
      // Direct position check through dartchess for the rule itself:
      final pos = Chess.fromSetup(Setup.parseFen('8/8/8/4k3/8/3K4/8/5B2 w - - 0 1'));
      expect(pos.isInsufficientMaterial, isTrue);
    });

    test('threefold repetition ends the game as a draw', () {
      final g = play('g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1 f6g8');
      expect(g.status, GameStatus.repetition);
      expect(g.isDraw, isTrue);
    });

    test('two repeats are not yet a draw', () {
      final g = play('g1f3 g8f6 f3g1 f6g8');
      expect(g.status, GameStatus.playing);
    });

    test('resigning: the other side wins; undo reopens the game', () {
      final g = play('e2e4 e7e5');
      g.resign(Side.white);
      expect(g.status, GameStatus.resigned);
      expect(g.winner, Side.black);
      expect(g.play(Move.parse('g1f3')!), isFalse);
      expect(g.undo(), isTrue);
      expect(g.status, GameStatus.playing);
      expect(g.turn, Side.black);
    });

    test('agreed draw', () {
      final g = play('e2e4 e7e5')..agreeDraw();
      expect(g.status, GameStatus.drawAgreed);
      expect(g.isDraw, isTrue);
    });
  });

  group('undo', () {
    test('undo takes back one move at a time to the start', () {
      final g = play('e2e4 e7e5 g1f3');
      expect(g.undo(), isTrue);
      expect(g.moves.length, 2);
      expect(g.turn, Side.white);
      expect(g.undo(), isTrue);
      expect(g.undo(), isTrue);
      expect(g.undo(), isFalse);
      expect(g.position.fen, Chess.initial.fen);
    });

    test('undo also removes repetition history', () {
      final g = play('g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1 f6g8');
      expect(g.status, GameStatus.repetition);
      g.undo();
      expect(g.status, GameStatus.playing);
    });
  });

  group('saving and loading', () {
    test('a game round-trips through its saved text', () {
      final g = play('e2e4 e7e5 g1f3 b8c6 f1c4 g8f6 e1g1');
      final restored = ChessGame.fromSaved(
        ChessGame.splitSavedMoves(g.movesAsText),
      );
      expect(restored.position.fen, g.position.fen);
      expect(restored.sans, g.sans);
      expect(restored.turn, g.turn);
    });

    test('a promotion round-trips', () {
      final g = play('a2a4 b7b5 a4b5 a7a6 b5a6 c8b7 a6b7 g8f6 b7a8q');
      final restored =
          ChessGame.fromSaved(ChessGame.splitSavedMoves(g.movesAsText));
      expect(restored.position.fen, g.position.fen);
    });

    test('resigned and drawn games keep their ending', () {
      final restored = ChessGame.fromSaved(['e2e4', 'e7e5'], resignedSide: Side.black);
      expect(restored.status, GameStatus.resigned);
      expect(restored.winner, Side.white);
    });

    test('an empty save means a new game', () {
      expect(ChessGame.splitSavedMoves(''), isEmpty);
      expect(ChessGame.splitSavedMoves('   '), isEmpty);
      expect(ChessGame.fromSaved([]).moves, isEmpty);
    });

    test('a damaged save is rejected, not half-loaded', () {
      expect(() => ChessGame.fromSaved(['e2e4', 'e2e4']), throwsFormatException);
      expect(() => ChessGame.fromSaved(['nonsense']), throwsFormatException);
    });
  });
}
