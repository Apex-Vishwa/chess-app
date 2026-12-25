import 'package:material_ui/material_ui.dart';

import '../data/game_store.dart';
import '../game/game_setup.dart';
import '../lessons/progress_store.dart';
import '../theme.dart';
import '../l10n/strings.dart';
import 'bot_setup_sheet.dart';
import 'champion_screens.dart';
import 'learn_screen.dart';
import 'placement_screen.dart';
import 'play_screen.dart';
import 'puzzle_screen.dart';
import 'review_screen.dart';
import 'settings_screen.dart';

/// Home for now: the things that exist so far. Learning, puzzles, champions
/// and simulation join it in later milestones.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  SavedGame? _saved;
  SavedGame? _lastFinished;
  bool _loaded = false;
  bool _startedLearning = false;

  @override
  void initState() {
    super.initState();
    _refresh();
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
      _startedLearning = learning.isNotEmpty;
      _saved = saved;
      _lastFinished = (finished?.game.moves.length ?? 0) >= 2 ? finished : null;
      _loaded = true;
    });
  }

  Future<void> _open({SavedGame? resume, GameSetup? setup}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayScreen(
          resume: resume,
          setup: setup ?? const GameSetup.passAndPlay(),
        ),
      ),
    );
    _refresh();
  }

  void _reviewLast(SavedGame g) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReviewScreen(
          moves: g.game.moves,
          humanSide: g.setup.isBot ? g.setup.humanSide : null,
          opponentName: g.setup.isBot ? g.setup.bot.name : null,
        ),
      ),
    );
  }

  Future<void> _playBot() async {
    final setup = await showBotSetupSheet(context);
    if (setup != null && mounted) _open(setup: setup);
  }

  String _describe(SavedGame saved) {
    final moves = context.tr(
      'movesPlayed',
      args: {'n': '${saved.game.moves.length}'},
    );
    if (saved.setup.isBot) {
      return '$moves · ${context.tr('againstBot', args: {'name': saved.setup.bot.name})}';
    }
    return '$moves · ${context.tr(saved.game.turn.name == 'white' ? 'whiteToMove' : 'blackToMove')}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final saved = _saved;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Chess',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.tr('settings'),
                  icon: Icon(Icons.settings_rounded, color: c.ink2),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingsScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('tagline'),
              style: TextStyle(fontSize: 14, color: c.muted),
            ),
            const SizedBox(height: 24),
            if (_loaded && saved != null) ...[
              _Card(
                filled: true,
                title: context.tr('continueGame'),
                subtitle: _describe(saved),
                onTap: () => _open(resume: saved),
              ),
              const SizedBox(height: 12),
            ],
            _Card(
              title: context.tr(
                _startedLearning ? 'learnContinue' : 'learnStart',
              ),
              subtitle: _startedLearning
                  ? context.tr('learnContinueSub')
                  : context.tr('learnStartSub'),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LearnScreen()),
                );
                _refresh();
              },
            ),
            const SizedBox(height: 12),
            if (!_startedLearning) ...[
              _Card(
                title: context.tr('findLevel'),
                subtitle: context.tr('findLevelSub'),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PlacementScreen(),
                    ),
                  );
                  _refresh();
                },
              ),
              const SizedBox(height: 12),
            ],
            _Card(
              title: context.tr('puzzles'),
              subtitle: context.tr('puzzlesSub'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PuzzlesScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _Card(
              title: context.tr('champions'),
              subtitle: context.tr('championsSub'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ChampionsScreen(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _Card(
              title: context.tr('playBot'),
              subtitle: context.tr('playBotSub'),
              onTap: _playBot,
            ),
            const SizedBox(height: 12),
            _Card(
              title: context.tr('passPlay'),
              subtitle: context.tr('passPlaySub'),
              onTap: () => _open(),
            ),
            if (_loaded && _lastFinished != null) ...[
              const SizedBox(height: 12),
              _Card(
                title: context.tr('reviewLast'),
                subtitle: context.tr('reviewLastSub'),
                onTap: () => _reviewLast(_lastFinished!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.filled = false,
  });
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = filled ? c.onAccent : c.ink;
    return Material(
      color: filled ? c.accent : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: filled ? BorderSide.none : BorderSide(color: c.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: filled ? c.onAccent : c.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}
