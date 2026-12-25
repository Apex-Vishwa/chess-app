import 'dart:math';

import 'bot_strength.dart';

/// A move the engine considered, with its score for the side to move.
class Candidate {
  const Candidate(this.uci, this.scoreCp);
  final String uci;
  final int scoreCp;
}

/// Chooses a move the way a weaker human would: usually a good one, sometimes
/// a worse one, never a random wild move, because only the engine's top
/// candidates are considered.
class BotMovePicker {
  const BotMovePicker._();

  /// Scores beyond this are treated alike, so a forced mate is "as good as it
  /// gets" and a bot that can see mate in one reliably takes it.
  static const double _scoreClip = 1500;

  /// [candidates] must be ordered best first. Returns null if there are none.
  static Candidate? pick(
    List<Candidate> candidates,
    BotStrength strength,
    Random random,
  ) {
    if (candidates.isEmpty) return null;
    if (!strength.humanLike || candidates.length == 1) return candidates.first;

    // An oversight: any of the candidates, ignoring how good it is.
    if (random.nextDouble() < strength.slipChance) {
      return candidates[random.nextInt(candidates.length)];
    }

    // Otherwise prefer better moves, with worse ones less likely.
    double clip(int cp) => cp.clamp(-_scoreClip, _scoreClip).toDouble();
    final best = clip(candidates.first.scoreCp);
    final weights = [
      for (final c in candidates)
        exp((clip(c.scoreCp) - best) / strength.temperatureCp),
    ];
    var roll = random.nextDouble() * weights.fold<double>(0, (a, b) => a + b);
    for (var i = 0; i < candidates.length; i++) {
      roll -= weights[i];
      if (roll <= 0) return candidates[i];
    }
    return candidates.last;
  }
}
