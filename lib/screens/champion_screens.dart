import 'dart:math';

import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';

import '../bot/bot_service.dart';
import '../champions/champions.dart';
import '../lessons/exercise.dart' show MessageKind;
import '../review/game_reviewer.dart';
import '../review/review_models.dart';
import '../l10n/strings.dart';
import '../live/live_service.dart' show LiveSource;
import '../theme.dart';
import 'live_screen.dart';
import 'lesson_screen.dart';

/// Looks at a position with the engine. Replaceable so tests need no engine.
typedef EngineView = Future<PositionEval> Function(Position position);

/// The engine on the phone, at a short thinking time.
Future<PositionEval> phoneEngineView(Position position) async {
  final reviewer = GameReviewer(await BotService.instance.player(), moveTimeMs: 600);
  return reviewer.evaluate(position);
}

/// What the champion study ended with.
class StudyResult {
  const StudyResult({required this.finished, required this.found, required this.asked});
  final bool finished;
  final int found;
  final int asked;

  /// Stars for a lesson: finishing always earns one.
  int get stars {
    if (asked == 0) return 3;
    final share = found / asked;
    return share >= 0.6 ? 3 : (share >= 0.3 ? 2 : 1);
  }
}

String _scoreWords(PositionEval eval, Position position) {
  final white = eval.whiteCp(position.turn);
  if (isMateScore(white)) {
    final n = mateIn(white);
    return '${white > 0 ? 'White' : 'Black'} has a forced checkmate in $n';
  }
  final pawns = (white.abs() / 100).toStringAsFixed(1);
  if (white.abs() < 30) return 'The position is about equal';
  final side = white > 0 ? 'White' : 'Black';
  final sign = white > 0 ? '+' : '-';
  return white.abs() < 150
      ? '$side is a little better ($sign$pawns)'
      : '$side is clearly better ($sign$pawns)';
}

String _engineLine(PositionEval eval, Position position, String playedSan) {
  final best = eval.suggestions.isEmpty ? null : eval.suggestions.first;
  final words = _scoreWords(eval, position);
  if (best == null) return 'Engine: $words.';
  final agrees = best.san == playedSan;
  return agrees
      ? "Engine's view: it agrees with $playedSan. $words."
      : "Engine's view: it would pick ${best.san}, but $playedSan was also strong. $words.";
}

// ---------------------------------------------------------------------------
// Champions list
// ---------------------------------------------------------------------------

class ChampionsScreen extends StatefulWidget {
  const ChampionsScreen({super.key, this.engine, this.embedded = false, this.liveSource});
  final EngineView? engine;
  final bool embedded;
  final LiveSource? liveSource;

  @override
  State<ChampionsScreen> createState() => _ChampionsScreenState();
}

class _ChampionsScreenState extends State<ChampionsScreen> {
  bool _live = false;
  EngineView? get engine => widget.engine;
  bool get embedded => widget.embedded;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScaffold(
      tabTitle: embedded ? context.tr('navChampions') : null,
      appBar: embedded ? null : AppBar(title: const Text('Champions'), backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _live
                  ? context.tr('liveIntro')
                  : 'Replay famous games move by move. At the key moments the replay stops and asks what you would play.',
              style: TextStyle(fontSize: 15, height: 1.4, color: c.ink2),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              for (final (live, label) in [(false, context.tr('tabFamous')), (true, context.tr('tabLive'))])
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: _live == live,
                    label: label,
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () => setState(() => _live = live),
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _live == live ? c.surface : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(label,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _live == live ? c.ink : c.muted)),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          if (_live)
            LiveView(source: widget.liveSource, onReplayFamous: () => setState(() => _live = false))
          else ...[
          _Tile(
            title: "Guess the champion's move",
            blurb: 'One position at a time, from any of the games',
            highlight: true,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => GuessMoveScreen(engine: engine),
            )),
          ),
          for (final champion in champions)
            _Tile(
              title: champion.name,
              blurb: '${champion.years} · ${champion.tagline}',
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ChampionScreen(champion: champion, engine: engine),
              )),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.blurb, required this.onTap, this.highlight = false});
  final String title;
  final String blurb;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        label: '$title. $blurb',
        excludeSemantics: true,
        child: Material(
          color: highlight ? c.accentSoft : c.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: highlight ? c.accent : c.line),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink)),
                    const SizedBox(height: 2),
                    Text(blurb, style: TextStyle(fontSize: 13.5, color: c.muted)),
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: c.muted),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class ChampionScreen extends StatelessWidget {
  const ChampionScreen({super.key, required this.champion, this.engine});
  final Champion champion;
  final EngineView? engine;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScaffold(
      appBar: AppBar(title: Text(champion.name), backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(champion.years, style: TextStyle(fontSize: 13.5, color: c.muted)),
          const SizedBox(height: 6),
          Text(champion.style, style: TextStyle(fontSize: 15.5, height: 1.45, color: c.ink)),
          const SizedBox(height: 18),
          Text('Games', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: 8),
          for (final g in champion.games)
            _Tile(
              title: g.title,
              blurb: '${g.white} vs ${g.black}, ${g.year}',
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => GameStudyScreen(game: g, engine: engine),
              )),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Replay with pauses
// ---------------------------------------------------------------------------

/// Replays a game move by move with notes. At each key moment it stops and asks
/// for the champion's move before showing it.
class GameStudyScreen extends StatefulWidget {
  const GameStudyScreen({super.key, required this.game, this.engine});
  final ChampionGame game;
  final EngineView? engine;

  @override
  State<GameStudyScreen> createState() => _GameStudyScreenState();
}

class _GameStudyScreenState extends State<GameStudyScreen> {
  late final ({List<Move> moves, List<Position> positions}) _replay = widget.game.replay();
  late final ChessboardController _controller;
  bool _started = false;
  int _ply = 0; // moves played on the board
  bool _guessing = false;
  final Set<int> _answered = {};
  int _found = 0;
  int _asked = 0;

  ChampionGame get game => widget.game;
  int get _total => _replay.moves.length;
  bool get _atEnd => _ply >= _total && !_guessing;

  GameData _data() {
    final pos = _replay.positions[_ply];
    return GameData(
      fen: pos.fen,
      lastMove: _ply == 0 ? null : _replay.moves[_ply - 1],
      playerSide: PlayerSide.none,
      validMoves: const {},
      sideToMove: pos.turn,
      kingSquareInCheck: pos.isCheck ? pos.board.kingOf(pos.turn) : null,
    );
  }

  @override
  void initState() {
    super.initState();
    _controller = ChessboardController(game: _data());
  }

  @override
  void dispose() {
    _controller.dispose();
    if (widget.engine == null && _usedEngine) BotService.instance.pause();
    super.dispose();
  }

  bool _usedEngine = false;

  void _show({bool animate = true}) {
    _controller.updatePosition(_data(), animate: animate, resetPremove: true);
  }

  void _forward() {
    if (_ply >= _total) return;
    final moment = game.momentAt(_ply);
    if (moment != null && !_answered.contains(_ply)) {
      setState(() => _guessing = true);
      return;
    }
    setState(() => _ply++);
    _show();
  }

  void _back() {
    if (_ply == 0) return;
    setState(() {
      _guessing = false;
      _ply--;
    });
    _show();
  }

  void _guessDone(bool found) {
    final ply = _ply;
    setState(() {
      _answered.add(ply);
      _asked++;
      if (found) _found++;
      _guessing = false;
      _ply++;
    });
    _show(animate: false);
  }

  String _moveTitle() {
    if (_ply == 0) return 'Start position';
    final n = (_ply + 1) ~/ 2;
    final before = _replay.positions[_ply - 1];
    final (_, san) = before.makeSan(_replay.moves[_ply - 1]);
    return _ply.isOdd ? '$n. $san' : '$n... $san';
  }

  StudyResult get _result => StudyResult(finished: _atEnd, found: _found, asked: _asked);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(game.title),
        leading: BackButton(onPressed: () => Navigator.of(context).pop(_result)),
      ),
      body: SafeArea(
        child: !_started
            ? _Intro(game: game, onStart: () => setState(() => _started = true))
            : _guessing
                ? GuessBoard(
                    key: ValueKey('guess-$_ply'),
                    game: game,
                    moment: game.momentAt(_ply)!,
                    position: _replay.positions[_ply],
                    answer: _replay.moves[_ply],
                    engine: _engine,
                    doneLabel: 'Continue the game',
                    onDone: _guessDone,
                  )
                : _replayView(c),
      ),
    );
  }

  EngineView get _engine {
    final custom = widget.engine;
    if (custom != null) return custom;
    _usedEngine = true;
    return phoneEngineView;
  }

  Widget _replayView(AppColors c) {
    final note = _ply == 0 ? null : game.notes[_ply - 1];
    final nextMoment = _ply < _total ? game.momentAt(_ply) : null;
    return LayoutBuilder(builder: (context, box) {
      final size = lessonBoardSize(box);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: size),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Expanded(
                    child: Text(_moveTitle(),
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.ink)),
                  ),
                  Text('$_ply of $_total', style: TextStyle(fontSize: 13, color: c.muted)),
                ]),
              ),
              Chessboard(
                controller: _controller,
                size: size,
                orientation: game.championSide,
                settings: lessonBoardSettings(),
              ),
              const SizedBox(height: 12),
              if (note != null) _Card(text: note),
              if (_atEnd) _Card(text: _endText(), good: true),
              if (nextMoment != null && !_answered.contains(_ply))
                _Card(text: 'Next up: a key moment. The replay will stop and ask what you would play.'),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _ply == 0 ? null : _back,
                    icon: const Icon(Icons.chevron_left_rounded),
                    label: const Text('Back'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _atEnd ? () => Navigator.of(context).pop(_result) : _forward,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.accent,
                      foregroundColor: c.onAccent,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: Text(_atEnd ? 'Done' : 'Next move',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      );
    });
  }

  String _endText() {
    final end = game.excerpt ? 'That is where this replay stops. ' : 'Result: ${game.result}. ';
    final score = _asked == 0 ? '' : 'You found $_found of $_asked key moves. ';
    return '$end$score';
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.text, this.good = false});
  final String text;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: good ? c.accentSoft : c.surface,
            border: Border.all(color: good ? c.accent : c.line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(text, style: TextStyle(fontSize: 15, height: 1.4, color: c.ink)),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.game, required this.onStart});
  final ChampionGame game;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${game.white} vs ${game.black}',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.ink)),
            const SizedBox(height: 4),
            Text('${game.year} · ${game.result}${game.excerpt ? ' · first moves only' : ''}',
                style: TextStyle(fontSize: 14, color: c.muted)),
            const SizedBox(height: 14),
            Text(game.intro, style: TextStyle(fontSize: 16, height: 1.5, color: c.ink)),
            const SizedBox(height: 14),
            Text(
              'You will see the game from ${game.championSide == Side.white ? 'White' : 'Black'}\'s side. '
              'At ${game.moments.length} key moments you can guess the move before it is played.',
              style: TextStyle(fontSize: 15, height: 1.45, color: c.ink2),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: onStart,
              style: FilledButton.styleFrom(
                backgroundColor: c.accent,
                foregroundColor: c.onAccent,
                minimumSize: const Size.fromHeight(52),
              ),
              child: const Text('Start the replay',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Guess the move
// ---------------------------------------------------------------------------

/// One question: the position before the champion's move. Play your move; the
/// answer, the reason and the engine's view follow.
class GuessBoard extends StatefulWidget {
  const GuessBoard({
    super.key,
    required this.game,
    required this.moment,
    required this.position,
    required this.answer,
    required this.engine,
    required this.onDone,
    this.doneLabel = 'Next position',
  });

  final ChampionGame game;
  final KeyMoment moment;
  final Position position;
  final Move answer;
  final EngineView engine;
  final String doneLabel;

  /// Called with whether the first try was right.
  final void Function(bool foundFirstTry) onDone;

  @override
  State<GuessBoard> createState() => _GuessBoardState();
}

class _GuessBoardState extends State<GuessBoard> {
  late final ChessboardController _controller;
  int _tries = 0;
  bool _revealed = false;
  bool _firstTry = false;
  String _message = '';
  MessageKind _kind = MessageKind.info;
  String? _engineText;
  bool _disposed = false;

  Position get _pos => widget.position;
  String get _answerSan => _pos.makeSan(widget.answer).$2;

  GameData _data({Position? pos, Move? last, bool interactive = true}) {
    final p = pos ?? _pos;
    return GameData(
      fen: p.fen,
      lastMove: last,
      playerSide: interactive
          ? (p.turn == Side.white ? PlayerSide.white : PlayerSide.black)
          : PlayerSide.none,
      validMoves: interactive ? makeLegalMoves(p) : const {},
      sideToMove: p.turn,
      kingSquareInCheck: p.isCheck ? p.board.kingOf(p.turn) : null,
    );
  }

  @override
  void initState() {
    super.initState();
    _controller = ChessboardController(game: _data());
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.dispose();
    super.dispose();
  }

  void _onMove(Move move) {
    if (_revealed) return;
    final normalized = _pos.normalizeMove(move);
    if (!_pos.isLegal(normalized)) return;
    _tries++;
    if (normalized.uci == widget.answer.uci) {
      _reveal(first: _tries == 1, intro: _tries == 1 ? 'Yes, that is the move!' : 'Yes, that is the move.');
    } else {
      setState(() {
        _kind = MessageKind.wrong;
        _message = 'Not the move ${_who()} played. Try again, or press "Show me".';
      });
      // Put the board back to the question.
      _controller.updatePosition(_data(), animate: true, resetPremove: true);
    }
  }

  String _who() => widget.game.championSide == Side.white
      ? widget.game.white.split(' ').last
      : widget.game.black.split(' ').last;

  void _reveal({required bool first, required String intro}) {
    final after = _pos.play(_pos.normalizeMove(widget.answer));
    _controller.updatePosition(
      _data(pos: after, last: widget.answer, interactive: false),
      animate: true,
      resetPremove: true,
    );
    setState(() {
      _revealed = true;
      _firstTry = first;
      _kind = first ? MessageKind.good : MessageKind.info;
      _message = '$intro ${_who()} played $_answerSan. ${widget.moment.why}';
    });
    _askEngine();
  }

  Future<void> _askEngine() async {
    try {
      final eval = await widget.engine(_pos);
      if (_disposed || !mounted) return;
      setState(() => _engineText = _engineLine(eval, _pos, _answerSan));
    } catch (_) {
      // The engine's view is a bonus. The explanation stands without it.
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final side = widget.position.turn == Side.white ? 'White' : 'Black';
    final Color tint;
    final Color edge;
    switch (_kind) {
      case MessageKind.good:
        tint = c.accentSoft;
        edge = c.accent;
      case MessageKind.wrong:
        tint = const Color(0x22D32F2F);
        edge = const Color(0xFFD32F2F);
      case MessageKind.info:
        tint = c.surface;
        edge = c.line;
    }
    return LayoutBuilder(builder: (context, box) {
      final size = lessonBoardSize(box);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: size),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('${widget.game.white} vs ${widget.game.black}, ${widget.game.year}',
                  style: TextStyle(fontSize: 13, color: c.muted)),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 8),
                child: Text('What would ${_who()} play? ($side to move)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.ink)),
              ),
              Chessboard(
                controller: _controller,
                size: size,
                orientation: widget.game.championSide,
                onMove: (move, {bool? viaDragAndDrop}) => _onMove(move),
                settings: lessonBoardSettings(),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: _message.isEmpty ? c.surface : tint,
                  border: Border.all(color: _message.isEmpty ? c.line : edge),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Text(_message.isEmpty ? widget.moment.prompt : _message,
                      style: TextStyle(fontSize: 15, height: 1.4, color: c.ink)),
                ),
              ),
              if (_engineText != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_engineText!, style: TextStyle(fontSize: 14, height: 1.4, color: c.ink2)),
                ),
              const SizedBox(height: 12),
              if (_revealed)
                FilledButton(
                  onPressed: () => widget.onDone(_firstTry),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.onAccent,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: Text(widget.doneLabel,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                )
              else
                OutlinedButton(
                  onPressed: () => _reveal(first: false, intro: 'Here it is.'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  child: const Text('Show me'),
                ),
            ]),
          ),
        ),
      );
    });
  }
}

/// A standalone challenge: one position after another, no streaks, no limits.
class GuessMoveScreen extends StatefulWidget {
  const GuessMoveScreen({super.key, this.engine, this.random});
  final EngineView? engine;
  final Random? random;

  @override
  State<GuessMoveScreen> createState() => _GuessMoveScreenState();
}

class _GuessMoveScreenState extends State<GuessMoveScreen> {
  late final Random _random = widget.random ?? Random();
  final List<(ChampionGame, KeyMoment)> _queue = [];
  (ChampionGame, KeyMoment)? _current;
  int _serial = 0;
  bool _usedEngine = false;

  @override
  void initState() {
    super.initState();
    _next();
  }

  @override
  void dispose() {
    if (_usedEngine) BotService.instance.pause();
    super.dispose();
  }

  void _next() {
    if (_queue.isEmpty) _queue.addAll(allMoments..shuffle(_random));
    setState(() {
      _current = _queue.removeLast();
      _serial++;
    });
  }

  EngineView get _engine {
    final custom = widget.engine;
    if (custom != null) return custom;
    _usedEngine = true;
    return phoneEngineView;
  }

  @override
  Widget build(BuildContext context) {
    final current = _current!;
    final (game, moment) = current;
    final replay = game.replay();
    return AppScaffold(
      appBar: AppBar(title: const Text("Guess the move"), backgroundColor: Colors.transparent),
      body: SafeArea(
        child: GuessBoard(
          key: ValueKey(_serial),
          game: game,
          moment: moment,
          position: replay.positions[moment.ply],
          answer: replay.moves[moment.ply],
          engine: _engine,
          onDone: (_) => _next(),
        ),
      ),
    );
  }
}
