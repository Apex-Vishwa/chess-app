import 'dart:math';

import 'package:chess_app/bot/adaptive_rating.dart';
import 'package:chess_app/bot/bot_move_picker.dart';
import 'package:chess_app/bot/bot_strength.dart';
import 'package:chess_app/bot/uci.dart';
import 'package:chess_app/game/game_setup.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('reading engine output', () {
    test('a normal info line', () {
      final i = parseInfo(
          'info depth 12 seldepth 18 multipv 2 score cp 34 nodes 1000 nps 500000 pv e2e4 e7e5 g1f3');
      expect(i, isNotNull);
      expect(i!.multiPv, 2);
      expect(i.scoreCp, 34);
      expect(i.firstMove, 'e2e4');
    });

    test('negative scores and no multipv field', () {
      final i = parseInfo('info depth 3 score cp -120 pv d7d5');
      expect(i!.multiPv, 1);
      expect(i.scoreCp, -120);
    });

    test('mate scores become huge, and closer mates are bigger', () {
      final m1 = parseInfo('info depth 5 score mate 1 pv d1h5')!;
      final m3 = parseInfo('info depth 9 score mate 3 pv d1h5')!;
      final mated = parseInfo('info depth 9 score mate -2 pv a7a6')!;
      expect(m1.scoreCp, greaterThan(m3.scoreCp));
      expect(m3.scoreCp, greaterThan(50000));
      expect(mated.scoreCp, lessThan(-50000));
    });

    test('promotion moves keep their piece letter', () {
      expect(parseInfo('info depth 4 score cp 900 pv e7e8q e1d2')!.firstMove, 'e7e8q');
    });

    test('lines that are not evaluations are ignored', () {
      expect(parseInfo('info string NNUE evaluation using nn.nnue'), isNull);
      expect(parseInfo('info depth 8 score cp 20 lowerbound pv e2e4'), isNull);
      expect(parseInfo('info depth 8 score cp 20 upperbound pv e2e4'), isNull);
      expect(parseInfo('info depth 1 currmove e2e4 currmovenumber 1'), isNull);
      expect(parseInfo('bestmove e2e4'), isNull);
      expect(parseInfo(''), isNull);
    });

    test('bestmove lines', () {
      expect(parseBestMove('bestmove e2e4 ponder e7e5'), 'e2e4');
      expect(parseBestMove('bestmove g1f3'), 'g1f3');
      expect(parseBestMove('bestmove (none)'), isNull);
      expect(parseBestMove('bestmove 0000'), isNull);
      expect(parseBestMove('info depth 1'), isNull);
    });
  });

  group('bot strength', () {
    test('the weakest bots play like a beginner, not like Stockfish', () {
      final s = BotStrength.fromRating(400);
      expect(s.humanLike, isTrue);
      expect(s.depth, 1);
      expect(s.uciElo, isNull);
      expect(s.multiPv, greaterThan(1));
    });

    test('mistakes shrink steadily as the rating rises', () {
      var slip = 1.0;
      var temp = 1000.0;
      for (var r = 400; r < BotStrength.humanCeiling; r += 40) {
        final s = BotStrength.fromRating(r);
        expect(s.slipChance, lessThanOrEqualTo(slip));
        expect(s.temperatureCp, lessThanOrEqualTo(temp));
        slip = s.slipChance;
        temp = s.temperatureCp;
      }
      expect(BotStrength.fromRating(400).slipChance, greaterThan(0.25));
    });

    test('search depth never decreases with rating in the human-like range', () {
      var depth = 0;
      for (var r = 400; r < BotStrength.humanCeiling; r += 20) {
        final d = BotStrength.fromRating(r).depth;
        expect(d, greaterThanOrEqualTo(depth));
        depth = d;
      }
    });

    test("middle bots use Stockfish's own limiter, within its allowed range", () {
      for (final r in [1320, 1500, 1800, 2100, 2500, 2999]) {
        final s = BotStrength.fromRating(r);
        expect(s.humanLike, isFalse, reason: 'rating $r');
        expect(s.uciElo, inInclusiveRange(1320, 3190), reason: 'rating $r');
        expect(s.multiPv, 1);
      }
    });

    test('the top level is unrestricted Stockfish', () {
      final s = BotStrength.fromRating(3000);
      expect(s.uciElo, isNull);
      expect(s.humanLike, isFalse);
      expect(s.goCommand, startsWith('go movetime'));
    });

    test('out-of-range ratings are clamped', () {
      expect(BotStrength.fromRating(-50).rating, BotStrength.minRating);
      expect(BotStrength.fromRating(99999).rating, BotStrength.maxRating);
    });

    test('move time stays short enough for a cheap phone', () {
      for (var r = 400; r <= 3000; r += 100) {
        expect(BotStrength.fromRating(r).moveTimeMs, lessThanOrEqualTo(1200));
      }
    });

    test('ten fixed levels, easiest first, each stronger than the last', () {
      expect(BotStrength.fixedLevelRatings.length, BotChoice.levels);
      for (var i = 1; i < BotStrength.fixedLevelRatings.length; i++) {
        expect(BotStrength.fixedLevelRatings[i],
            greaterThan(BotStrength.fixedLevelRatings[i - 1]));
      }
      expect(BotStrength.fixedLevel(1).rating, 400);
      expect(BotStrength.fixedLevel(10).rating, 3000);
      expect(BotStrength.fixedLevel(99).rating, 3000); // clamped
      expect(BotStrength.fixedLevel(0).rating, 400);
    });

    test('go command carries the depth limit only for human-like levels', () {
      expect(BotStrength.fromRating(400).goCommand, 'go depth 1 movetime 600');
      expect(BotStrength.fromRating(1500).goCommand, startsWith('go movetime '));
    });
  });

  group('human-like move choice', () {
    const candidates = [
      Candidate('e2e4', 50),
      Candidate('d2d4', -100),
      Candidate('f2f3', -400),
      Candidate('a2a3', -900),
    ];

    double bestRate(int rating, {int runs = 4000}) {
      final random = Random(7);
      final strength = BotStrength.fromRating(rating);
      var best = 0;
      for (var i = 0; i < runs; i++) {
        if (BotMovePicker.pick(candidates, strength, random)!.uci == 'e2e4') best++;
      }
      return best / runs;
    }

    test('stronger bots pick the best move more often', () {
      final beginner = bestRate(400);
      final improver = bestRate(900);
      final strong = bestRate(1300);
      expect(beginner, lessThan(improver));
      expect(improver, lessThan(strong));
      expect(strong, greaterThan(0.8));
    });

    test('even the weakest bot usually plays something sensible, not the worst move', () {
      final random = Random(3);
      final s = BotStrength.fromRating(400);
      var worst = 0;
      const runs = 4000;
      for (var i = 0; i < runs; i++) {
        if (BotMovePicker.pick(candidates, s, random)!.uci == 'a2a3') worst++;
      }
      expect(worst / runs, lessThan(0.15));
    });

    test('and the weakest bot does make mistakes', () {
      expect(bestRate(400), lessThan(0.6));
    });

    test('a forced mate is always taken, even by a beginner who might slip', () {
      final mateOptions = [
        const Candidate('d1h5', 99999),
        const Candidate('a2a3', 20),
        const Candidate('b2b3', 10),
      ];
      final random = Random(11);
      final s = BotStrength.fromRating(1250); // little slip chance
      var mates = 0;
      for (var i = 0; i < 2000; i++) {
        if (BotMovePicker.pick(mateOptions, s, random)!.uci == 'd1h5') mates++;
      }
      expect(mates / 2000, greaterThan(0.95));
    });

    test('limited and full-strength levels trust the engine: first candidate', () {
      final random = Random(1);
      for (final r in [1500, 2400, 3000]) {
        for (var i = 0; i < 50; i++) {
          expect(
              BotMovePicker.pick(candidates, BotStrength.fromRating(r), random)!.uci,
              'e2e4');
        }
      }
    });

    test('no candidates gives no move; one candidate is returned', () {
      final random = Random(1);
      final s = BotStrength.fromRating(400);
      expect(BotMovePicker.pick(const [], s, random), isNull);
      expect(BotMovePicker.pick(const [Candidate('e2e4', 0)], s, random)!.uci, 'e2e4');
    });
  });

  group("Maya's adaptive strength", () {
    test('stronger after the player wins, gentler after a loss, same on a draw', () {
      expect(AdaptiveRating.next(700, HumanResult.win), 800);
      expect(AdaptiveRating.next(700, HumanResult.loss), 600);
      expect(AdaptiveRating.next(700, HumanResult.draw), 700);
    });

    test('never goes below the floor or above the ceiling', () {
      expect(AdaptiveRating.next(400, HumanResult.loss), 400);
      expect(AdaptiveRating.next(2800, HumanResult.win), 2800);
      expect(AdaptiveRating.next(2750, HumanResult.win), 2800);
    });

    test('the store starts at the default and remembers results', () async {
      SharedPreferences.setMockInitialValues({});
      const store = AdaptiveRatingStore();
      expect(await store.load(), AdaptiveRating.start);
      expect(await store.record(HumanResult.win), AdaptiveRating.start + 100);
      expect(await store.load(), AdaptiveRating.start + 100);
      expect(await store.record(HumanResult.loss), AdaptiveRating.start);
    });

    test('a silly stored value is pulled back into range', () async {
      SharedPreferences.setMockInitialValues({'maya_strength': 99999});
      expect(await const AdaptiveRatingStore().load(), AdaptiveRating.ceiling);
    });
  });

  group('bot choice and game setup', () {
    test('choices survive saving and loading', () {
      expect(BotChoice.decode(const BotChoice.adaptive().encode()).adaptive, isTrue);
      final fixed = BotChoice.decode(const BotChoice.fixed(7).encode());
      expect(fixed.adaptive, isFalse);
      expect(fixed.level, 7);
    });

    test('damaged or missing saved choices fall back to Maya', () {
      expect(BotChoice.decode(null).adaptive, isTrue);
      expect(BotChoice.decode('level:abc').adaptive, isTrue);
      expect(BotChoice.decode('nonsense').adaptive, isTrue);
      expect(BotChoice.decode('level:99').level, BotChoice.levels);
    });

    test('names players see never show a rating number', () {
      expect(const BotChoice.adaptive().name, 'Maya');
      expect(const BotChoice.fixed(4).subtitle, 'Level 4 of 10');
      expect(const BotChoice.adaptive().subtitle, isNot(matches(RegExp(r'\d{3,}'))));
    });

    test('game setups', () {
      expect(const GameSetup.passAndPlay().isBot, isFalse);
      final s = GameSetup.bot(humanSide: Side.black, bot: const BotChoice.fixed(2));
      expect(s.isBot, isTrue);
      expect(s.humanSide, Side.black);
    });
  });
}
