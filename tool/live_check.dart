// ignore_for_file: avoid_print
import 'package:chess_app/live/live_service.dart';

Future<void> main() async {
  final s = LichessLiveSource();
  final events = await s.events();
  print('events: ${events.length}, live: ${events.where((e) => e.ongoing).length}');
  final e = events.firstWhere((e) => e.ongoing, orElse: () => events.first);
  print('${e.name} | ${e.round} | ${e.roundId}');
  final games = await s.games(e.roundId);
  print('games: ${games.length}');
  for (final g in games.take(3)) {
    print('${g.white} (${g.whiteElo}) vs ${g.black} (${g.blackElo}): ${g.plies} plies, ${g.result}, clocks ${clockText(g.whiteClock)} / ${clockText(g.blackClock)}');
  }
}

