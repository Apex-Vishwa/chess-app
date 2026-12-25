import 'package:dartchess/dartchess.dart';
import 'package:flutter/foundation.dart';

import 'free_play.dart';

/// What the screen should say, and how.
enum MessageKind { info, good, wrong }

/// How a hint looks on the board. Level 1 points at the piece, level 2 at the
/// square, level 3 shows the move.
class HintView {
  const HintView({required this.level, required this.text, this.piece, this.target});
  final int level;
  final String text;
  final Square? piece;
  final Square? target;
}

/// One practice task inside a lesson. The definition never changes; each time
/// someone works on it, [start] makes a fresh [ExerciseRun].
sealed class Exercise {
  const Exercise(this.prompt);

  /// One short instruction.
  final String prompt;

  ExerciseRun start();
}

/// A task being worked on: the board state, the messages and the score.
abstract class ExerciseRun extends ChangeNotifier {
  ExerciseRun(this.prompt);

  final String prompt;

  /// Board pieces, as a full or board-only FEN.
  String get fen;
  Move? get lastMove => null;
  Side get orientation => Side.white;

  /// The side that moves on the board, or null if the board is only tapped.
  Side? get userSide;
  Side get turn => userSide ?? Side.white;
  Map<Square, Set<Square>> get validMoves;
  Square? get checkSquare => null;

  /// Squares with a star on them (mini-games).
  Set<Square> get starSquares => const {};

  bool get done => _done;
  bool _done = false;

  String message = '';
  MessageKind messageKind = MessageKind.info;
  int mistakes = 0;
  int hintsUsed = 0;
  HintView? hintView;

  /// 3 stars for a clean run, 2 for a couple of slips or hints, 1 otherwise.
  /// Finishing always earns at least one.
  int get starsEarned {
    final slips = mistakes + hintsUsed;
    return slips == 0 ? 3 : (slips <= 2 ? 2 : 1);
  }

  /// How far the person is in a multi-part exercise, if it has parts.
  String? get progressLabel => null;

  Future<void> onMove(Move move) async {}
  void onTap(Square square) {}

  /// Shows the next, more specific hint.
  void hint() {
    final next = nextHint((hintView?.level ?? 0) + 1);
    if (next == null) return;
    hintsUsed++;
    hintView = next;
    notifyListeners();
  }

  @protected
  HintView? nextHint(int level);

  void reset();

  @protected
  void finish(String text) {
    _done = true;
    message = text;
    messageKind = MessageKind.good;
    hintView = null;
    notifyListeners();
  }

  @protected
  void say(String text, MessageKind kind) {
    message = text;
    messageKind = kind;
    notifyListeners();
  }

  @protected
  HintView? moveHint(int level, Square? piece, Square? target, {String? last}) {
    if (piece == null || target == null) return null;
    return switch (level) {
      1 => HintView(level: 1, text: 'Look at the marked piece.', piece: piece),
      2 => HintView(level: 2, text: 'It moves to the marked square.', piece: piece, target: target),
      3 => HintView(level: 3, text: last ?? 'Here is the move.', piece: piece, target: target),
      _ => null,
    };
  }
}

// ---------------------------------------------------------------------------
// Tap a named square
// ---------------------------------------------------------------------------

/// "Tap the square e4": learning the names of the squares.
class TapExercise extends Exercise {
  TapExercise(super.prompt, {required List<String> targets, this.fen = _standard})
      : targets = [for (final t in targets) Square.fromName(t)];

  final List<Square> targets;
  final String fen;

  static const _standard = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR';

  @override
  ExerciseRun start() => TapRun(this);
}

class TapRun extends ExerciseRun {
  TapRun(this.exercise) : super(exercise.prompt) {
    reset();
  }

  final TapExercise exercise;
  int _index = 0;

  Square get target => exercise.targets[_index];

  @override
  String get fen => exercise.fen;

  @override
  Side? get userSide => null;

  @override
  Map<Square, Set<Square>> get validMoves => const {};

  @override
  String? get progressLabel =>
      exercise.targets.length > 1 ? '${_index + 1} of ${exercise.targets.length}' : null;

  @override
  String get prompt => 'Tap the square ${target.name}.';

  @override
  void reset() {
    _index = 0;
    message = '';
    messageKind = MessageKind.info;
  }

  @override
  void onTap(Square square) {
    if (done) return;
    if (square == target) {
      if (_index + 1 >= exercise.targets.length) {
        finish('Yes, that is ${square.name}. You know your squares!');
      } else {
        _index++;
        say('Yes, that is ${square.name}. Next one.', MessageKind.good);
      }
    } else {
      mistakes++;
      say('That is ${square.name}. Look for ${target.name}: letter ${target.file.name}, number ${target.rank.name}.',
          MessageKind.wrong);
    }
  }

  @override
  HintView? nextHint(int level) => switch (level) {
        1 => HintView(level: 1, text: 'The letter is ${target.file.name}. Letters run along the bottom.'),
        2 => HintView(level: 2, text: 'The number is ${target.rank.name}. Numbers run up the side.'),
        3 => HintView(level: 3, text: 'Here it is.', target: target),
        _ => null,
      };
}

// ---------------------------------------------------------------------------
// Collect the stars with one piece
// ---------------------------------------------------------------------------

/// A one-piece mini-game: move around the board and land on every star.
/// There is nothing to lose: any move that the piece can make is fine.
class CollectExercise extends Exercise {
  CollectExercise(super.prompt, {required this.boardFen, required List<String> stars})
      : stars = {for (final s in stars) Square.fromName(s)};

  /// Pieces only, e.g. `8/8/8/8/8/8/8/R7`. White moves.
  final String boardFen;
  final Set<Square> stars;

  @override
  ExerciseRun start() => CollectRun(this);
}

class CollectRun extends ExerciseRun {
  CollectRun(this.exercise) : super(exercise.prompt) {
    reset();
  }

  final CollectExercise exercise;
  late Board _board;
  late Set<Square> _stars;
  Move? _last;
  int moves = 0;

  @override
  String get fen => _board.fen;

  @override
  Move? get lastMove => _last;

  @override
  Side? get userSide => Side.white;

  @override
  Set<Square> get starSquares => _stars;

  @override
  Map<Square, Set<Square>> get validMoves =>
      done ? const {} : freeValidMoves(_board, Side.white);

  @override
  String? get progressLabel =>
      exercise.stars.length > 1 ? '${exercise.stars.length - _stars.length} of ${exercise.stars.length} stars' : null;

  @override
  void reset() {
    _board = Board.parseFen(exercise.boardFen);
    _stars = {...exercise.stars};
    _last = null;
    moves = 0;
    message = '';
    messageKind = MessageKind.info;
    hintView = null;
  }

  @override
  Future<void> onMove(Move move) async {
    if (done || move is! NormalMove) return;
    if (!(validMoves[move.from]?.contains(move.to) ?? false)) return;
    _board = freeApply(_board, move.from, move.to);
    _last = NormalMove(from: move.from, to: move.to);
    moves++;
    hintView = null;
    if (_stars.remove(move.to)) {
      if (_stars.isEmpty) {
        finish('You collected every star in $moves ${moves == 1 ? 'move' : 'moves'}!');
        return;
      }
      say('Got a star! ${_stars.length} to go.', MessageKind.good);
    } else {
      say('Nice move. Keep going for the stars.', MessageKind.info);
    }
  }

  (Square, Square)? _bestStep() {
    (Square, Square)? best;
    var bestLength = 99;
    for (final from in validMoves.keys) {
      for (final star in _stars) {
        final step = firstStepToward(_board, from, {star});
        if (step == null) continue;
        // Compare routes by counting steps.
        final length = _routeLength(from, star);
        if (length < bestLength) {
          bestLength = length;
          best = (from, step);
        }
      }
    }
    return best;
  }

  int _routeLength(Square from, Square star) {
    var board = _board;
    var at = from;
    for (var i = 1; i <= 8; i++) {
      final step = firstStepToward(board, at, {star});
      if (step == null) return 99;
      if (step == star) return i;
      board = freeApply(board, at, step);
      at = step;
    }
    return 99;
  }

  @override
  HintView? nextHint(int level) {
    final step = _bestStep();
    if (step == null) return null;
    return moveHint(level, step.$1, step.$2, last: 'Move the piece to the marked square.');
  }
}

// ---------------------------------------------------------------------------
// Play by the real rules
// ---------------------------------------------------------------------------

enum VerdictKind { success, wrong, keepGoing }

class Verdict {
  const Verdict.success([this.message]) : kind = VerdictKind.success;
  const Verdict.wrong(this.message) : kind = VerdictKind.wrong;
  const Verdict.keepGoing([this.message]) : kind = VerdictKind.keepGoing;
  final VerdictKind kind;
  final String? message;
}

/// Picks the reply of the other side in an exercise.
typedef LessonOpponent = Move? Function(Position position);

/// What counts as solving a [RulesExercise].
abstract class RulesGoal {
  const RulesGoal();

  /// The verdict on [move], which [userMoves] moves into the exercise turned
  /// [before] into [after].
  Verdict judge(Position before, Move move, Position after, int userMoves);

  /// The verdict once the opponent has replied (default: carry on).
  Verdict judgeReply(Position afterUser, Move reply, Position afterReply, int userMoves) =>
      const Verdict.keepGoing();

  /// A move that would solve it from [position], for hints, or null.
  Move? hintMove(Position position, LessonOpponent? opponent, {int userMoves = 0});

  /// Succeeds when the move played is one of [accepted] (UCI, castling written
  /// as king takes rook, e.g. `e1h1`).
  factory RulesGoal.oneOf(
    Set<String> accepted, {
    Map<String, String> wrong = const {},
    String wrongDefault = 'Not quite. Have another look.',
    String? success,
  }) =>
      _OneOf(accepted, wrong: wrong, wrongDefault: wrongDefault, success: success);

  /// Succeeds when [test] is true for the move played.
  factory RulesGoal.matching(
    bool Function(Position before, Move move, Position after) test, {
    String wrongDefault = 'Not quite. Have another look.',
    String? Function(Position before, Move move, Position after)? wrongMessage,
    String? success,
  }) =>
      _Matching(test, wrongDefault: wrongDefault, wrongMessage: wrongMessage, success: success);

  /// Deliver checkmate within [maxMoves] of your own moves. The opponent
  /// replies in between.
  factory RulesGoal.mateWithin(int maxMoves, {String? success}) = _MateWithin;
}

class _OneOf extends RulesGoal {
  const _OneOf(this.accepted,
      {this.wrong = const {}, this.wrongDefault = 'Not quite. Have another look.', this.success});
  final Set<String> accepted;
  final Map<String, String> wrong;
  final String wrongDefault;
  final String? success;

  @override
  Verdict judge(Position before, Move move, Position after, int userMoves) {
    if (accepted.contains(move.uci)) return Verdict.success(success);
    return Verdict.wrong(wrong[move.uci] ?? wrongDefault);
  }

  @override
  Move? hintMove(Position position, LessonOpponent? opponent, {int userMoves = 0}) {
    for (final uci in accepted) {
      final m = Move.parse(uci);
      if (m != null && position.isLegal(m)) return m;
    }
    return null;
  }
}

class _Matching extends RulesGoal {
  const _Matching(this.test,
      {this.wrongDefault = 'Not quite. Have another look.', this.wrongMessage, this.success});
  final bool Function(Position, Move, Position) test;
  final String wrongDefault;
  final String? Function(Position, Move, Position)? wrongMessage;
  final String? success;

  @override
  Verdict judge(Position before, Move move, Position after, int userMoves) {
    if (test(before, move, after)) return Verdict.success(success);
    return Verdict.wrong(wrongMessage?.call(before, move, after) ?? wrongDefault);
  }

  @override
  Move? hintMove(Position position, LessonOpponent? opponent, {int userMoves = 0}) {
    for (final entry in position.legalMoves.entries) {
      for (final to in entry.value.squares) {
        final isPromotion = position.board.roleAt(entry.key) == Role.pawn &&
            (to.rank == Rank.first || to.rank == Rank.eighth);
        final candidates = isPromotion
            ? [for (final r in [Role.queen, Role.rook, Role.bishop, Role.knight]) NormalMove(from: entry.key, to: to, promotion: r)]
            : [NormalMove(from: entry.key, to: to)];
        for (final m in candidates) {
          final move = position.normalizeMove(m);
          if (test(position, move, position.play(move))) return move;
        }
      }
    }
    return null;
  }
}

class _MateWithin extends RulesGoal {
  const _MateWithin(this.maxMoves, {this.success});
  final int maxMoves;
  final String? success;

  @override
  Verdict judge(Position before, Move move, Position after, int userMoves) {
    if (after.isCheckmate) return Verdict.success(success ?? 'Checkmate!');
    if (after.isStalemate) {
      return const Verdict.wrong(
          'That is stalemate, which is a draw. The king has no move but is not in check. Try a different move.');
    }
    if (after.isInsufficientMaterial) {
      return const Verdict.wrong('Only the kings are left, so it is a draw. Keep your piece safe!');
    }
    return const Verdict.keepGoing();
  }

  @override
  Verdict judgeReply(Position afterUser, Move reply, Position afterReply, int userMoves) {
    final side = afterUser.turn.opposite;
    final before = _count(afterUser, side);
    if (_count(afterReply, side) < before) {
      return const Verdict.wrong('The king took your piece! Keep it out of the king\'s reach.');
    }
    if (userMoves >= maxMoves) {
      return const Verdict.wrong('Not checkmate in time. Try again and keep the king boxed in.');
    }
    return const Verdict.keepGoing();
  }

  static int _count(Position p, Side side) =>
      p.board.pieces.where((e) => e.$2.color == side).length;

  @override
  Move? hintMove(Position position, LessonOpponent? opponent, {int userMoves = 0}) =>
      solveMate(position, opponent, maxMoves - userMoves);
}

/// A move that forces checkmate within [maxMoves] of the mover's moves against
/// the scripted [opponent], or null. Used for hints and to check lesson content.
Move? solveMate(Position position, LessonOpponent? opponent, int maxMoves) {
  final me = position.turn;
  bool wins(Position p, int movesLeft) {
    for (final entry in p.legalMoves.entries) {
      for (final to in entry.value.squares) {
        final isPromotion = p.board.roleAt(entry.key) == Role.pawn &&
            (to.rank == Rank.first || to.rank == Rank.eighth);
        final raw = NormalMove(from: entry.key, to: to, promotion: isPromotion ? Role.queen : null);
        final m = p.normalizeMove(raw);
        final next = p.play(m);
        if (next.isCheckmate) return true;
        if (movesLeft <= 1 || next.isGameOver) continue;
        final reply = opponent?.call(next);
        if (reply == null) continue;
        final after = next.play(reply);
        if (_MateWithin._count(after, me) < _MateWithin._count(p, me)) continue;
        if (after.isGameOver) continue;
        if (wins(after, movesLeft - 1)) return true;
      }
    }
    return false;
  }

  for (final entry in position.legalMoves.entries) {
    for (final to in entry.value.squares) {
      final isPromotion = position.board.roleAt(entry.key) == Role.pawn &&
          (to.rank == Rank.first || to.rank == Rank.eighth);
      final raw = NormalMove(from: entry.key, to: to, promotion: isPromotion ? Role.queen : null);
      final m = position.normalizeMove(raw);
      final next = position.play(m);
      if (next.isCheckmate) return m;
      if (maxMoves <= 1 || next.isGameOver) continue;
      final reply = opponent?.call(next);
      if (reply == null) continue;
      final after = next.play(reply);
      if (_MateWithin._count(after, me) < _MateWithin._count(position, me)) continue;
      if (after.isGameOver) continue;
      if (wins(after, maxMoves - 1)) return m;
    }
  }
  return null;
}

/// A bare king that runs for the middle of the board, grabbing any piece it
/// can. Predictable, so lessons on checkmate always work the same way.
Move? kingRunner(Position position) {
  Move? best;
  var bestScore = 1 << 30;
  for (final entry in position.legalMoves.entries) {
    for (final to in entry.value.squares) {
      final capture = position.board.pieceAt(to) != null;
      final dx = (to.file.value * 2 - 7).abs();
      final dy = (to.rank.value * 2 - 7).abs();
      final score = (capture ? -1000 : 0) + dx + dy;
      if (score < bestScore) {
        bestScore = score;
        best = NormalMove(from: entry.key, to: to);
      }
    }
  }
  return best;
}

/// A task played on the real board with all the rules: find the right move,
/// or play a short sequence such as a checkmate.
class RulesExercise extends Exercise {
  const RulesExercise(
    super.prompt, {
    required this.fen,
    required this.goal,
    this.opponent,
    this.hintLast,
  });

  /// Full FEN. The side to move is the person.
  final String fen;
  final RulesGoal goal;
  final LessonOpponent? opponent;
  final String? hintLast;

  @override
  ExerciseRun start() => RulesRun(this);
}

class RulesRun extends ExerciseRun {
  RulesRun(this.exercise, {this.replyDelay = Duration.zero}) : super(exercise.prompt) {
    reset();
  }

  final RulesExercise exercise;

  /// Pause before the opponent answers, so the person can see their own move.
  Duration replyDelay;

  late Position _start;
  late Position _position;
  Move? _last;
  int _userMoves = 0;
  bool _waiting = false;

  Position get position => _position;
  int get userMoves => _userMoves;

  @override
  String get fen => _position.fen;

  @override
  Move? get lastMove => _last;

  @override
  Side get orientation => _start.turn;

  @override
  Side? get userSide => _start.turn;

  @override
  Side get turn => _position.turn;

  @override
  Square? get checkSquare => _position.isCheck ? _position.board.kingOf(_position.turn) : null;

  @override
  Map<Square, Set<Square>> get validMoves =>
      done || _waiting || _position.turn != userSide ? const {} : makeLegalMoves(_position);

  @override
  void reset() {
    _start = Chess.fromSetup(Setup.parseFen(exercise.fen));
    _position = _start;
    _last = null;
    _userMoves = 0;
    _waiting = false;
    hintView = null;
  }

  @override
  Future<void> onMove(Move move) async {
    if (done || _waiting || _position.turn != userSide) return;
    move = _position.normalizeMove(move);
    if (!_position.isLegal(move)) return;
    final before = _position;
    final after = before.play(move);
    _userMoves++;
    final verdict = exercise.goal.judge(before, move, after, _userMoves);
    hintView = null;
    switch (verdict.kind) {
      case VerdictKind.success:
        _position = after;
        _last = move;
        finish(verdict.message ?? 'Well done!');
      case VerdictKind.wrong:
        mistakes++;
        reset();
        say(verdict.message ?? 'Not quite. Try again.', MessageKind.wrong);
      case VerdictKind.keepGoing:
        _position = after;
        _last = move;
        say(verdict.message ?? 'Good. Keep going.', MessageKind.info);
        await _opponentReplies(after);
    }
  }

  Future<void> _opponentReplies(Position afterUser) async {
    final opponent = exercise.opponent;
    if (opponent == null || afterUser.isGameOver) return;
    _waiting = true;
    notifyListeners();
    if (replyDelay > Duration.zero) await Future<void>.delayed(replyDelay);
    final reply = opponent(afterUser);
    _waiting = false;
    if (reply == null) return;
    final afterReply = afterUser.play(reply);
    final verdict = exercise.goal.judgeReply(afterUser, reply, afterReply, _userMoves);
    _position = afterReply;
    _last = reply;
    if (verdict.kind == VerdictKind.wrong) {
      mistakes++;
      reset();
      say(verdict.message ?? 'Try again.', MessageKind.wrong);
    } else {
      say(verdict.message ?? 'Your move.', MessageKind.info);
    }
  }

  @override
  HintView? nextHint(int level) {
    final move = exercise.goal.hintMove(_position, exercise.opponent, userMoves: _userMoves);
    if (move is! NormalMove) return null;
    return moveHint(level, move.from, move.to, last: exercise.hintLast ?? 'Play the marked move.');
  }
}
