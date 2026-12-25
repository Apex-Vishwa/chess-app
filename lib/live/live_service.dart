import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartchess/dartchess.dart';

/// The Live screen is the only part of the app that uses the internet. It
/// reads Lichess's free public broadcasts: no account, no key, nothing about
/// the person using the app is sent.

class LiveEvent {
  const LiveEvent({
    required this.roundId,
    required this.name,
    required this.round,
    required this.ongoing,
    required this.finished,
    this.location,
    this.startsAt,
  });
  final String roundId;
  final String name;
  final String round;
  final bool ongoing;
  final bool finished;
  final String? location;
  final DateTime? startsAt;
}

class LiveGame {
  const LiveGame({
    required this.white,
    required this.black,
    required this.sans,
    required this.positions,
    required this.moves,
    required this.result,
    this.whiteElo,
    this.blackElo,
    this.whiteTitle,
    this.blackTitle,
    this.whiteClock,
    this.blackClock,
  });
  final String white, black;
  final int? whiteElo, blackElo;
  final String? whiteTitle, blackTitle;
  final List<String> sans;
  final List<Position> positions; // positions[0] is the start
  final List<Move> moves;
  final String result; // '1-0', '0-1', '1/2-1/2' or '*'
  final Duration? whiteClock, blackClock;

  int get plies => moves.length;
  bool get finished => result != '*';
  Position get current => positions.last;
  String get key => '$white|$black';
}

/// Raised when the phone has no usable connection.
class LiveOffline implements Exception {
  const LiveOffline();
}

abstract class LiveSource {
  Future<List<LiveEvent>> events();
  Future<List<LiveGame>> games(String roundId);
}

// ---------------------------------------------------------------------------
// Parsing (pure, tested without a network)
// ---------------------------------------------------------------------------

List<LiveEvent> parseEvents(String json) {
  final data = jsonDecode(json) as Map<String, dynamic>;
  final out = <LiveEvent>[];
  for (final key in const ['active', 'past']) {
    final list = (data[key] is List)
        ? data[key] as List
        : ((data[key] as Map<String, dynamic>?)?['currentPageResults'] as List? ?? const []);
    for (final raw in list) {
      final item = raw as Map<String, dynamic>;
      final tour = item['tour'] as Map<String, dynamic>? ?? const {};
      final round = item['round'] as Map<String, dynamic>? ?? const {};
      final id = round['id'];
      if (id is! String) continue;
      final info = tour['info'] as Map<String, dynamic>?;
      final starts = round['startsAt'];
      out.add(LiveEvent(
        roundId: id,
        name: '${tour['name'] ?? 'Broadcast'}',
        round: '${round['name'] ?? ''}',
        ongoing: round['ongoing'] == true,
        finished: round['finished'] == true,
        location: info?['location'] as String?,
        startsAt: starts is int ? DateTime.fromMillisecondsSinceEpoch(starts) : null,
      ));
    }
  }
  return out;
}

List<LiveGame> parseGames(String pgn) {
  final games = <LiveGame>[];
  for (final game in PgnGame.parseMultiGamePgn(pgn)) {
    final h = game.headers;
    final sans = <String>[];
    final moves = <Move>[];
    final positions = <Position>[Chess.initial];
    Duration? whiteClock, blackClock;
    Position pos = Chess.initial;
    for (final node in game.moves.mainline()) {
      final move = pos.parseSan(node.san);
      if (move == null) break;
      sans.add(node.san);
      moves.add(move);
      pos = pos.play(move);
      positions.add(pos);
      final comment = node.comments?.map(PgnComment.fromPgn).map((c) => c.clock).whereType<Duration>();
      final clock = (comment == null || comment.isEmpty) ? null : comment.first;
      if (clock != null) {
        // The mover's clock is the one this comment belongs to.
        if (positions.length.isEven) {
          whiteClock = clock; // after White's move, positions.length == 2, 4, ...
        } else {
          blackClock = clock;
        }
      }
    }
    games.add(LiveGame(
      white: _name(h['White']),
      black: _name(h['Black']),
      whiteElo: int.tryParse(h['WhiteElo'] ?? ''),
      blackElo: int.tryParse(h['BlackElo'] ?? ''),
      whiteTitle: _title(h['WhiteTitle']),
      blackTitle: _title(h['BlackTitle']),
      sans: sans,
      moves: moves,
      positions: positions,
      result: h['Result'] ?? '*',
      whiteClock: whiteClock,
      blackClock: blackClock,
    ));
  }
  return games;
}

String _name(String? raw) {
  if (raw == null || raw.isEmpty || raw == '?') return 'Player';
  // Lichess writes "Surname, Given". Show it the natural way round.
  final i = raw.indexOf(', ');
  if (i > 0 && raw.indexOf(',', i + 1) < 0) return '${raw.substring(i + 2)} ${raw.substring(0, i)}';
  return raw;
}

String? _title(String? raw) => (raw == null || raw.isEmpty || raw == '?') ? null : raw;

String clockText(Duration? d) {
  if (d == null) return '–';
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  return h > 0
      ? '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}'
      : '$m:${s.toString().padLeft(2, '0')}';
}

// ---------------------------------------------------------------------------
// The network, kept very small: plain GET requests with a short timeout.
// ---------------------------------------------------------------------------

class LichessLiveSource implements LiveSource {
  LichessLiveSource({HttpClient? client}) : _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 8);
    _client.userAgent = 'ChessApp-Live';
  }
  final HttpClient _client;

  Future<String> _get(String url, String accept) async {
    try {
      final request = await _client.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 10));
      request.headers.set(HttpHeaders.acceptHeader, accept);
      final response = await request.close().timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        await response.drain<void>();
        throw const LiveOffline();
      }
      return await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
    } on SocketException {
      throw const LiveOffline();
    } on HandshakeException {
      throw const LiveOffline();
    } on TimeoutException {
      throw const LiveOffline();
    } on HttpException {
      throw const LiveOffline();
    }
  }

  @override
  Future<List<LiveEvent>> events() async =>
      parseEvents(await _get('https://lichess.org/api/broadcast/top?page=1', 'application/json'));

  @override
  Future<List<LiveGame>> games(String roundId) async => parseGames(
        await _get('https://lichess.org/api/broadcast/round/$roundId.pgn', 'application/x-chess-pgn'),
      );
}
