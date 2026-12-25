import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';

import '../lessons/exercise.dart';
import '../lessons/lessons.dart';
import '../lessons/progress_store.dart';
import '../settings/app_settings.dart';
import '../theme.dart';
import 'lesson_screen.dart' show lessonBoardSize;

/// Six quick questions, two per stage. A stage whose two questions are both
/// answered right on the first try is marked as skipped, so the learning map
/// points at the first stage with something new to learn. Nothing is locked,
/// and a skipped lesson can still be played for stars any time.
class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key});

  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

/// Lesson id and exercise index for each question, two per stage.
const placementQuestions = [
  ('s1-castling', 0),
  ('s1-promotion', 0),
  ('s2-values', 0),
  ('s2-trades', 0),
  ('s3-fork', 0),
  ('s3-pin', 0),
];

/// How many stages (counted from stage 1) are skipped for these answers.
int stagesSkipped(List<bool> correct) {
  var skipped = 0;
  for (var stage = 0; stage < 3; stage++) {
    final a = 2 * stage;
    if (a + 1 < correct.length && correct[a] && correct[a + 1]) {
      skipped++;
    } else {
      break;
    }
  }
  return skipped;
}

class _PlacementScreenState extends State<PlacementScreen> {
  int _index = 0;
  final List<bool> _correct = [];
  late ExerciseRun _run = _startRun();
  late final ChessboardController _controller = ChessboardController(game: _data());
  bool _answered = false;
  bool _finished = false;
  int _skipped = 0;

  ExerciseRun _startRun() {
    final (id, i) = placementQuestions[_index];
    return lessonById(id)!.exercises[i].start();
  }

  GameData _data() {
    final side = _run.userSide;
    return GameData(
      fen: _run.fen,
      lastMove: _run.lastMove,
      playerSide: side == null ? PlayerSide.none : (side == Side.white ? PlayerSide.white : PlayerSide.black),
      validMoves: _answered ? const {} : _run.validMoves,
      sideToMove: _run.turn,
      kingSquareInCheck: _run.checkSquare,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _run.dispose();
    super.dispose();
  }

  Future<void> _onMove(Move move) async {
    if (_answered) return;
    await _run.onMove(move);
    final ok = _run.done;
    if (!ok && _run.mistakes == 0) return; // an illegal tap or a half-played answer
    _answered = true;
    _correct.add(ok);
    if (!ok) {
      // Show what the answer was.
      _run
        ..hint()
        ..hint()
        ..hint();
    }
    _controller.updatePosition(_data(), animate: true, resetPremove: true);
    setState(() {});
  }

  Future<void> _next() async {
    if (_index + 1 >= placementQuestions.length) {
      await _finish();
      return;
    }
    final old = _run;
    _index++;
    _answered = false;
    _run = _startRun();
    _controller.updatePosition(_data(), animate: false, resetPremove: true);
    setState(() {});
    old.dispose();
  }

  Future<void> _finish() async {
    _skipped = stagesSkipped(_correct);
    for (var stage = 1; stage <= _skipped; stage++) {
      for (final lesson in lessonsOfStage(stage)) {
        await ProgressStore.instance.record(lesson.id, 1);
      }
    }
    if (mounted) setState(() => _finished = true);
  }

  Set<Shape> _shapes() {
    final h = _run.hintView;
    if (h == null || h.piece == null || h.target == null) return const {};
    return {Arrow(color: const Color(0xCC1E88E5), orig: h.piece!, dest: h.target!)};
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: const Text('Find your level'), backgroundColor: c.bg),
      body: SafeArea(child: _finished ? _result(c) : _question(c)),
    );
  }

  Widget _result(AppColors c) {
    final text = _skipped == 0
        ? 'Start from the beginning. The first lessons are short, and you can go as fast as you like.'
        : (_skipped >= 3
            ? 'You already know the basics, the first games and the pro moves. The learning map now points at the champion games.'
            : 'You can skip ${_skipped == 1 ? 'stage 1' : 'stages 1 and 2'}. The learning map now points at stage ${_skipped + 1}.');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${_correct.where((e) => e).length} of ${_correct.length} right',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: c.ink)),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, height: 1.45, color: c.ink2)),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: c.accent,
              foregroundColor: c.onAccent,
              minimumSize: const Size.fromHeight(52),
            ),
            child: const Text('Go to the learning map', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    );
  }

  Widget _question(AppColors c) {
    final ok = _answered && _correct.last;
    return LayoutBuilder(builder: (context, box) {
      final size = lessonBoardSize(box);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: size),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Question ${_index + 1} of ${placementQuestions.length}',
                  style: TextStyle(fontSize: 13, color: c.muted)),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 8),
                child: Text(_run.prompt,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.ink)),
              ),
              Chessboard(
                controller: _controller,
                size: size,
                orientation: _run.orientation,
                shapes: _shapes(),
                onMove: (move, {bool? viaDragAndDrop}) => _onMove(move),
                settings: ChessboardSettings(
                  colorScheme: AppSettings.instance.boardColors,
                  pieceAssets: AppSettings.instance.pieceSet.assets,
                  enableCoordinates: true,
                  animationDuration: const Duration(milliseconds: 180),
                  borderRadius: const BorderRadius.all(Radius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              if (_answered)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: ok ? c.accentSoft : c.surface,
                    border: Border.all(color: ok ? c.accent : c.line),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                      ok ? 'Correct!' : 'Not this time. The arrow shows the move. No problem, the lessons cover it.',
                      style: TextStyle(fontSize: 15, height: 1.4, color: c.ink)),
                ),
              const SizedBox(height: 12),
              if (_answered)
                FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.onAccent,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: Text(_index + 1 >= placementQuestions.length ? 'See my level' : 'Next question',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                )
              else
                OutlinedButton(
                  onPressed: () {
                    _answered = true;
                    _correct.add(false);
                    _run
                      ..hint()
                      ..hint()
                      ..hint();
                    _controller.updatePosition(_data(), animate: false, resetPremove: true);
                    setState(() {});
                  },
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  child: const Text("I don't know"),
                ),
            ]),
          ),
        ),
      );
    });
  }
}
