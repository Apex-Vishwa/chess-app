import 'dart:async';
import 'dart:math';

import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';

import '../bot/bot_service.dart';
import '../review/game_reviewer.dart';
import '../puzzles/mistake_store.dart';
import '../review/review_models.dart';
import '../settings/app_settings.dart';
import '../theme.dart';

/// Where the reviewer (and its engine) comes from. Tests pass a scripted one.
typedef ReviewerProvider = Future<GameReviewer> Function();

/// Step through a finished game with Stockfish's opinion of every move,
/// in plain words. Also lets the player try other moves ("what if"), watch the
/// game play on its own, and re-try the moves that went wrong.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.moves,
    this.humanSide,
    this.opponentName,
    this.reviewerProvider,
    this.autoPlayInterval = const Duration(milliseconds: 1300),
  });

  final List<Move> moves;

  /// The person's side in a game against a bot; null for pass and play.
  final Side? humanSide;
  final String? opponentName;
  final ReviewerProvider? reviewerProvider;
  final Duration autoPlayInterval;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final List<Position> _positions;
  late final ChessboardController _controller;

  GameReviewer? _reviewer;
  GameReview? _review;
  int _done = 0;
  bool _failed = false;
  bool _disposed = false;

  /// Position shown: after this many moves of the real game.
  int _ply = 0;

  // "What if": a side line started from game position [_varBase].
  int? _varBase;
  final List<Move> _var = [];
  final List<Position> _varPos = [];
  final List<PositionEval?> _varEvals = [];
  final List<MoveReview?> _varReviews = [];
  final Map<int, List<Move>> _savedLines = {};
  Future<void> _evalQueue = Future.value();

  // Mistake check.
  int? _quiz; // index into review.moves
  bool _quizRevealed = false;

  final _scroll = ScrollController();
  Timer? _auto;
  bool get _playing => _auto != null;

  bool get _inVar => _varBase != null;
  Position get _position => _inVar ? _varPos.last : _positions[_ply];
  PositionEval? get _eval =>
      _inVar ? _varEvals.last : _review?.positionEvals[_ply];

  @override
  void initState() {
    super.initState();
    _positions = [Chess.initial];
    for (final m in widget.moves) {
      _positions.add(_positions.last.play(m));
    }
    _controller = ChessboardController(game: _gameData());
    _start();
  }

  @override
  void dispose() {
    _disposed = true;
    _auto?.cancel();
    _controller.dispose();
    _scroll.dispose();
    if (widget.reviewerProvider == null) BotService.instance.pause();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _failed = false;
      _done = 0;
    });
    try {
      final reviewer = _reviewer ??=
          await (widget.reviewerProvider ??
              () async => GameReviewer((await BotService.instance.player())))();
      final review = await reviewer.review(
        widget.moves,
        isCancelled: () => _disposed,
        onProgress: (done, total) {
          if (mounted) setState(() => _done = done);
        },
      );
      if (!mounted || review == null) return;
      setState(() => _review = review);
      _sync(animate: false);
      _keepMistakes(review);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Saves the player's mistakes from a bot game so they come back as puzzles.
  Future<void> _keepMistakes(GameReview review) async {
    final human = widget.humanSide;
    if (human == null) return;
    try {
      final store = MistakeStore.instance;
      await store.load();
      await store.addFromReview(moves: review.moves, positions: _positions, human: human);
    } catch (_) {
      // Saving puzzles is a bonus; never get in the way of the review.
    }
  }

  // ---- names and words --------------------------------------------------

  String _name(Side side) {
    final human = widget.humanSide;
    if (human == null) return side == Side.white ? 'White' : 'Black';
    return side == human ? 'You' : (widget.opponentName ?? 'Opponent');
  }

  String _be(Side side) =>
      _name(side) == 'You' ? 'You are' : '${_name(side)} is';

  String _played(Side side) => '${_name(side)} played';

  String _evalWords(int whiteCp) {
    final side = whiteCp >= 0 ? Side.white : Side.black;
    final abs = whiteCp.abs();
    if (isMateScore(whiteCp)) {
      final n = mateIn(whiteCp);
      if (n <= 0) return '${_name(side)} won by checkmate.';
      return '${_name(side)} can force checkmate in $n.';
    }
    if (abs < 40) return 'The position is about equal.';
    if (abs < 120) return '${_be(side)} slightly better.';
    if (abs < 300) return '${_be(side)} clearly better.';
    return '${_be(side)} winning.';
  }

  // ---- board ------------------------------------------------------------

  GameData _gameData() {
    final p = _inVar || _review != null ? _position : _positions[_ply];
    final ready = _review != null;
    final PlayerSide side = !ready || p.isGameOver
        ? PlayerSide.none
        : (p.turn == Side.white ? PlayerSide.white : PlayerSide.black);
    Move? last;
    if (_inVar) {
      last = _var.isEmpty ? null : _var.last;
    } else if (_ply > 0) {
      last = widget.moves[_ply - 1];
    }
    return GameData(
      fen: p.fen,
      lastMove: last,
      playerSide: side,
      validMoves: makeLegalMoves(p),
      sideToMove: p.turn,
      kingSquareInCheck: p.isCheck ? p.board.kingOf(p.turn) : null,
    );
  }

  void _sync({bool animate = true}) {
    _controller.updatePosition(
      _gameData(),
      animate: animate,
      resetPremove: true,
    );
    setState(() {});
  }

  Side get _orientation => widget.humanSide ?? Side.white;

  void _onMove(Move raw, {bool? viaDragAndDrop}) {
    final p = _position;
    final move = p.normalizeMove(raw);
    if (!p.isLegal(move)) return;
    if (!_inVar &&
        _ply < widget.moves.length &&
        move.uci == widget.moves[_ply].uci) {
      _goTo(_ply + 1, keepQuiz: _quiz != null);
      return;
    }
    if (!_inVar) _beginVariation(_ply);
    _extendVariation(move);
  }

  // ---- moving through the game -----------------------------------------

  void _stopAuto() {
    _auto?.cancel();
    _auto = null;
  }

  void _goTo(int ply, {bool keepQuiz = false}) {
    final n = widget.moves.length;
    final target = ply.clamp(0, n);
    final animate = (target - _ply).abs() == 1 && !_inVar;
    _varBase = null;
    _var.clear();
    _varPos.clear();
    _varEvals.clear();
    _varReviews.clear();
    _ply = target;
    if (!keepQuiz) {
      _quiz = null;
      _quizRevealed = false;
    }
    if (_ply >= n) _stopAuto();
    _sync(animate: animate);
  }

  void _toggleAuto() {
    if (_playing) {
      setState(_stopAuto);
      return;
    }
    if (_ply >= widget.moves.length || _inVar) _goTo(0);
    setState(() {
      _auto = Timer.periodic(widget.autoPlayInterval, (_) {
        if (!mounted) return;
        if (_ply >= widget.moves.length) {
          setState(_stopAuto);
        } else {
          _goTo(_ply + 1);
        }
      });
    });
  }

  // ---- what if ----------------------------------------------------------

  void _beginVariation(int base) {
    _stopAuto();
    _varBase = base;
    _var.clear();
    _varPos
      ..clear()
      ..add(_positions[base]);
    _varEvals
      ..clear()
      ..add(_review!.positionEvals[base]);
    _varReviews.clear();
  }

  void _extendVariation(Move move) {
    final from = _varPos.last;
    if (!from.isLegal(move)) return;
    final to = from.play(move);
    _var.add(move);
    _varPos.add(to);
    _varEvals.add(null);
    _varReviews.add(null);
    _savedLines[_varBase!] = List.of(_var);
    _sync();
    final index = _var.length; // position index of [to]
    final reviewer = _reviewer!;
    _evalQueue = _evalQueue.then((_) async {
      if (_disposed) return;
      PositionEval eval;
      try {
        eval = await reviewer.evaluate(to);
      } catch (_) {
        return;
      }
      if (!mounted ||
          _varPos.length <= index ||
          !identical(_varPos[index], to)) {
        return;
      }
      final before = _varEvals[index - 1];
      setState(() {
        _varEvals[index] = eval;
        if (before != null) {
          _varReviews[index - 1] = GameReviewer.assemble(
            [move],
            [_varPos[index - 1], to],
            [before, eval],
          ).moves.single;
        }
      });
    });
  }

  void _takeBack() {
    if (_var.isEmpty) return;
    _var.removeLast();
    _varPos.removeLast();
    _varEvals.removeLast();
    _varReviews.removeLast();
    if (_var.isEmpty) {
      final base = _varBase!;
      _savedLines.remove(base);
      _goTo(base, keepQuiz: _quiz != null);
    } else {
      _savedLines[_varBase!] = List.of(_var);
      _sync();
    }
  }

  void _backToGame() => _goTo(_varBase ?? _ply, keepQuiz: _quiz != null);

  void _reopenLine() {
    final line = _savedLines[_ply];
    if (line == null || _review == null) return;
    _beginVariation(_ply);
    for (final m in line) {
      _extendVariation(m);
    }
  }

  // ---- mistake check ----------------------------------------------------

  List<int> get _checkable {
    final review = _review;
    if (review == null) return const [];
    final human = widget.humanSide;
    return [
      for (final i in review.mistakeIndexes)
        if (human == null || review.moves[i].side == human) i,
    ];
  }

  void _startQuiz(int index) {
    _stopAuto();
    _goTo(index);
    setState(() {
      _quiz = index;
      _quizRevealed = false;
    });
    if (_scroll.hasClients) {
      _scroll.animateTo(0,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    }
  }

  void _nextQuiz() {
    final list = _checkable;
    final current = _quiz ?? -1;
    final next = list.where((i) => i > current).toList();
    if (next.isEmpty) {
      _goTo(widget.moves.length);
      return;
    }
    _startQuiz(next.first);
  }

  // ---- screen -----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Game review',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final boardSize = min(box.maxWidth - 32, box.maxHeight * 0.5);
            return SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: max(boardSize, 280)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_review != null) _evalBar(c),
                      const SizedBox(height: 8),
                      Chessboard(
                        controller: _controller,
                        size: boardSize,
                        orientation: _orientation,
                        onMove: _onMove,
                        settings: ChessboardSettings(
                          colorScheme: AppSettings.instance.boardColors,
                          pieceAssets: AppSettings.instance.pieceSet.assets,
                          enableCoordinates: true,
                          animationDuration: const Duration(milliseconds: 180),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_review == null)
                        _progressCard(c)
                      else
                        ..._reviewBody(c),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _progressCard(AppColors c) {
    final total = _positions.length;
    if (_failed) {
      return _card(c, [
        const Text(
          'The review could not start',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'The chess engine did not start on this phone.',
          style: TextStyle(fontSize: 14, color: c.ink2),
        ),
        const SizedBox(height: 10),
        FilledButton(onPressed: _start, child: const Text('Try again')),
      ]);
    }
    return _card(c, [
      const Text(
        'Checking every move…',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 4),
      Text(
        'Stockfish is looking at position $_done of $total. This stays on your phone.',
        style: TextStyle(fontSize: 14, color: c.ink2),
      ),
      const SizedBox(height: 10),
      LinearProgressIndicator(value: total == 0 ? null : _done / total),
    ]);
  }

  Widget _card(AppColors c, List<Widget> children) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: c.surface,
      border: Border.all(color: c.line),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _evalBar(AppColors c) {
    final eval = _eval;
    final whiteCp = eval == null ? 0 : eval.whiteCp(_position.turn);
    final white = winPercent(whiteCp) / 100;
    final fraction = _orientation == Side.white ? white : 1 - white;
    return Semantics(
      label: eval == null ? 'Working out who is better' : _evalWords(whiteCp),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: c.line),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: fraction),
              duration: const Duration(milliseconds: 250),
              builder: (_, f, _) => Row(
                children: [
                  // The side at the bottom of the board is on the left.
                  Expanded(
                    flex: max(1, (f * 1000).round()),
                    child: Container(
                      color: _orientation == Side.white
                          ? const Color(0xFFF4F4F2)
                          : const Color(0xFF2A2F37),
                    ),
                  ),
                  Expanded(
                    flex: max(1, ((1 - f) * 1000).round()),
                    child: Container(
                      color: _orientation == Side.white
                          ? const Color(0xFF2A2F37)
                          : const Color(0xFFF4F4F2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _reviewBody(AppColors c) {
    final review = _review!;
    final n = widget.moves.length;
    return [
      Row(
        children: [
          _navButton(
            Icons.first_page_rounded,
            'First move',
            _inVar || _ply > 0 ? () => _goTo(0) : null,
          ),
          const SizedBox(width: 8),
          _navButton(
            Icons.chevron_left_rounded,
            'Previous move',
            _inVar ? _takeBack : (_ply > 0 ? () => _goTo(_ply - 1) : null),
          ),
          const SizedBox(width: 8),
          _navButton(
            _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            _playing ? 'Pause' : 'Play the game',
            n == 0 ? null : _toggleAuto,
            selected: _playing,
          ),
          const SizedBox(width: 8),
          _navButton(
            Icons.chevron_right_rounded,
            'Next move',
            !_inVar && _ply < n ? () => _goTo(_ply + 1) : null,
          ),
          const SizedBox(width: 8),
          _navButton(
            Icons.last_page_rounded,
            'Last move',
            _inVar || _ply < n ? () => _goTo(n) : null,
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (_quiz != null) ...[_quizCard(c, review), const SizedBox(height: 10)],
      if (_inVar) _whatIfCard(c) else _moveCard(c, review),
      const SizedBox(height: 10),
      if (_quiz == null || _quizRevealed || _inVar) _suggestionsCard(c),
      if (_quiz == null || _quizRevealed || _inVar) const SizedBox(height: 10),
      _movesWrap(c, review),
      const SizedBox(height: 10),
      _summaryCard(c, review),
    ];
  }

  Widget _navButton(
    IconData icon,
    String label,
    VoidCallback? onTap, {
    bool selected = false,
  }) {
    final c = context.colors;
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        enabled: onTap != null,
        child: Material(
          color: selected ? c.accentSoft : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: c.line),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Opacity(
              opacity: onTap == null ? 0.4 : 1,
              child: SizedBox(
                height: 48,
                child: Icon(icon, color: selected ? c.accentInk : c.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Label styling: colour plus an icon, so colour is never the only clue.
  (Color, IconData) _labelStyle(MoveLabel l, AppColors c) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (l) {
      MoveLabel.great => (c.accentText, Icons.star_rounded),
      MoveLabel.good => (
        dark ? const Color(0xFF8CC4F5) : const Color(0xFF1F5E9E),
        Icons.check_circle_outline_rounded,
      ),
      MoveLabel.inaccuracy => (
        dark ? const Color(0xFFE8B04A) : const Color(0xFF8A5200),
        Icons.error_outline_rounded,
      ),
      MoveLabel.mistake => (
        dark ? const Color(0xFFFF9A92) : const Color(0xFFB3261E),
        Icons.cancel_outlined,
      ),
    };
  }

  Widget _labelChip(MoveLabel l, AppColors c) {
    final (color, icon) = _labelStyle(l, c);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 5),
          Text(
            l.title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _moveCard(AppColors c, GameReview review) {
    if (_ply == 0) {
      return _card(c, [
        const Text(
          'Start of the game',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'Step through with the arrows, or press play to watch it. '
          'Move any piece to try a different idea.',
          style: TextStyle(fontSize: 14, height: 1.4, color: c.ink2),
        ),
        if (_savedLines[0] != null) _reopenButton(),
      ]);
    }
    final m = review.moves[_ply - 1];
    final quizHidden = _quiz != null && !_quizRevealed;
    return _card(c, [
      Row(
        children: [
          Expanded(
            child: Text(
              '${_played(m.side)} ${m.san}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
          _labelChip(m.label, c),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        quizHidden ? 'Try the position first, then look.' : m.reason,
        style: TextStyle(fontSize: 14, height: 1.4, color: c.ink2),
      ),
      const SizedBox(height: 6),
      Text(
        _evalWords(review.evalsWhiteCp[_ply]),
        style: TextStyle(fontSize: 13, color: c.muted),
      ),
      if (_savedLines[_ply] != null) _reopenButton(),
    ]);
  }

  Widget _reopenButton() => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(
      onPressed: _reopenLine,
      child: const Text('Open your what-if line'),
    ),
  );

  Widget _whatIfCard(AppColors c) {
    final last = _varReviews.isEmpty ? null : _varReviews.last;
    final pending = _varEvals.last == null;
    final san = StringBuffer();
    var p = _varPos.first;
    for (var i = 0; i < _var.length; i++) {
      final (next, s) = p.makeSan(_var[i]);
      if (p.turn == Side.white) {
        san.write('${p.fullmoves}. ');
      } else if (i == 0) {
        san.write('${p.fullmoves}… ');
      }
      san.write('$s ');
      p = next;
    }
    return _card(c, [
      Row(
        children: [
          Expanded(
            child: Text(
              'What if…',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
          if (last != null) _labelChip(last.label, c),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        san.toString().trim(),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 6),
      Text(
        pending ? 'Stockfish is thinking about it…' : (last?.reason ?? ''),
        style: TextStyle(fontSize: 14, height: 1.4, color: c.ink2),
      ),
      if (!pending) ...[
        const SizedBox(height: 6),
        Text(
          _evalWords(_eval!.whiteCp(_position.turn)),
          style: TextStyle(fontSize: 13, color: c.muted),
        ),
      ],
      const SizedBox(height: 8),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          TextButton.icon(
            onPressed: _takeBack,
            icon: const Icon(Icons.undo_rounded, size: 18),
            label: const Text('Take back'),
          ),
          FilledButton(
            onPressed: _backToGame,
            child: const Text('Back to the game'),
          ),
        ],
      ),
    ]);
  }

  Widget _suggestionsCard(AppColors c) {
    final eval = _eval;
    final turn = _position.turn;
    if (eval == null) {
      return _card(c, [
        Text(
          'Best moves for ${_name(turn)}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text('Thinking…', style: TextStyle(fontSize: 14, color: c.muted)),
      ]);
    }
    if (eval.suggestions.isEmpty) {
      return _card(c, [
        Text(
          _position.isCheckmate
              ? 'Checkmate. The game ends here.'
              : 'The game is drawn here.',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ]);
    }
    final bestWin = winPercent(eval.suggestions.first.scoreCp);
    return _card(c, [
      Text(
        'Best moves for ${_name(turn)}',
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 2),
      Text(
        'Tap one to see what would happen.',
        style: TextStyle(fontSize: 12, color: c.muted),
      ),
      const SizedBox(height: 6),
      for (var i = 0; i < eval.suggestions.length; i++)
        _suggestionRow(
          c,
          eval.suggestions[i],
          i,
          bestWin - winPercent(eval.suggestions[i].scoreCp),
        ),
    ]);
  }

  Widget _suggestionRow(AppColors c, Suggestion s, int index, double behind) {
    final tag = index == 0
        ? 'Best'
        : behind <= 2
        ? 'Also strong'
        : behind <= 6
        ? 'Good'
        : 'Weaker';
    final follow = s.lineSan.skip(1).take(3).join(' ');
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        final move = s.move;
        if (!_inVar) {
          if (!_position.isLegal(move)) return;
          if (_ply < widget.moves.length &&
              move.uci == widget.moves[_ply].uci) {
            _goTo(_ply + 1, keepQuiz: _quiz != null);
            return;
          }
          _beginVariation(_ply);
        }
        _extendVariation(move);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              child: Text(
                s.san,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Text(
                follow.isEmpty ? '' : 'then $follow',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: c.muted),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: index == 0 ? c.accentSoft : c.surface2,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                tag,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: index == 0 ? c.accentInk : c.ink2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _movesWrap(AppColors c, GameReview review) {
    final chips = <Widget>[];
    for (var i = 0; i < review.moves.length; i++) {
      final m = review.moves[i];
      final selected = !_inVar && _ply == i + 1;
      final (color, icon) = _labelStyle(m.label, c);
      final number = m.side == Side.white ? '${i ~/ 2 + 1}. ' : '';
      chips.add(
        Semantics(
          button: true,
          label: '$number${m.san}, ${m.label.title}',
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _goTo(i + 1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? c.accentSoft : c.surface2,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (m.isError) Icon(icon, size: 13, color: color),
                  if (m.isError) const SizedBox(width: 3),
                  Text(
                    '$number${m.san}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: m.isError ? color : c.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return _card(c, [
      const Text(
        'All moves',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 6, children: chips),
    ]);
  }

  Widget _summaryCard(AppColors c, GameReview review) {
    final sides = widget.humanSide == null
        ? [Side.white, Side.black]
        : [widget.humanSide!, widget.humanSide!.opposite];
    final list = _checkable;
    return _card(c, [
      const Text(
        'How the game went',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      for (final side in sides) ...[
        Text(
          _name(side),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          '${review.accuracyFor(side)}% of moves were great or good. '
          '${review.countFor(side, MoveLabel.great)} great, '
          '${review.countFor(side, MoveLabel.good)} good, '
          '${_count(review.countFor(side, MoveLabel.inaccuracy), 'inaccuracy', 'inaccuracies')}, '
          '${_count(review.countFor(side, MoveLabel.mistake), 'mistake', 'mistakes')}.',
          style: TextStyle(fontSize: 13, height: 1.4, color: c.ink2),
        ),
        const SizedBox(height: 8),
      ],
      if (list.isEmpty)
        Text(
          'No mistakes to look at. Well played!',
          style: TextStyle(fontSize: 14, color: c.ink2),
        )
      else
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _startQuiz(list.first),
          icon: const Icon(Icons.psychology_alt_outlined),
          label: Text('Check your mistakes (${list.length})'),
        ),
    ]);
  }

  String _count(int n, String one, String many) => '$n ${n == 1 ? one : many}';

  Widget _quizCard(AppColors c, GameReview review) {
    final list = _checkable;
    final index = _quiz!;
    final m = review.moves[index];
    final position = list.indexOf(index) + 1;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.accentSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mistake check $position of ${list.length}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: c.accentInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_played(m.side)} ${m.san} here, and it was '
            '${m.label == MoveLabel.mistake ? 'a mistake' : 'an inaccuracy'}. '
            'Can you find something better? Move a piece on the board to try.',
            style: TextStyle(fontSize: 14, height: 1.4, color: c.accentInk),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              if (!_quizRevealed)
                OutlinedButton(
                  onPressed: () => setState(() => _quizRevealed = true),
                  child: const Text('Show the answer'),
                ),
              TextButton(
                onPressed: _nextQuiz,
                child: Text(list.last == index ? 'Finish' : 'Next mistake'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
