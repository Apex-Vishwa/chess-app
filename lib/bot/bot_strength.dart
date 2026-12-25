/// How strongly a bot plays, derived from one internal number (the "rating").
/// The beginner path never shows this number; players only see names and
/// "Level 3 of 10".
///
/// Two ways of playing weakly:
///  * Below [humanCeiling]: Stockfish searches only a few moves deep and lists
///    its top candidate moves; the bot then picks among them the way a
///    beginner does, usually a sensible move, sometimes a worse one. This gives
///    human-looking mistakes instead of random blunders.
///  * From [humanCeiling] up: Stockfish's own strength limiter (UCI_Elo).
///  * From [maxRating]: Stockfish at full strength.
class BotStrength {
  const BotStrength._({
    required this.rating,
    required this.humanLike,
    required this.multiPv,
    required this.depth,
    required this.moveTimeMs,
    required this.temperatureCp,
    required this.slipChance,
    this.uciElo,
  });

  static const int minRating = 400;
  static const int maxRating = 3000;
  static const int humanCeiling = 1320; // Stockfish's lowest UCI_Elo
  static const int _uciEloMax = 3190;

  /// Ratings of the ten fixed levels, easiest first.
  static const List<int> fixedLevelRatings = [
    400, 600, 800, 1000, 1200, 1500, 1800, 2100, 2500, 3000,
  ];

  final int rating;

  /// True: choose among Stockfish's top moves like a beginner would.
  final bool humanLike;

  /// How many candidate moves Stockfish reports.
  final int multiPv;

  /// Search depth limit (human-like levels only; 0 means no depth limit).
  final int depth;

  /// Time limit for one move, in milliseconds. Kept short for cheap phones.
  final int moveTimeMs;

  /// Human-like levels: how much worse than the best a pick may be, in
  /// centipawns. Larger means more mistakes.
  final double temperatureCp;

  /// Human-like levels: chance of picking any candidate at random (an oversight).
  final double slipChance;

  /// Stockfish's UCI_Elo for limited levels, or null when not limited.
  final int? uciElo;

  factory BotStrength.fixedLevel(int level) {
    final index = (level - 1).clamp(0, fixedLevelRatings.length - 1);
    return BotStrength.fromRating(fixedLevelRatings[index]);
  }

  factory BotStrength.fromRating(int rating) {
    final r = rating.clamp(minRating, maxRating);
    if (r < humanCeiling) {
      final t = (humanCeiling - r) / (humanCeiling - minRating); // 1 = weakest
      return BotStrength._(
        rating: r,
        humanLike: true,
        multiPv: 6,
        depth: r < 600 ? 1 : (r < 900 ? 2 : (r < 1150 ? 3 : 4)),
        moveTimeMs: 600,
        temperatureCp: 60 + 240 * t,
        slipChance: 0.30 * t,
      );
    }
    if (r >= maxRating) {
      return BotStrength._(
        rating: r,
        humanLike: false,
        multiPv: 1,
        depth: 0,
        moveTimeMs: 1200,
        temperatureCp: 0,
        slipChance: 0,
      );
    }
    final t = (r - humanCeiling) / (maxRating - humanCeiling);
    return BotStrength._(
      rating: r,
      humanLike: false,
      multiPv: 1,
      depth: 0,
      moveTimeMs: 250 + (t * 750).round(),
      temperatureCp: 0,
      slipChance: 0,
      uciElo: r.clamp(humanCeiling, _uciEloMax),
    );
  }

  /// The UCI "go" command for this strength.
  String get goCommand =>
      depth > 0 ? 'go depth $depth movetime $moveTimeMs' : 'go movetime $moveTimeMs';
}
