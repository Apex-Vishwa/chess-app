import 'package:material_ui/material_ui.dart';

import '../data/game_store.dart';
import '../game/game_setup.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import 'bot_setup_sheet.dart';
import 'play_screen.dart';
import 'puzzle_screen.dart';
import 'review_screen.dart';
import 'widgets.dart';

/// The Play tab: start or resume a game.
class PlayHub extends StatefulWidget {
  const PlayHub({super.key, this.active = true});
  final bool active;

  @override
  State<PlayHub> createState() => _PlayHubState();
}

class _PlayHubState extends State<PlayHub> {
  SavedGame? _saved;
  SavedGame? _lastFinished;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(PlayHub old) {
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
      saved = null;
    }
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _lastFinished = (finished?.game.moves.length ?? 0) >= 2 ? finished : null;
    });
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    _refresh();
  }

  String _describe(SavedGame saved) {
    final moves = context.tr('movesPlayed', args: {'n': '${saved.game.moves.length}'});
    if (!saved.setup.isBot) return moves;
    return '$moves · ${context.tr('againstBot', args: {'name': saved.setup.bot.name})}';
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    return AppScaffold(
      tabTitle: context.tr('navPlay'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (saved != null) ...[
            RowCard(
              title: context.tr('continueGame'),
              subtitle: _describe(saved),
              trailing: context.tr('resume'),
              onTap: () => _push(PlayScreen(resume: saved, setup: saved.setup)),
            ),
            const SizedBox(height: 12),
          ],
          RowCard(
            title: context.tr('playBot'),
            subtitle: context.tr('playBotSub'),
            onTap: () async {
              final setup = await showBotSetupSheet(context);
              if (setup != null && mounted) _push(PlayScreen(setup: setup));
            },
          ),
          const SizedBox(height: 12),
          RowCard(
            title: context.tr('passPlay'),
            subtitle: context.tr('passPlaySub'),
            onTap: () => _push(const PlayScreen(setup: GameSetup.passAndPlay())),
          ),
          const SizedBox(height: 12),
          RowCard(
            title: context.tr('puzzles'),
            subtitle: context.tr('puzzlesSub'),
            onTap: () => _push(const PuzzlesScreen()),
          ),
          if (_lastFinished != null) ...[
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
        ],
      ),
    );
  }
}
