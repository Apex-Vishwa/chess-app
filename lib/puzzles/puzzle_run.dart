import 'package:dartchess/dartchess.dart';

import '../lessons/exercise.dart';
import 'puzzle.dart';

/// How a puzzle went, for the hidden skill estimate.
enum PuzzleResult { clean, helped, failed }

/// A puzzle being solved: plays the opponent's moves, checks yours.
class PuzzleRun extends ExerciseRun {
  PuzzleRun(
    this.puzzle, {
    this.startDelay = Duration.zero,
    this.replyDelay = Duration.zero,
  }) : super(puzzle.autoFirst ? 'Watch the opponent move, then find the best reply.' : 'Find the best move.') {
    _begin();
  }

  final Puzzle puzzle;
  final Duration startDelay;
  final Duration replyDelay;

  late Position _start;
  late Position _position;
  Move? _last;
  int _index = 0;
  bool _waiting = false;
  bool _disposed = false;
  bool _gaveUp = false;
  int _generation = 0;

  Position get position => _position;

  @override
  String get fen => _position.fen;

  @override
  Move? get lastMove => _last;

  @override
  Side get orientation => _solver;

  @override
  Side? get userSide => _solver;

  Side get _solver => puzzle.autoFirst ? _start.turn.opposite : _start.turn;

  @override
  Side get turn => _position.turn;

  @override
  Square? get checkSquare => _position.isCheck ? _position.board.kingOf(_position.turn) : null;

  @override
  Map<Square, Set<Square>> get validMoves =>
      done || _waiting || _gaveUp || _position.turn != _solver ? const {} : makeLegalMoves(_position);

  @override
  String? get progressLabel =>
      puzzle.solverMoves > 1 ? 'Move ${_solverMovesPlayed + 1} of ${puzzle.solverMoves}' : null;

  int get _solverMovesPlayed => (_index - (puzzle.autoFirst ? 1 : 0)) ~/ 2;

  /// What to tell the app about the run once it is over.
  PuzzleResult get result {
    if (_gaveUp) return PuzzleResult.failed;
    if (mistakes == 0 && hintsUsed == 0) return PuzzleResult.clean;
    return mistakes >= 3 ? PuzzleResult.failed : PuzzleResult.helped;
  }

  bool get gaveUp => _gaveUp;

  void _begin() {
    _generation++;
    _start = Chess.fromSetup(Setup.parseFen(puzzle.fen));
    _position = _start;
    _last = null;
    _index = 0;
    _waiting = false;
    hintView = null;
    message = '';
    messageKind = MessageKind.info;
    if (puzzle.autoFirst) _playOpponent(startDelay, first: true);
  }

  @override
  void reset() {
    _begin();
    notifyListeners();
  }

  Move? _parse(String uci) {
    final m = Move.parse(uci);
    return m == null ? null : _position.normalizeMove(m);
  }

  /// The move the puzzle wants next, or null once it is over.
  Move? get expected => _index < puzzle.moves.length ? _parse(puzzle.moves[_index]) : null;

  void _playOpponent(Duration delay, {bool first = false}) {
    final move = expected;
    if (move == null) return;
    final gen = _generation;
    _waiting = true;
    Future<void> run() async {
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      if (_disposed || gen != _generation) return;
      _position = _position.play(_position.normalizeMove(move));
      _last = move;
      _index++;
      _waiting = false;
      if (first) {
        say('Your move. Find the best move for ${_solver == Side.white ? 'White' : 'Black'}.', MessageKind.info);
      } else {
        say('Good. Now find the next move.', MessageKind.info);
      }
    }

    if (delay == Duration.zero) {
      // Play at once so tests and the first frame need no timers.
      _position = _position.play(_position.normalizeMove(move));
      _last = move;
      _index++;
      _waiting = false;
      message = first ? 'Your move. Find the best move for ${_solver == Side.white ? 'White' : 'Black'}.' : 'Good. Now find the next move.';
      return;
    }
    run();
  }

  bool _isAcceptable(Move move, Position after) {
    final want = expected;
    if (want != null && want.uci == move.uci) return true;
    if (_index == 0 && puzzle.alternatives.contains(move.uci)) return true;
    // Any move that checkmates is as good as the one in the list.
    return after.isCheckmate;
  }

  @override
  Future<void> onMove(Move move) async {
    if (done || _waiting || _gaveUp || _position.turn != _solver) return;
    move = _position.normalizeMove(move);
    if (!_position.isLegal(move)) return;
    final after = _position.play(move);
    hintView = null;
    if (!_isAcceptable(move, after)) {
      mistakes++;
      say(mistakes >= 3
          ? 'Not that one. Try the Hint button if you are stuck.'
          : 'Not quite. That is not the best move here. Try again.', MessageKind.wrong);
      return;
    }
    _position = after;
    _last = move;
    _index++;
    if (after.isCheckmate || _index >= puzzle.moves.length) {
      finish(after.isCheckmate ? 'Checkmate! You solved it.' : (puzzle.note ?? 'Solved! That was the best move.'));
      return;
    }
    say('Correct! Keep going.', MessageKind.good);
    _playOpponent(replyDelay);
    notifyListeners();
  }

  /// Shows the answer and ends the puzzle without a solve.
  void giveUp() {
    if (done || _gaveUp) return;
    final move = expected;
    _gaveUp = true;
    hintView = move is NormalMove
        ? HintView(level: 3, text: 'Here is the answer. Look at why it works, then try the next one.', piece: move.from, target: move.to)
        : null;
    notifyListeners();
  }

  @override
  HintView? nextHint(int level) {
    final move = expected;
    if (move is! NormalMove || _position.turn != _solver) return null;
    return moveHint(level, move.from, move.to, last: 'Play the marked move.');
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
