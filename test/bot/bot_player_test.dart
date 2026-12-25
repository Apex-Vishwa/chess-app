import 'dart:math';

import 'package:chess_app/bot/bot_player.dart';
import 'package:chess_app/bot/bot_strength.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_engine.dart';

void main() {
  group('talking to the engine', () {
    test('setup: one thread, small hash', () {
      final engine = FakeEngine();
      BotPlayer(engine);
      expect(engine.sent, contains('setoption name Threads value 1'));
      expect(engine.sent, contains('setoption name Hash value 16'));
    });

    test('a limited-strength level sets the limiter and plays the engine move', () async {
      final engine = FakeEngine(onCommand: (c) => c.startsWith('go')
          ? ['info depth 9 score cp 31 pv e2e4 e7e5', 'bestmove e2e4 ponder e7e5']
          : const []);
      final bot = BotPlayer(engine);
      final move = await bot.chooseMove(Chess.initial, BotStrength.fromRating(1500));

      expect(move?.uci, 'e2e4');
      expect(engine.sent, contains('setoption name MultiPV value 1'));
      expect(engine.sent, contains('setoption name UCI_LimitStrength value true'));
      expect(engine.sent, contains('setoption name UCI_Elo value 1500'));
      expect(engine.sent, contains('position fen ${Chess.initial.fen}'));
      expect(engine.sent.last, startsWith('go movetime'));
    });

    test('options are only sent when they change', () async {
      final engine = FakeEngine(
          onCommand: (c) => c.startsWith('go') ? ['bestmove e2e4'] : const []);
      final bot = BotPlayer(engine);
      await bot.chooseMove(Chess.initial, BotStrength.fromRating(1500));
      await bot.chooseMove(Chess.initial, BotStrength.fromRating(1500));
      expect(engine.sent.where((c) => c.contains('UCI_Elo')).length, 1);
      expect(engine.sent.where((c) => c.contains('MultiPV')).length, 1);

      await bot.chooseMove(Chess.initial, BotStrength.fromRating(1800));
      expect(engine.sent.where((c) => c.contains('UCI_Elo')).length, 2);
      expect(engine.sent.last, startsWith('go movetime'));
    });

    test('full strength turns the limiter off again', () async {
      final engine = FakeEngine(
          onCommand: (c) => c.startsWith('go') ? ['bestmove e2e4'] : const []);
      final bot = BotPlayer(engine);
      await bot.chooseMove(Chess.initial, BotStrength.fromRating(1500));
      await bot.chooseMove(Chess.initial, BotStrength.fromRating(3000));
      expect(engine.sent, contains('setoption name UCI_LimitStrength value false'));
    });

    test('a beginner asks for several candidates at shallow depth', () async {
      final engine = FakeEngine(onCommand: (c) => c.startsWith('go')
          ? [
              'info depth 1 multipv 1 score cp 40 pv e2e4',
              'info depth 1 multipv 2 score cp 20 pv d2d4',
              'info depth 1 multipv 3 score cp -30 pv g1f3',
              'bestmove e2e4',
            ]
          : const []);
      final bot = BotPlayer(engine, random: Random(5));
      final move = await bot.chooseMove(Chess.initial, BotStrength.fromRating(400));

      expect(['e2e4', 'd2d4', 'g1f3'], contains(move?.uci));
      expect(engine.sent, contains('setoption name MultiPV value 6'));
      expect(engine.sent, contains('setoption name UCI_LimitStrength value false'));
      expect(engine.sent.last, 'go depth 1 movetime 600');
    });

    test('a beginner sometimes plays a lesser move, never an illegal one', () async {
      final engine = FakeEngine(onCommand: (c) => c.startsWith('go')
          ? [
              'info depth 1 multipv 1 score cp 40 pv e2e4',
              'info depth 1 multipv 2 score cp 20 pv d2d4',
              'info depth 1 multipv 3 score cp -30 pv g1f3',
              'bestmove e2e4',
            ]
          : const []);
      final bot = BotPlayer(engine, random: Random(21));
      final seen = <String>{};
      for (var i = 0; i < 60; i++) {
        final move = await bot.chooseMove(Chess.initial, BotStrength.fromRating(400));
        expect(move, isNotNull);
        expect(Chess.initial.isLegal(move!), isTrue);
        seen.add(move.uci);
      }
      expect(seen.length, greaterThan(1));
    });

    test('an illegal move from the engine is never played', () async {
      final engine = FakeEngine(
          onCommand: (c) => c.startsWith('go') ? ['bestmove e7e5'] : const []);
      final bot = BotPlayer(engine);
      // e7e5 is Black's move; it's White's turn.
      expect(await bot.chooseMove(Chess.initial, BotStrength.fromRating(1500)), isNull);
    });

    test('"bestmove (none)" gives no move', () async {
      final engine = FakeEngine(
          onCommand: (c) => c.startsWith('go') ? ['bestmove (none)'] : const []);
      final bot = BotPlayer(engine);
      expect(await bot.chooseMove(Chess.initial, BotStrength.fromRating(1500)), isNull);
    });

    test('a search that is cancelled returns nothing, even if the engine answers', () async {
      final engine = FakeEngine(onCommand: (c) => c == 'stop' ? ['bestmove e2e4'] : const []);
      final bot = BotPlayer(engine);
      final pending = bot.chooseMove(Chess.initial, BotStrength.fromRating(1500));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await bot.cancel();
      expect(await pending, isNull);
      expect(engine.sent, contains('stop'));
    });

    test('a new search after a cancel starts clean', () async {
      var searches = 0;
      final engine = FakeEngine(onCommand: (c) {
        if (c == 'stop') return ['bestmove d2d4'];
        if (c.startsWith('go')) {
          searches++;
          return searches == 1 ? const <String>[] : ['bestmove e2e4'];
        }
        return const [];
      });
      final bot = BotPlayer(engine);
      final first = bot.chooseMove(Chess.initial, BotStrength.fromRating(1500));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final second = bot.chooseMove(Chess.initial, BotStrength.fromRating(1500));
      expect(await first, isNull);
      expect((await second)?.uci, 'e2e4');
    });

    test('cancel with nothing running does nothing', () async {
      final engine = FakeEngine();
      final bot = BotPlayer(engine);
      await bot.cancel();
      expect(engine.sent.contains('stop'), isFalse);
    });

    test('dispose shuts the engine down', () async {
      final engine = FakeEngine();
      final bot = BotPlayer(engine);
      await bot.dispose();
      expect(engine.disposed, isTrue);
    });

    test('the bot can play for Black from a mid-game position', () async {
      final position = Chess.fromSetup(
          Setup.parseFen('rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1'));
      final engine = FakeEngine(
          onCommand: (c) => c.startsWith('go') ? ['bestmove e7e5'] : const []);
      final bot = BotPlayer(engine);
      final move = await bot.chooseMove(position, BotStrength.fromRating(1500));
      expect(move?.uci, 'e7e5');
      expect(engine.sent, contains('position fen ${position.fen}'));
    });
  });
}
