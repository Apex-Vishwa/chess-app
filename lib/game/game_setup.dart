import 'package:dartchess/dartchess.dart';

enum GameMode { passAndPlay, bot }

/// Which bot: Maya (adapts to the player) or one of ten fixed levels.
class BotChoice {
  const BotChoice.adaptive()
      : adaptive = true,
        level = 0;
  const BotChoice.fixed(this.level) : adaptive = false;

  final bool adaptive;

  /// 1 (easiest) to 10 (full strength). Unused for Maya.
  final int level;

  static const int levels = 10;

  String get name => adaptive ? 'Maya' : 'Level $level';
  String get subtitle => adaptive
      ? 'Friendly bot · adapts to you after each game'
      : 'Level $level of $levels';

  String encode() => adaptive ? 'adaptive' : 'level:$level';

  static BotChoice decode(String? text) {
    if (text != null && text.startsWith('level:')) {
      final n = int.tryParse(text.substring(6));
      if (n != null) return BotChoice.fixed(n.clamp(1, levels));
    }
    return const BotChoice.adaptive();
  }
}

/// How a game was set up.
class GameSetup {
  const GameSetup.passAndPlay()
      : mode = GameMode.passAndPlay,
        humanSide = Side.white,
        bot = const BotChoice.adaptive();
  const GameSetup.bot({required this.humanSide, required this.bot})
      : mode = GameMode.bot;

  final GameMode mode;

  /// The side the person plays. In pass and play it is not used.
  final Side humanSide;
  final BotChoice bot;

  bool get isBot => mode == GameMode.bot;
}
