import 'package:shared_preferences/shared_preferences.dart';

import 'bot_strength.dart';

enum HumanResult { win, draw, loss }

/// Maya's strength follows the player: a little stronger after a loss for her,
/// a little weaker after a win for her, so games stay close. The number is
/// never shown.
class AdaptiveRating {
  const AdaptiveRating._();

  static const int start = 700;
  static const int step = 100;
  static const int floor = BotStrength.minRating;
  static const int ceiling = 2800;

  /// Maya's new strength after a game, given how the human did.
  static int next(int current, HumanResult humanResult) {
    final changed = switch (humanResult) {
      HumanResult.win => current + step, // the player won: Maya gets stronger
      HumanResult.loss => current - step, // the player lost: Maya eases off
      HumanResult.draw => current,
    };
    return changed.clamp(floor, ceiling);
  }
}

/// Keeps Maya's strength on the phone.
class AdaptiveRatingStore {
  const AdaptiveRatingStore();

  static const _key = 'maya_strength';

  Future<int> load() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getInt(_key) ?? AdaptiveRating.start)
        .clamp(AdaptiveRating.floor, AdaptiveRating.ceiling);
  }

  Future<int> record(HumanResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final updated = AdaptiveRating.next(await load(), result);
    await prefs.setInt(_key, updated);
    return updated;
  }
}
