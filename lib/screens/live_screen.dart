import 'dart:async';

import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../live/live_service.dart';
import '../settings/app_settings.dart';
import '../theme.dart';
import 'lesson_screen.dart' show lessonBoardSettings;

const _liveRed = Color(0xFFE5484D);

/// The Live tab inside Champions: a list of broadcasts, or a friendly message
/// when the phone is offline or Live matches are switched off.
class LiveView extends StatefulWidget {
  const LiveView({super.key, this.source, this.onReplayFamous});
  final LiveSource? source;
  final VoidCallback? onReplayFamous;

  @override
  State<LiveView> createState() => _LiveViewState();
}

enum _Load { loading, ready, offline }

class _LiveViewState extends State<LiveView> {
  late final LiveSource _source = widget.source ?? LichessLiveSource();
  _Load _state = _Load.loading;
  List<LiveEvent> _events = const [];
  bool _fetched = false;

  @override
  void initState() {
    super.initState();
    AppSettings.instance.addListener(_settingsChanged);
    if (AppSettings.instance.liveEnabled) _load();
  }

  @override
  void dispose() {
    AppSettings.instance.removeListener(_settingsChanged);
    super.dispose();
  }

  void _settingsChanged() {
    if (!mounted) return;
    if (AppSettings.instance.liveEnabled && !_fetched) _load();
    setState(() {});
  }

  Future<void> _load() async {
    _fetched = true;
    setState(() => _state = _Load.loading);
    try {
      final events = await _source.events();
      if (!mounted) return;
      final live = events.where((e) => e.ongoing).toList();
      final rest = events.where((e) => !e.ongoing).toList();
      setState(() {
        _events = [...live, ...rest];
        _state = _Load.ready;
      });
    } on LiveOffline {
      if (!mounted) return;
      setState(() => _state = _Load.offline);
    } catch (_) {
      if (!mounted) return;
      setState(() => _state = _Load.offline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (!AppSettings.instance.liveEnabled) {
      return _Message(
        icon: Icons.cloud_off_rounded,
        head: context.tr('liveDisabledHead'),
        text: context.tr('liveDisabledText'),
        secondary: widget.onReplayFamous == null ? null : (context.tr('liveReplay'), widget.onReplayFamous!),
      );
    }
    switch (_state) {
      case _Load.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        );
      case _Load.offline:
        return _Message(
          icon: Icons.wifi_off_rounded,
          head: context.tr('liveOffHead'),
          text: context.tr('liveOffText'),
          primary: (context.tr('liveTryAgain'), _load),
          secondary: widget.onReplayFamous == null ? null : (context.tr('liveReplay'), widget.onReplayFamous!),
        );
      case _Load.ready:
        final anyLive = _events.any((e) => e.ongoing);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              anyLive ? context.tr('liveNow') : context.tr('liveNoneLive'),
              style: TextStyle(fontSize: 14, height: 1.4, color: c.ink2, fontWeight: FontWeight.w600),
            ),
          ),
          for (final e in _events.take(30))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _EventTile(
                event: e,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => LiveRoundScreen(event: e, source: _source),
                )),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(context.tr('liveCredit'), style: TextStyle(fontSize: 12, height: 1.4, color: c.muted)),
          ),
        ]);
    }
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.head, required this.text, this.primary, this.secondary});
  final IconData icon;
  final String head, text;
  final (String, VoidCallback)? primary, secondary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.line),
      ),
      child: Column(children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: c.surface2, shape: BoxShape.circle),
          child: Icon(icon, size: 30, color: c.ink2),
        ),
        const SizedBox(height: 12),
        Text(head, textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.ink)),
        const SizedBox(height: 8),
        Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.45, color: c.ink2)),
        const SizedBox(height: 16),
        if (primary != null)
          FilledButton(
            onPressed: primary!.$2,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: Text(primary!.$1),
          ),
        if (primary != null && secondary != null) const SizedBox(height: 10),
        if (secondary != null)
          OutlinedButton(
            onPressed: secondary!.$2,
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: Text(secondary!.$1),
          ),
      ]),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event, required this.onTap});
  final LiveEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final status = event.ongoing
        ? context.tr('liveNow').split(' · ').first
        : event.finished
            ? context.tr('liveFinished')
            : context.tr('liveUpcoming');
    final sub = [
      event.round,
      if (event.location != null) event.location!,
    ].where((s) => s.isNotEmpty).join(' · ');
    return Semantics(
      button: true,
      label: '${event.name}. $sub. $status',
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: event.ongoing ? _liveRed.withValues(alpha: 0.5) : c.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(event.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.ink)),
                  if (sub.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: c.muted)),
                  ],
                  const SizedBox(height: 8),
                  Row(children: [
                    if (event.ongoing)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: const BoxDecoration(color: _liveRed, shape: BoxShape.circle),
                      ),
                    Text(status,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: event.ongoing ? _liveRed : c.muted)),
                  ]),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, color: c.muted),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// One round: the board, players, clocks and moves, refreshed by itself
// ---------------------------------------------------------------------------

class LiveRoundScreen extends StatefulWidget {
  const LiveRoundScreen({super.key, required this.event, required this.source, this.refresh = const Duration(seconds: 8)});
  final LiveEvent event;
  final LiveSource source;
  final Duration refresh;

  @override
  State<LiveRoundScreen> createState() => _LiveRoundScreenState();
}

class _LiveRoundScreenState extends State<LiveRoundScreen> {
  late final ChessboardController _controller = ChessboardController(game: _data(Chess.initial, null));
  Timer? _timer;
  List<LiveGame> _games = const [];
  bool _loaded = false;
  bool _offline = false;
  String? _gameKey; // which game is on the board
  int _ply = 0; // which move is on the board
  bool _follow = true; // stay on the newest move

  LiveGame? get _game {
    for (final g in _games) {
      if (g.key == _gameKey) return g;
    }
    if (_games.isEmpty) return null;
    // Open on a game that is still being played, so the board keeps moving.
    return _games.firstWhere((g) => !g.finished, orElse: () => _games.first);
  }

  GameData _data(Position pos, Move? last) => GameData(
        fen: pos.fen,
        lastMove: last,
        playerSide: PlayerSide.none,
        validMoves: const {},
        sideToMove: pos.turn,
        kingSquareInCheck: pos.isCheck ? pos.board.kingOf(pos.turn) : null,
      );

  @override
  void initState() {
    super.initState();
    _fetch();
    _timer = Timer.periodic(widget.refresh, (_) {
      if (!widget.event.finished) _fetch();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    try {
      final games = await widget.source.games(widget.event.roundId);
      if (!mounted) return;
      setState(() {
        _games = games;
        _loaded = true;
        _offline = false;
        final g = _game;
        _gameKey = g?.key;
        if (g != null && (_follow || _ply > g.plies)) _ply = g.plies;
      });
      _show();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _offline = true;
        _loaded = true;
      });
    }
  }

  void _show({bool animate = true}) {
    final g = _game;
    if (g == null) return;
    final ply = _ply.clamp(0, g.plies);
    _controller.updatePosition(
      _data(g.positions[ply], ply == 0 ? null : g.moves[ply - 1]),
      animate: animate,
      resetPremove: true,
    );
  }

  void _pick(LiveGame g) {
    setState(() {
      _gameKey = g.key;
      _follow = true;
      _ply = g.plies;
    });
    _show(animate: false);
  }

  void _go(int ply) {
    final g = _game;
    if (g == null) return;
    setState(() {
      _ply = ply.clamp(0, g.plies);
      _follow = _ply == g.plies;
    });
    _show();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final g = _game;
    return AppScaffold(
      appBar: AppBar(
        title: Text(widget.event.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : (_games.isEmpty && _offline)
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: _Message(
                    icon: Icons.wifi_off_rounded,
                    head: context.tr('liveOffHead'),
                    text: context.tr('liveOffText'),
                    primary: (context.tr('liveTryAgain'), _fetch),
                  ),
                )
              : g == null
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(context.tr('liveNoGames'), style: TextStyle(fontSize: 15, color: c.ink2)),
                    )
                  : _body(context, g),
    );
  }

  Widget _body(BuildContext context, LiveGame g) {
    final c = context.colors;
    final ply = _ply.clamp(0, g.plies);
    final pos = g.positions[ply];
    final atEnd = ply == g.plies;
    final live = widget.event.ongoing && !g.finished;
    return LayoutBuilder(builder: (context, box) {
      final size = box.maxWidth - 32;
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        children: [
          Row(children: [
            if (live) ...[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: _liveRed,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: _liveRed.withValues(alpha: 0.25), spreadRadius: 4)],
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                [widget.event.round, if (_offline) context.tr('liveOffHead')].where((s) => s.isNotEmpty).join(' · '),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.ink),
              ),
            ),
            if (live && _follow)
              Text(context.tr('liveNow').split(' · ').first,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _liveRed)),
          ]),
          const SizedBox(height: 10),
          _PlayerRow(
            name: g.black,
            elo: g.blackElo,
            title: g.blackTitle,
            clock: g.blackClock,
            white: false,
            toMove: pos.turn == Side.black && !g.finished && atEnd,
          ),
          const SizedBox(height: 8),
          Chessboard(
            controller: _controller,
            size: size,
            orientation: Side.white,
            settings: lessonBoardSettings(),
          ),
          const SizedBox(height: 8),
          _PlayerRow(
            name: g.white,
            elo: g.whiteElo,
            title: g.whiteTitle,
            clock: g.whiteClock,
            white: true,
            toMove: pos.turn == Side.white && !g.finished && atEnd,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: ply == 0 ? null : () => _go(ply - 1),
                icon: const Icon(Icons.chevron_left_rounded),
                label: const SizedBox.shrink(),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: atEnd ? null : () => _go(ply + 1),
                icon: const Icon(Icons.chevron_right_rounded),
                label: const SizedBox.shrink(),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              ),
            ),
          ]),
          if (!atEnd)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: FilledButton(
                onPressed: () => _go(g.plies),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: Text(context.tr('liveGoLive')),
              ),
            ),
          if (g.finished)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(g.result, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.ink)),
            ),
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (var i = 0; i < g.sans.length; i++)
              GestureDetector(
                onTap: () => _go(i + 1),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 30),
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: i + 1 == ply ? c.accentSoft : c.surface2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    i.isEven ? '${i ~/ 2 + 1}. ${g.sans[i]}' : g.sans[i],
                    style: TextStyle(
                      fontSize: 13,
                      color: c.ink,
                      fontWeight: i + 1 == ply ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ]),
          if (_games.length > 1) ...[
            const SizedBox(height: 18),
            Text(context.tr('liveOtherGames'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.muted)),
            const SizedBox(height: 8),
            for (final other in _games)
              if (other.key != g.key)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: c.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: c.line),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _pick(other),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${other.white} – ${other.black}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.ink)),
                              Text(other.finished ? other.result : '${other.plies ~/ 2} …',
                                  style: TextStyle(fontSize: 12, color: c.muted)),
                            ]),
                          ),
                          Icon(Icons.chevron_right_rounded, color: c.muted),
                        ]),
                      ),
                    ),
                  ),
                ),
          ],
          const SizedBox(height: 14),
          Text(context.tr('liveCredit'), style: TextStyle(fontSize: 12, height: 1.4, color: c.muted)),
        ],
      );
    });
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.name,
    required this.elo,
    required this.title,
    required this.clock,
    required this.white,
    required this.toMove,
  });
  final String name;
  final int? elo;
  final String? title;
  final Duration? clock;
  final bool white, toMove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sub = [?title, ?elo?.toString()].join(' · ');
    return Row(children: [
      Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: white ? Colors.white : const Color(0xFF1A1E24),
          shape: BoxShape.circle,
          border: Border.all(color: c.ink2, width: 1.5),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.ink)),
          if (sub.isNotEmpty) Text(sub, style: TextStyle(fontSize: 12, color: c.muted)),
        ]),
      ),
      if (toMove)
        Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(999)),
          child: Text(context.tr('liveToMove'),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.accentInk)),
        ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: toMove ? c.ink : c.surface2,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          clockText(clock),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: toMove ? c.bg : c.ink2,
          ),
        ),
      ),
    ]);
  }
}
