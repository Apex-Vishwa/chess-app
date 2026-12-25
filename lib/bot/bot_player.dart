import 'dart:async';
import 'dart:math';

import 'package:dartchess/dartchess.dart';

import 'bot_move_picker.dart';
import 'bot_strength.dart';
import 'uci.dart';

/// A chess engine that speaks UCI. Stockfish in the app; a script in tests.
abstract class UciEngine {
  Stream<String> get lines;
  void send(String command);
  Future<void> dispose();
}

/// Asks an engine for moves at a chosen strength. Search runs inside the
/// engine's own native thread, so awaiting [chooseMove] never freezes the UI.
class BotPlayer {
  BotPlayer(this._engine, {Random? random}) : _random = random ?? Random() {
    _subscription = _engine.lines.listen(_onLine);
    // Small and quiet: one thread and a small hash suit cheap phones.
    _engine.send('setoption name Threads value 1');
    _engine.send('setoption name Hash value 16');
  }

  final UciEngine _engine;
  final Random _random;
  late final StreamSubscription<String> _subscription;

  _Search? _search;
  int _staleBestmoves = 0;
  int? _multiPv;
  bool? _limited;
  int? _elo;

  void _onLine(String line) {
    if (line.startsWith('bestmove')) {
      if (_staleBestmoves > 0) {
        // The answer to a search we gave up waiting for: not for the current one.
        _staleBestmoves--;
        return;
      }
      _search?.finish(parseBestMove(line));
      return;
    }
    final info = parseInfo(line);
    if (info != null) _search?.infos[info.multiPv] = info;
  }

  void _setMultiPv(int n) {
    if (_multiPv != n) {
      _engine.send('setoption name MultiPV value $n');
      _multiPv = n;
    }
  }

  void _setLimit(int? elo) {
    final limited = elo != null;
    if (_limited != limited) {
      _engine.send('setoption name UCI_LimitStrength value $limited');
      _limited = limited;
    }
    if (limited && _elo != elo) {
      _engine.send('setoption name UCI_Elo value $elo');
      _elo = elo;
    }
  }

  void _configure(BotStrength s) {
    _setMultiPv(s.multiPv);
    _setLimit(s.uciElo);
  }

  /// Full-strength analysis of [position]: the engine's best [multiPv] lines,
  /// best first, scored for the side to move. Used by game review. Returns an
  /// empty list if cancelled or if the position has no moves.
  Future<List<UciInfo>> analyze(
    Position position, {
    int multiPv = 3,
    int moveTimeMs = 500,
  }) async {
    await cancel();
    final search = _search = _Search();
    _setMultiPv(multiPv);
    _setLimit(null);
    _engine.send('position fen ${position.fen}');
    _engine.send('go movetime $moveTimeMs');
    try {
      await search.done.future.timeout(Duration(milliseconds: moveTimeMs + 4000));
    } on TimeoutException {
      _engine.send('stop');
      await search.done.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () {
          _staleBestmoves++;
          return null;
        },
      );
    }
    if (identical(_search, search)) _search = null;
    if (search.cancelled) return const [];
    final ranked = search.infos.keys.toList()..sort();
    return [for (final k in ranked) search.infos[k]!];
  }
  /// The bot's move in [position], or null if the search was cancelled (or the
  /// engine had no move, which only happens when the game is already over).
  Future<Move?> chooseMove(Position position, BotStrength strength) async {
    await cancel();
    final search = _search = _Search();
    _configure(strength);
    _engine.send('position fen ${position.fen}');
    _engine.send(strength.goCommand);

    String? best;
    try {
      best = await search.done.future
          .timeout(Duration(milliseconds: strength.moveTimeMs + 4000));
    } on TimeoutException {
      _engine.send('stop');
      best = await search.done.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () {
          _staleBestmoves++;
          return null;
        },
      );
    }
    if (identical(_search, search)) _search = null;
    if (search.cancelled) return null;

    Move? move;
    if (strength.humanLike) {
      final ranked = search.infos.keys.toList()..sort();
      final picked = BotMovePicker.pick(
        [for (final k in ranked) Candidate(search.infos[k]!.firstMove, search.infos[k]!.scoreCp)],
        strength,
        _random,
      );
      move = _legal(position, picked?.uci);
    }
    return move ?? _legal(position, best);
  }

  Move? _legal(Position position, String? uci) {
    if (uci == null) return null;
    final move = Move.parse(uci);
    return move != null && position.isLegal(move) ? move : null;
  }

  /// Stops any search in progress; its [chooseMove] then returns null.
  Future<void> cancel() async {
    final search = _search;
    if (search == null) return;
    search.cancelled = true;
    _engine.send('stop');
    await search.done.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () {
        _staleBestmoves++;
        return null;
      },
    );
    if (identical(_search, search)) _search = null;
  }

  Future<void> dispose() async {
    await _subscription.cancel();
    await _engine.dispose();
  }
}

class _Search {
  final Completer<String?> done = Completer<String?>();
  final Map<int, UciInfo> infos = {};
  bool cancelled = false;

  void finish(String? best) {
    if (!done.isCompleted) done.complete(best);
  }
}
