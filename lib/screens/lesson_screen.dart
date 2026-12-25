import 'dart:math';

import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_setup.dart';
import '../lessons/exercise.dart';
import '../lessons/free_play.dart';
import '../lessons/lessons.dart';
import '../lessons/progress_store.dart';
import '../puzzles/puzzle_run.dart';
import '../settings/app_settings.dart';
import '../theme.dart';
import 'champion_screens.dart';
import '../champions/champions.dart';
import 'play_screen.dart';
import 'puzzle_screen.dart';

const _star = Color(0xFFE8A317);

/// One lesson: a short teaching card, practice on the board, then stars.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.lesson, this.replyDelay = const Duration(milliseconds: 500), this.engine});

  final Lesson lesson;

  /// Engine for the champion lessons (tests pass a fake one).
  final EngineView? engine;

  /// How long the practice opponent waits before answering.
  final Duration replyDelay;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

enum _Phase { teach, practice, done }

class _LessonScreenState extends State<LessonScreen> {
  _Phase _phase = _Phase.teach;
  int _index = 0;
  ExerciseRun? _run;
  final List<int> _stars = [];
  int _finalStars = 0;

  Lesson get _lesson => widget.lesson;

  void _begin() {
    if (_lesson.kind == LessonKind.firstGame) {
      _playFirstGame();
      return;
    }
    if (_lesson.kind == LessonKind.champion) {
      _studyGame();
      return;
    }
    if (_lesson.exercises.isEmpty) {
      _complete(3);
      return;
    }
    _startExercise(0);
    setState(() => _phase = _Phase.practice);
  }

  void _startExercise(int i) {
    _index = i;
    final run = _lesson.exercises[i].start();
    if (run is RulesRun) run.replyDelay = widget.replyDelay;
    _run = run;
  }

  void _exerciseFinished() {
    final run = _run!;
    _stars.add(run.starsEarned);
    if (_index + 1 < _lesson.exercises.length) {
      setState(() => _startExercise(_index + 1));
    } else {
      final average = _stars.reduce((a, b) => a + b) / _stars.length;
      _complete(average.round().clamp(1, 3));
    }
  }

  Future<void> _complete(int stars) async {
    setState(() {
      _finalStars = stars;
      _phase = _Phase.done;
    });
    await ProgressStore.instance.record(_lesson.id, stars);
  }

  Future<void> _playFirstGame() async {
    var finished = false;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PlayScreen(
        setup: const GameSetup.bot(humanSide: Side.white, bot: BotChoice.fixed(1)),
        explainBotMoves: true,
        onGameOver: () => finished = true,
      ),
    ));
    // The lesson counts once the game has been played to its end. Leaving
    // early keeps the game saved on the home screen and the lesson open.
    if (mounted && finished) _complete(3);
  }

  Future<void> _studyGame() async {
    final game = gameById(_lesson.gameId ?? '');
    if (game == null) return;
    final result = await Navigator.of(context).push(MaterialPageRoute<StudyResult>(
      builder: (_) => GameStudyScreen(game: game, engine: widget.engine),
    ));
    // The lesson counts once the replay has been followed to the end.
    if (mounted && result != null && result.finished) _complete(result.stars);
  }

  Lesson? get _following {
    final i = allLessons.indexOf(_lesson);
    return i >= 0 && i + 1 < allLessons.length ? allLessons[i + 1] : null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(_lesson.title, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: switch (_phase) {
          _Phase.teach => _TeachView(lesson: _lesson, onStart: _begin),
          _Phase.practice => PracticeView(
              key: ValueKey('${_lesson.id}-$_index'),
              run: _run!,
              step: _lesson.exercises.length > 1 ? 'Exercise ${_index + 1} of ${_lesson.exercises.length}' : null,
              onFinished: _exerciseFinished,
            ),
          _Phase.done => _DoneView(
              lesson: _lesson,
              stars: _finalStars,
              next: _following,
              onNext: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => LessonScreen(lesson: _following!, replyDelay: widget.replyDelay)),
              ),
              onBack: () => Navigator.of(context).pop(),
            ),
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------

ChessboardSettings lessonBoardSettings() => ChessboardSettings(
      colorScheme: AppSettings.instance.boardColors,
      pieceAssets: AppSettings.instance.pieceSet.assets,
      enableCoordinates: true,
      animationDuration: const Duration(milliseconds: 180),
      borderRadius: const BorderRadius.all(Radius.circular(12)),
    );

double lessonBoardSize(BoxConstraints box) => min(box.maxWidth - 32, box.maxHeight * 0.5);

class _TeachView extends StatefulWidget {
  const _TeachView({required this.lesson, required this.onStart});
  final Lesson lesson;
  final VoidCallback onStart;

  @override
  State<_TeachView> createState() => _TeachViewState();
}

class _TeachViewState extends State<_TeachView> {
  late final ChessboardController _controller;
  late final Set<Shape> _shapes;

  @override
  void initState() {
    super.initState();
    final fen = widget.lesson.demoFen ?? '8/8/8/8/8/8/8/8';
    _controller = ChessboardController(
      game: GameData(
        fen: fen,
        playerSide: PlayerSide.none,
        sideToMove: Side.white,
        validMoves: const {},
      ),
    );
    final shapes = <Shape>{};
    final from = widget.lesson.demoMovesOf;
    if (from != null) {
      final board = Board.parseFen(fen.split(' ').first);
      for (final to in freeMoves(board, Square.fromName(from))) {
        shapes.add(CustomShape(
          orig: to,
          scale: 0.4,
          child: const DecoratedBox(
            decoration: BoxDecoration(color: Color(0x992E7D32), shape: BoxShape.circle),
          ),
        ));
      }
    }
    for (final a in widget.lesson.demoArrows) {
      shapes.add(Arrow(
        color: const Color(0xCC2E7D32),
        orig: Square.fromName(a.substring(0, 2)),
        dest: Square.fromName(a.substring(2, 4)),
      ));
    }
    _shapes = shapes;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lesson = widget.lesson;
    return LayoutBuilder(builder: (context, box) {
      final size = lessonBoardSize(box);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: size),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (lesson.demoFen != null)
                  Chessboard(
                    controller: _controller,
                    size: size,
                    orientation: Side.white,
                    shapes: _shapes,
                    settings: lessonBoardSettings(),
                  ),
                const SizedBox(height: 14),
                for (final paragraph in lesson.teach)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(paragraph, style: TextStyle(fontSize: 16, height: 1.45, color: c.ink)),
                  ),
                const SizedBox(height: 6),
                FilledButton(
                  onPressed: widget.onStart,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.onAccent,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: Text(
                    lesson.kind == LessonKind.firstGame ? 'Start the game' : 'Try it',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class PracticeView extends StatefulWidget {
  const PracticeView({
    super.key,
    required this.run,
    required this.onFinished,
    this.step,
    this.doneLabel = 'Continue',
    this.onGiveUp,
  });
  final ExerciseRun run;
  final VoidCallback onFinished;
  final String? step;
  final String doneLabel;

  /// When set, a Show answer button is offered (puzzles).
  final VoidCallback? onGiveUp;

  @override
  State<PracticeView> createState() => PracticeViewState();
}

class PracticeViewState extends State<PracticeView> {
  late final ChessboardController _controller;
  bool _announced = false;

  ExerciseRun get run => widget.run;

  GameData _data() {
    final side = run.userSide;
    return GameData(
      fen: run.fen,
      lastMove: run.lastMove,
      playerSide: side == null
          ? PlayerSide.none
          : (side == Side.white ? PlayerSide.white : PlayerSide.black),
      validMoves: run.validMoves,
      sideToMove: run.turn,
      kingSquareInCheck: run.checkSquare,
    );
  }

  @override
  void initState() {
    super.initState();
    _controller = ChessboardController(game: _data());
    run.addListener(_changed);
  }

  void _changed() {
    if (!mounted) return;
    _controller.updatePosition(_data(), animate: !run.done || run.lastMove != null, resetPremove: true);
    setState(() {});
  }

  @override
  void dispose() {
    run.removeListener(_changed);
    _controller.dispose();
    super.dispose();
  }

  Set<Shape> _shapes() {
    final shapes = <Shape>{};
    for (final s in run.starSquares) {
      shapes.add(CustomShape(
        orig: s,
        scale: 0.75,
        child: const FittedBox(child: Icon(Icons.star_rounded, color: _star)),
      ));
    }
    final h = run.hintView;
    if (h != null) {
      const hintColor = Color(0xCC1E88E5);
      final piece = h.piece;
      final target = h.target;
      if (h.level == 3 && piece != null && target != null) {
        shapes.add(Arrow(color: hintColor, orig: piece, dest: target));
      } else {
        if (piece != null) shapes.add(Circle(color: hintColor, orig: piece));
        if (target != null) shapes.add(Circle(color: hintColor, orig: target));
      }
    }
    return shapes;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final Color tint;
    final Color edge;
    switch (run.messageKind) {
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
    final text = run.hintView?.text ?? run.message;
    return LayoutBuilder(builder: (context, box) {
      final size = lessonBoardSize(box);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: size),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.step != null)
                  Text(widget.step!, style: TextStyle(fontSize: 13, color: c.muted)),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, top: 2),
                  child: Row(children: [
                    Expanded(
                      child: Text(run.prompt,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.ink)),
                    ),
                    if (run.progressLabel != null)
                      Text(run.progressLabel!, style: TextStyle(fontSize: 13, color: c.muted)),
                  ]),
                ),
                Chessboard(
                  controller: _controller,
                  size: size,
                  orientation: run.orientation,
                  shapes: _shapes(),
                  onMove: (move, {bool? viaDragAndDrop}) => run.onMove(move),
                  onTouchedSquare: run.onTap,
                  settings: lessonBoardSettings(),
                ),
                const SizedBox(height: 12),
                if (text.isNotEmpty)
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: tint,
                        border: Border.all(color: edge),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(text, style: TextStyle(fontSize: 15, height: 1.4, color: c.ink)),
                    ),
                  ),
                const SizedBox(height: 12),
                if (run.done || (run is PuzzleRun && (run as PuzzleRun).gaveUp))
                  FilledButton(
                    onPressed: () {
                      if (_announced) return;
                      _announced = true;
                      widget.onFinished();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: c.accent,
                      foregroundColor: c.onAccent,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: Text(widget.doneLabel,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  )
                else
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: run.hint,
                        icon: const Icon(Icons.lightbulb_outline_rounded),
                        label: Text(run.hintView == null ? 'Hint' : 'More help'),
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                      ),
                    ),
                    if (widget.onGiveUp != null) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: widget.onGiveUp,
                          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                          child: const Text('Show answer'),
                        ),
                      ),
                    ],
                  ]),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _DoneView extends StatelessWidget {
  const _DoneView({
    required this.lesson,
    required this.stars,
    required this.next,
    required this.onNext,
    required this.onBack,
  });
  final Lesson lesson;
  final int stars;
  final Lesson? next;
  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Lesson complete',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: c.ink)),
              const SizedBox(height: 6),
              Text(lesson.title, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: c.muted)),
              const SizedBox(height: 18),
              Semantics(
                label: '$stars out of 3 stars',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 3; i++)
                      Icon(i <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 52, color: i <= stars ? _star : c.line),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (next != null)
                FilledButton(
                  onPressed: onNext,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.onAccent,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: Text('Next: ${next!.title}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              if (lesson.puzzleTheme != null) ...[
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => PuzzleScreen(theme: lesson.puzzleTheme))),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  child: const Text('Practise with puzzles'),
                ),
              ],
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: onBack,
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: const Text('Back to the map'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
