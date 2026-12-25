import 'package:material_ui/material_ui.dart';

import '../data/game_store.dart';
import '../l10n/strings.dart';
import '../lessons/lessons.dart';
import '../lessons/progress_store.dart';
import '../theme.dart';
import 'bot_setup_sheet.dart';
import 'lesson_screen.dart';
import 'placement_screen.dart';
import 'play_screen.dart';
import 'puzzle_screen.dart';
import 'review_screen.dart';
import 'widgets.dart';

/// Home: where to pick up, and the main things to do.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.active = true, this.onSelectTab});

  /// False while another tab is showing; turning true reloads progress.
  final bool active;
  final ValueChanged<int>? onSelectTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  SavedGame? _saved;
  SavedGame? _lastFinished;
  Map<String, int> _progress = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(HomeScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _refresh();
  }

  Future<void> _refresh() async {
    SavedGame? saved;
    SavedGame? finished;
    try {
      saved = await GameStore.instance.latestUnfinished();
      finished = await GameStore.instance.latestFinished();
    } catch (_) {
      saved = null; // never block the app on a storage problem
    }
    final learning = await ProgressStore.instance.load();
    if (!mounted) return;
    setState(() {
      _progress = learning;
      _saved = saved;
      _lastFinished = (finished?.game.moves.length ?? 0) >= 2 ? finished : null;
      _loaded = true;
    });
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    _refresh();
  }

  Future<void> _playBot() async {
    final setup = await showBotSetupSheet(context);
    if (setup != null && mounted) _push(PlayScreen(setup: setup));
  }

  String _describe(SavedGame saved) {
    final moves = context.tr('movesPlayed', args: {'n': '${saved.game.moves.length}'});
    if (saved.setup.isBot) {
      return '$moves · ${context.tr('againstBot', args: {'name': saved.setup.bot.name})}';
    }
    return '$moves · ${context.tr(saved.game.turn.name == 'white' ? 'whiteToMove' : 'blackToMove')}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final saved = _saved;
    return AppScaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.castle_rounded, size: 20, color: c.onAccent),
              ),
              const SizedBox(width: 10),
              Text('Chess', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: c.ink)),
            ]),
            const SizedBox(height: 18),
            Text(context.tr('readyTitle'),
                style: TextStyle(fontSize: 28, height: 1.15, fontWeight: FontWeight.w700, color: c.ink)),
            const SizedBox(height: 6),
            Text(context.tr('readySub'), style: TextStyle(fontSize: 15, height: 1.4, color: c.muted)),
            const SizedBox(height: 18),
            if (_loaded) _learnCard(c),
            if (_loaded && saved != null) ...[
              const SizedBox(height: 12),
              RowCard(
                title: context.tr('continueGame'),
                subtitle: _describe(saved),
                trailing: context.tr('resume'),
                onTap: () => _push(PlayScreen(resume: saved, setup: saved.setup)),
              ),
            ],
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: IconTile(
                    icon: Icons.grid_on_rounded,
                    soft: c.accentSoft,
                    fg: c.accentInk,
                    title: context.tr('playBot'),
                    subtitle: context.tr('playBotSub'),
                    onTap: _playBot,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: IconTile(
                    icon: Icons.extension_rounded,
                    soft: c.warmSoft,
                    fg: c.warmInk,
                    title: context.tr('puzzles'),
                    subtitle: context.tr('puzzlesSub'),
                    onTap: () => _push(const PuzzlesScreen()),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: IconTile(
                    icon: Icons.emoji_events_rounded,
                    soft: c.blueSoft,
                    fg: c.blueInk,
                    title: context.tr('champions'),
                    subtitle: context.tr('championsSub'),
                    onTap: () => widget.onSelectTab?.call(3),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: IconTile(
                    icon: Icons.bolt_rounded,
                    soft: c.surface2,
                    fg: c.ink2,
                    title: context.tr('findLevel'),
                    subtitle: context.tr('findLevelSub'),
                    onTap: () => _push(const PlacementScreen()),
                  ),
                ),
              ]),
            ),
            if (_loaded && _lastFinished != null) ...[
              const SizedBox(height: 12),
              RowCard(
                title: context.tr('reviewLast'),
                subtitle: context.tr('reviewLastSub'),
                trailing: 'Review',
                onTap: () {
                  final g = _lastFinished!;
                  _push(ReviewScreen(
                    moves: g.game.moves,
                    humanSide: g.setup.isBot ? g.setup.humanSide : null,
                    opponentName: g.setup.isBot ? g.setup.bot.name : null,
                  ));
                },
              ),
            ],
            const SizedBox(height: 18),
            Center(child: Text(context.tr('tagline'), style: TextStyle(fontSize: 12, color: c.muted))),
          ],
        ),
      ),
    );
  }

  Widget _learnCard(AppColors c) {
    final started = _progress.isNotEmpty;
    final next = nextLesson(_progress);
    if (next == null) return const SizedBox.shrink();
    final stageLessons = lessonsOfStage(next.stage);
    final done = stageLessons.where((l) => _progress.containsKey(l.id)).length;
    final stage = stages.firstWhere((s) => s.number == next.stage);
    final index = stageLessons.indexOf(next) + 1;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr(started ? 'learnContinue' : 'learnStart'),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.onAccent)),
        const SizedBox(height: 10),
        Text(started ? 'Lesson $index · ${next.title}' : next.title,
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: c.onAccent)),
        const SizedBox(height: 10),
        Text('Stage ${stage.number} · ${stage.title}', style: TextStyle(fontSize: 14, color: c.onAccent)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: stageLessons.isEmpty ? 0 : done / stageLessons.length,
            minHeight: 6,
            backgroundColor: c.track,
            valueColor: AlwaysStoppedAnimation(c.onAccent),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Text(context.tr('lessonsDone', args: {'a': '$done', 'b': '${stageLessons.length}'}),
                style: TextStyle(fontSize: 13, color: c.onAccent)),
          ),
          FilledButton(
            onPressed: () => _push(LessonScreen(lesson: next)),
            style: FilledButton.styleFrom(
              backgroundColor: c.onAccent,
              foregroundColor: c.accent,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            child: Text(context.tr(started ? 'continueBtn' : 'start'),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ]),
      ]),
    );
  }
}
