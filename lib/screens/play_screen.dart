import 'dart:math';

import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../bot/adaptive_rating.dart';
import '../bot/bot_player.dart';
import '../bot/bot_service.dart';
import '../bot/bot_strength.dart';
import '../data/game_store.dart';
import '../lessons/bot_explainer.dart';
import '../game/chess_game.dart';
import '../game/game_setup.dart';
import '../settings/app_settings.dart';
import '../theme.dart';
import 'review_screen.dart';

/// Where the bot comes from. Tests pass a bot that talks to a script instead
/// of Stockfish.
typedef BotProvider = Future<BotPlayer> Function();

/// One game: against a bot, or two people sharing the phone. Every move is
/// saved as it is played.
class PlayScreen extends StatefulWidget {
  const PlayScreen({
    super.key,
    this.resume,
    this.setup = const GameSetup.passAndPlay(),
    this.botProvider,
    this.ratingStore = const AdaptiveRatingStore(),
    this.thinkPause = const Duration(milliseconds: 450),
    this.explainBotMoves = false,
    this.onGameOver,
  });

  /// A saved game to continue, or null for a new game.
  final SavedGame? resume;
  final GameSetup setup;
  final BotProvider? botProvider;
  final AdaptiveRatingStore ratingStore;

  /// Minimum time before the bot answers, so replies never feel instant.
  final Duration thinkPause;

  /// The first-game lesson: after each bot move, say why it was played.
  final bool explainBotMoves;

  /// Called once when the game ends, however it ends (mate, draw, resign).
  final VoidCallback? onGameOver;

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> with WidgetsBindingObserver {
  late ChessGame _game;
  late ChessboardController _controller;
  late GameSetup _setup;
  int? _gameId;
  bool _autoFlip = false;
  Side _fixedOrientation = Side.white;
  bool _confirmResign = false;
  bool _ratingCounted = false;
  bool _thinking = false;
  bool _engineFailed = false;
  bool _overReported = false;
  String? _botNote;
  int _thinkToken = 0;
  final _movesScroll = ScrollController();

  bool get _isBot => _setup.isBot;
  Side get _human => _setup.humanSide;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final saved = widget.resume;
    _setup = saved?.setup ?? widget.setup;
    _game = saved?.game ?? ChessGame();
    _gameId = saved?.id;
    _autoFlip = saved?.autoFlip ?? false;
    _ratingCounted = saved?.ratingCounted ?? false;
    _fixedOrientation = _isBot ? _human : Side.white;
    _controller = ChessboardController(game: _gameData());
    // If the bot moves first (the person chose Black), or a saved game is
    // waiting on the bot, let it move.
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeBotMove());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _thinkToken++;
    if (_isBot) _cancelBot();
    _controller.dispose();
    _movesScroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isBot) return;
    if (state == AppLifecycleState.resumed) {
      _maybeBotMove();
    } else {
      // Screen off or app in the background: stop the engine working.
      _stopThinking();
    }
  }

  BotProvider get _provider =>
      widget.botProvider ?? () => BotService.instance.player();

  /// Stops a search in progress without starting the engine just to stop it.
  void _cancelBot() {
    final custom = widget.botProvider;
    if (custom == null) {
      BotService.instance.pause();
    } else {
      custom().then((b) => b.cancel()).catchError((_) {});
    }
  }

  Side get _orientation =>
      _isBot ? _fixedOrientation : (_autoFlip ? _game.turn : _fixedOrientation);

  GameData _gameData() {
    final p = _game.position;
    final PlayerSide side;
    if (_game.isOver || _thinking || _engineFailed && _game.turn != _human && _isBot) {
      side = PlayerSide.none;
    } else if (_isBot) {
      side = _game.turn == _human
          ? (_human == Side.white ? PlayerSide.white : PlayerSide.black)
          : PlayerSide.none;
    } else {
      side = PlayerSide.both;
    }
    return GameData(
      fen: p.fen,
      lastMove: _game.lastMove,
      playerSide: side,
      validMoves: makeLegalMoves(p),
      sideToMove: p.turn,
      kingSquareInCheck: p.isCheck ? p.board.kingOf(p.turn) : null,
    );
  }

  Future<void> _persist() async {
    // A new game is only written once the first move is made, so opening the
    // screen and leaving never leaves an empty game behind.
    try {
      if (_gameId == null) {
        if (_game.moves.isEmpty) return;
        _gameId = await GameStore.instance.create(_setup, autoFlip: _autoFlip);
      }
      await GameStore.instance.save(_gameId!, _game, autoFlip: _autoFlip);
    } catch (_) {
      // Saving is best effort: a storage problem must never stop a game.
    }
  }

  void _refreshBoard({bool animate = true}) {
    _controller.updatePosition(_gameData(), animate: animate, resetPremove: true);
    setState(() => _confirmResign = false);
    _persist();
    _countResultForMaya();
    if (_game.isOver && !_overReported) {
      _overReported = true;
      widget.onGameOver?.call();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_movesScroll.hasClients) {
        _movesScroll.animateTo(
          _movesScroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ---- bot -------------------------------------------------------------

  Future<BotStrength> _strength() async {
    if (_setup.bot.adaptive) {
      return BotStrength.fromRating(await widget.ratingStore.load());
    }
    return BotStrength.fixedLevel(_setup.bot.level);
  }

  Future<void> _maybeBotMove() async {
    if (!mounted ||
        !_isBot ||
        _game.isOver ||
        _game.turn == _human ||
        _thinking ||
        _engineFailed) {
      return;
    }
    final token = ++_thinkToken;
    final plies = _game.moves.length;
    setState(() => _thinking = true);
    _controller.updatePosition(_gameData(), animate: false);

    Move? move;
    try {
      final bot = await _provider();
      final strength = await _strength();
      final results = await Future.wait<Object?>([
        bot.chooseMove(_game.position, strength),
        Future<void>.delayed(widget.thinkPause),
      ]);
      move = results[0] as Move?;
    } catch (_) {
      if (!mounted || token != _thinkToken) return;
      setState(() {
        _thinking = false;
        _engineFailed = true;
      });
      _controller.updatePosition(_gameData(), animate: false);
      return;
    }
    // Cancelled (undo, screen off, left the game) while thinking.
    if (!mounted || token != _thinkToken) return;

    setState(() => _thinking = false);
    // If the engine gave no usable move, play any legal one so the game goes on.
    move ??= _anyLegalMove();
    final beforeBot = _game.position;
    if (move != null && _game.moves.length == plies && _game.play(move)) {
      _botNote = widget.explainBotMoves ? explainBotMove(beforeBot, _game.lastMove!) : null;
      _refreshBoard();
    } else {
      _controller.updatePosition(_gameData(), animate: false);
    }
  }

  Move? _anyLegalMove() {
    for (final entry in _game.position.legalMoves.entries) {
      for (final to in entry.value.squares) {
        final isPromotion = _game.position.board.roleAt(entry.key) == Role.pawn &&
            (to.rank == Rank.first || to.rank == Rank.eighth);
        return NormalMove(
            from: entry.key, to: to, promotion: isPromotion ? Role.queen : null);
      }
    }
    return null;
  }

  void _stopThinking() {
    if (!_thinking) return;
    _thinkToken++;
    _thinking = false;
    _cancelBot();
    if (mounted) {
      _controller.updatePosition(_gameData(), animate: false);
      setState(() {});
    }
  }

  /// When a game against Maya ends, she adjusts a little for next time.
  Future<void> _countResultForMaya() async {
    if (!_isBot || !_setup.bot.adaptive || !_game.isOver || _ratingCounted) return;
    _ratingCounted = true; // set first: never count a game twice
    final winner = _game.winner;
    final result = winner == null
        ? HumanResult.draw
        : (winner == _human ? HumanResult.win : HumanResult.loss);
    try {
      await widget.ratingStore.record(result);
      final id = _gameId;
      if (id != null) await GameStore.instance.markRatingCounted(id);
    } catch (_) {}
  }

  // ---- actions ---------------------------------------------------------

  void _onUserMove(Move move, {bool? viaDragAndDrop}) {
    if (_game.play(move)) {
      if (AppSettings.instance.haptics) HapticFeedback.selectionClick();
      _botNote = null;
      _refreshBoard();
      _maybeBotMove();
    }
  }

  void _undo() {
    if (_isBot) {
      _stopThinking();
      // Take back the bot's reply and the person's move; if the bot has not
      // replied yet, just the person's move.
      if (!_game.undo()) return;
      _botNote = null;
      if (_game.turn != _human) _game.undo();
      _refreshBoard(animate: false);
      _maybeBotMove(); // only does something if the bot is now to move (person is Black, at the start)
      return;
    }
    if (_game.undo()) _refreshBoard(animate: false);
  }

  bool get _canUndo {
    if (!_game.canUndo) return false;
    if (_isBot && _game.isOver) return false; // keeps Maya's count honest
    if (_isBot && _game.moves.length == 1 && _human == Side.black) return false;
    return true;
  }

  void _review() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ReviewScreen(
        moves: _game.moves,
        humanSide: _isBot ? _human : null,
        opponentName: _isBot ? _setup.bot.name : null,
      ),
    ));
  }

  Future<void> _newGame() async {
    final ok = _game.moves.isEmpty ||
        _game.isOver ||
        await _ask(
          title: 'Start a new game?',
          body: 'The game in progress will be thrown away.',
          yes: 'New game',
          no: 'Keep playing',
        );
    if (!ok || !mounted) return;
    _stopThinking();
    final oldId = _gameId;
    if (oldId != null && !_game.isOver) {
      try {
        await GameStore.instance.discard(oldId);
      } catch (_) {}
    }
    _game = ChessGame();
    _gameId = null;
    _ratingCounted = false;
    _refreshBoard(animate: false);
    _maybeBotMove();
  }

  Future<void> _offerDraw() async {
    final asker = _game.turn;
    final accepted = await _ask(
      title: '${_sideName(asker.opposite)}, accept a draw?',
      body: '${_sideName(asker)} offers a draw.',
      yes: 'Accept draw',
      no: 'Keep playing',
    );
    if (accepted && mounted) {
      _game.agreeDraw();
      _refreshBoard();
    }
  }

  void _resign() {
    _stopThinking();
    _game.resign(_isBot ? _human : _game.turn);
    _refreshBoard();
  }

  Future<bool> _ask({
    required String title,
    required String body,
    required String yes,
    required String no,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(no)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    );
    return result ?? false;
  }

  // ---- words -----------------------------------------------------------

  static String _sideName(Side s) => s == Side.white ? 'White' : 'Black';

  String _headline() {
    if (_isBot) {
      final name = _setup.bot.name;
      return switch (_game.status) {
        GameStatus.playing => _engineFailed && _game.turn != _human
            ? "$name can't play right now"
            : _thinking
                ? '$name is thinking…'
                : 'Your move${_game.position.isCheck ? ' · check!' : ''}',
        GameStatus.checkmate => _game.winner == _human
            ? 'Checkmate. You win!'
            : 'Checkmate. $name wins.',
        GameStatus.resigned => 'You resigned. $name wins.',
        _ => _endingText(),
      };
    }
    return switch (_game.status) {
      GameStatus.playing =>
        '${_sideName(_game.turn)} to move${_game.position.isCheck ? ' · check!' : ''}',
      GameStatus.checkmate => 'Checkmate. ${_sideName(_game.winner!)} wins.',
      GameStatus.resigned =>
        '${_sideName(_game.resignedSide!)} resigned. ${_sideName(_game.winner!)} wins.',
      _ => _endingText(),
    };
  }

  String _endingText() => switch (_game.status) {
        GameStatus.stalemate => 'Draw by stalemate',
        GameStatus.insufficientMaterial => 'Draw: not enough pieces to checkmate',
        GameStatus.fiftyMoves => 'Draw: fifty moves without a capture or pawn move',
        GameStatus.repetition => 'Draw: the same position three times',
        GameStatus.drawAgreed => 'Draw agreed',
        _ => '',
      };

  String? _detail() {
    if (_engineFailed && _isBot && !_game.isOver) {
      return "The chess engine couldn't start on this phone. Pass and play still works.";
    }
    if (_botNote != null && !_game.isOver) {
      return _game.position.isCheck
          ? '$_botNote Your king is in check, so it must get out of it.'
          : _botNote;
    }
    return switch (_game.status) {
      GameStatus.playing when _game.position.isCheck =>
        'The king is attacked. It must get out of check.',
      GameStatus.playing when _game.moves.isEmpty && !_isBot =>
        'Drag a piece or tap it, then tap a square.',
      GameStatus.checkmate => 'The king is attacked and has no safe move.',
      GameStatus.stalemate =>
        'The player to move has no legal move but is not in check.',
      _ when _isBot && _setup.bot.adaptive && _game.isOver =>
        'Maya adjusts a little for your next game.',
      _ => null,
    };
  }

  // ---- screen ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final topSide = _orientation.opposite;
    final bottomSide = _orientation;
    final over = _game.isOver;
    final detail = _detail();

    return AppScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: Text(_isBot ? 'Play a bot' : 'Pass and play',
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          final boardSize = min(box.maxWidth - 32, box.maxHeight * 0.55);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: boardSize),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _playerRow(topSide, top: true),
                    const SizedBox(height: 8),
                    Chessboard(
                      controller: _controller,
                      size: boardSize,
                      orientation: _orientation,
                      onMove: _onUserMove,
                      settings: ChessboardSettings(
                        colorScheme: AppSettings.instance.boardColors,
                        pieceAssets: AppSettings.instance.pieceSet.assets,
                        enableCoordinates: true,
                        animationDuration: const Duration(milliseconds: 180),
                        borderRadius: const BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _playerRow(bottomSide, top: false),
                    const SizedBox(height: 10),
                    _MoveList(sans: _game.sans, controller: _movesScroll),
                    const SizedBox(height: 10),
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: c.surface,
                          border: Border.all(color: c.line),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_headline(),
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                            if (detail != null) ...[
                              const SizedBox(height: 4),
                              Text(detail,
                                  style: TextStyle(fontSize: 14, height: 1.4, color: c.ink2)),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (_confirmResign) ...[
                      const SizedBox(height: 10),
                      _ResignBar(
                        question: _isBot
                            ? 'Resign this game?'
                            : '${_sideName(_game.turn)}, resign this game?',
                        onKeep: () => setState(() => _confirmResign = false),
                        onResign: _resign,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(children: [
                      _ActionButton(
                        icon: Icons.undo_rounded,
                        label: 'Undo',
                        onTap: _canUndo ? _undo : null,
                      ),
                      if (!_isBot) ...[
                        const SizedBox(width: 8),
                        _ActionButton(
                          icon: Icons.screen_rotation_alt_rounded,
                          label: _autoFlip ? 'Flip: auto' : 'Flip board',
                          selected: _autoFlip,
                          onTap: () => setState(() {
                            // Tap flips now; long-press toggles auto-flip each turn.
                            _fixedOrientation = _orientation.opposite;
                            _autoFlip = false;
                            _persist();
                          }),
                          onLongPress: () => setState(() {
                            _autoFlip = !_autoFlip;
                            _persist();
                          }),
                        ),
                        const SizedBox(width: 8),
                        _ActionButton(
                          icon: Icons.handshake_outlined,
                          label: 'Draw',
                          onTap: over ? null : _offerDraw,
                        ),
                      ],
                      const SizedBox(width: 8),
                      _ActionButton(
                        icon: Icons.flag_outlined,
                        label: 'Resign',
                        onTap: over ? null : () => setState(() => _confirmResign = true),
                      ),
                    ]),
                    if (!_isBot) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Tip: press and hold "Flip board" to flip the board automatically each turn.',
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                    ],
                    if (over) ...[
                      if (_game.moves.length >= 2) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52)),
                          onPressed: _review,
                          icon: const Icon(Icons.fact_check_outlined),
                          label: const Text('Review this game'),
                        ),
                      ],
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        onPressed: _newGame,
                        child: const Text('New game'),
                      ),
                    ] else if (_game.moves.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      TextButton(onPressed: _newGame, child: const Text('New game')),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _playerRow(Side side, {required bool top}) {
    final over = _game.isOver;
    final toMove = !over && _game.turn == side;
    if (_isBot) {
      final isBotSide = side != _human;
      return _PlayerRow(
        white: side == Side.white,
        initial: isBotSide ? (_setup.bot.adaptive ? 'M' : '${_setup.bot.level}') : 'Y',
        name: isBotSide ? _setup.bot.name : 'You · ${_sideName(side)}',
        subtitle: isBotSide ? _setup.bot.subtitle : null,
        tag: isBotSide && _thinking ? 'Thinking…' : (toMove ? 'To move' : null),
      );
    }
    return _PlayerRow(
      white: side == Side.white,
      initial: side == Side.white ? 'W' : 'B',
      name: _sideName(side),
      tag: toMove ? 'To move' : null,
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.white,
    required this.initial,
    required this.name,
    this.subtitle,
    this.tag,
  });
  final bool white;
  final String initial;
  final String name;
  final String? subtitle;
  final String? tag;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(children: [
      Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: white ? const Color(0xFFF4F4F2) : const Color(0xFF2A2F37),
          border: Border.all(color: c.line),
        ),
        child: Text(initial,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: white ? const Color(0xFF14181E) : const Color(0xFFF4F4F2))),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            if (subtitle != null)
              Text(subtitle!, style: TextStyle(fontSize: 12, color: c.muted)),
          ],
        ),
      ),
      if (tag != null)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: c.accentSoft, borderRadius: BorderRadius.circular(999)),
          child: Text(tag!,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: c.accentInk)),
        ),
    ]);
  }
}

class _MoveList extends StatelessWidget {
  const _MoveList({required this.sans, required this.controller});
  final List<String> sans;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pieces = <String>[
      for (var i = 0; i < sans.length; i++)
        i.isEven ? '${i ~/ 2 + 1}. ${sans[i]}' : sans[i],
    ];
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.surface2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: pieces.isEmpty
          ? Align(
              alignment: Alignment.centerLeft,
              child: Text('Moves appear here',
                  style: TextStyle(fontSize: 14, color: c.muted)),
            )
          : ListView.separated(
              controller: controller,
              scrollDirection: Axis.horizontal,
              itemCount: pieces.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => Center(
                child: Text(pieces[i],
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: i == pieces.length - 1 ? FontWeight.w700 : FontWeight.w500,
                        color: i == pieces.length - 1 ? c.ink : c.ink2)),
              ),
            ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onLongPress,
    this.selected = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onTap != null;
    return Expanded(
      child: Material(
        color: selected ? c.accentSoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: c.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Opacity(
            opacity: enabled ? 1 : 0.4,
            child: SizedBox(
              height: 60,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 20, color: selected ? c.accentInk : c.ink),
                  const SizedBox(height: 3),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? c.accentInk : c.ink)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResignBar extends StatelessWidget {
  const _ResignBar(
      {required this.question, required this.onKeep, required this.onResign});
  final String question;
  final VoidCallback onKeep;
  final VoidCallback onResign;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.surface2,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        Expanded(
          child: Text(question,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ),
        TextButton(onPressed: onKeep, child: const Text('Keep playing')),
        FilledButton(onPressed: onResign, child: const Text('Resign')),
      ]),
    );
  }
}
