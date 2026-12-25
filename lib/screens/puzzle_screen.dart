import 'package:material_ui/material_ui.dart';

import '../puzzles/mistake_store.dart';
import '../puzzles/puzzle.dart';
import '../puzzles/puzzle_run.dart';
import '../puzzles/puzzle_store.dart';
import '../theme.dart';
import 'lesson_screen.dart';

/// The list of puzzle sets: your own mistakes, a mix, and one per theme.
class PuzzlesScreen extends StatefulWidget {
  const PuzzlesScreen({super.key, this.store, this.mistakes});

  final PuzzleStore? store;
  final MistakeStore? mistakes;

  @override
  State<PuzzlesScreen> createState() => _PuzzlesScreenState();
}

class _PuzzlesScreenState extends State<PuzzlesScreen> {
  late final PuzzleStore _store = widget.store ?? PuzzleStore.instance;
  late final MistakeStore _mistakes = widget.mistakes ?? MistakeStore.instance;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _store.load();
    if (widget.mistakes == null) await _mistakes.load();
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _open({String? theme, bool mine = false}) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PuzzleScreen(theme: theme, mine: mine, store: _store, mistakes: _mistakes),
    ));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: const Text('Puzzles'), backgroundColor: c.bg),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Find the best move. Hints are always free and there is no limit. '
                    'You have solved ${_store.solvedCount}.',
                    style: TextStyle(fontSize: 15, height: 1.4, color: c.ink2),
                  ),
                ),
                if (_mistakes.count > 0)
                  _SetTile(
                    title: 'From your mistakes',
                    blurb: _mistakes.unsolvedCount > 0
                        ? '${_mistakes.unsolvedCount} from your own games, waiting for you'
                        : 'You have solved them all. New ones appear after you review a game.',
                    highlight: _mistakes.unsolvedCount > 0,
                    onTap: () => _open(mine: true),
                  ),
                _SetTile(
                  title: 'A bit of everything',
                  blurb: 'Mixed puzzles picked for your level',
                  onTap: () => _open(),
                ),
                for (final t in puzzleThemes)
                  if (_store.countFor(t.id) > 0)
                    _SetTile(title: t.title, blurb: t.blurb, onTap: () => _open(theme: t.id)),
              ],
            ),
    );
  }
}

class _SetTile extends StatelessWidget {
  const _SetTile({required this.title, required this.blurb, required this.onTap, this.highlight = false});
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

/// Solves puzzles one after another: one theme, a mix, or your own mistakes.
class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({
    super.key,
    this.theme,
    this.mine = false,
    this.store,
    this.mistakes,
    this.startDelay = const Duration(milliseconds: 700),
    this.replyDelay = const Duration(milliseconds: 500),
  });

  final String? theme;
  final bool mine;
  final PuzzleStore? store;
  final MistakeStore? mistakes;
  final Duration startDelay;
  final Duration replyDelay;

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen> {
  late final PuzzleStore _store = widget.store ?? PuzzleStore.instance;
  late final MistakeStore _mistakes = widget.mistakes ?? MistakeStore.instance;
  final Set<String> _seen = {};
  Puzzle? _puzzle;
  PuzzleRun? _run;
  int _serial = 0;
  bool _recorded = false;
  bool _empty = false;

  @override
  void initState() {
    super.initState();
    _nextPuzzle();
  }

  void _nextPuzzle() {
    final old = _run;
    old?.removeListener(_check);
    final p = widget.mine ? _mistakes.next(skip: _seen) : _store.next(theme: widget.theme, skip: _seen);
    if (p == null) {
      setState(() {
        _empty = true;
        _puzzle = null;
        _run = null;
      });
      old?.dispose();
      return;
    }
    _seen.add(p.id);
    final run = PuzzleRun(p, startDelay: widget.startDelay, replyDelay: widget.replyDelay);
    run.addListener(_check);
    setState(() {
      _puzzle = p;
      _run = run;
      _recorded = false;
      _serial++;
    });
    // The old run may still be shown for this frame; dispose after it.
    WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
  }

  void _check() {
    final run = _run;
    if (run == null || _recorded) return;
    if (!run.done && !run.gaveUp) return;
    _recorded = true;
    final p = _puzzle!;
    if (widget.mine) {
      if (run.result != PuzzleResult.failed) _mistakes.markSolved(p.id);
    } else {
      _store.record(p, run.result);
    }
  }

  @override
  void dispose() {
    _run?.removeListener(_check);
    _run?.dispose();
    super.dispose();
  }

  String get _title {
    if (widget.mine) return 'From your mistakes';
    return themeById(widget.theme ?? '')?.title ?? 'Puzzles';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final run = _run;
    final puzzle = _puzzle;
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(_title),
        backgroundColor: c.bg,
        actions: [
          if (puzzle != null && !widget.mine)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text(puzzle.level, style: TextStyle(color: c.muted, fontSize: 14))),
            ),
        ],
      ),
      body: run == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                    _empty
                        ? (widget.mine
                            ? 'No more puzzles from your games right now. Review a game to find more.'
                            : 'No puzzles here yet.')
                        : '',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: c.ink2),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Back'),
                  ),
                ]),
              ),
            )
          : PracticeView(
              key: ValueKey(_serial),
              run: run,
              doneLabel: 'Next puzzle',
              step: widget.mine ? 'Your move in your own game' : null,
              onGiveUp: run.giveUp,
              onFinished: _nextPuzzle,
            ),
    );
  }
}
