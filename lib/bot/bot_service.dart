import 'package:multistockfish/multistockfish.dart';

import 'bot_player.dart';

/// Stockfish (the ~1 MB built-in net, nothing to download) behind [UciEngine].
class StockfishEngine implements UciEngine {
  StockfishEngine._(this._stockfish);

  final Stockfish _stockfish;

  static Future<StockfishEngine> start() async =>
      StockfishEngine._(await Stockfish.create(flavor: StockfishFlavor.light));

  @override
  Stream<String> get lines => _stockfish.stdout;

  @override
  void send(String command) => _stockfish.stdin = command;

  @override
  Future<void> dispose() => _stockfish.dispose();
}

/// The one shared bot for the whole app. Stockfish allows a single live engine
/// of this kind, and keeping it between games makes the next game start
/// instantly. An idle engine uses no processor time.
class BotService {
  BotService._();
  static final BotService instance = BotService._();

  Future<BotPlayer>? _player;

  /// Starts the engine on first use. If starting fails, the next call tries again.
  Future<BotPlayer> player() {
    return _player ??= () async {
      try {
        return BotPlayer(await StockfishEngine.start());
      } catch (_) {
        _player = null;
        rethrow;
      }
    }();
  }

  /// Stops any search in progress (screen off, app in the background).
  Future<void> pause() async {
    final future = _player;
    if (future == null) return;
    try {
      await (await future).cancel();
    } catch (_) {}
  }
}
