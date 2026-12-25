/// One line of Stockfish's search report, reduced to what the bots need.
class UciInfo {
  const UciInfo({
    required this.multiPv,
    required this.scoreCp,
    required this.firstMove,
    this.pv = const [],
    this.depth = 0,
  });

  /// 1 = the engine's best line, 2 = second best, and so on.
  final int multiPv;

  /// Score for the side to move, in centipawns. Mates are turned into very
  /// large numbers (closer mates larger).
  final int scoreCp;

  /// First move of the line, in UCI ("e2e4", "e7e8q").
  final String firstMove;

  /// The whole line the engine expects, in UCI, starting with [firstMove].
  final List<String> pv;

  /// How deep the engine had searched when it reported this line.
  final int depth;
}

const int _mateScore = 100000;

/// Parses an `info ...` line. Returns null for lines without a score and a
/// move (such as `info string ...`) and for partial results (`lowerbound` /
/// `upperbound`), which are not real evaluations.
UciInfo? parseInfo(String line) {
  if (!line.startsWith('info ')) return null;
  final t = line.split(RegExp(r'\s+'));
  if (t.contains('lowerbound') || t.contains('upperbound')) return null;
  var multiPv = 1;
  int? score;
  String? move;
  var pv = <String>[];
  var depth = 0;
  for (var i = 0; i < t.length; i++) {
    switch (t[i]) {
      case 'multipv' when i + 1 < t.length:
        multiPv = int.tryParse(t[i + 1]) ?? 1;
      case 'score' when i + 2 < t.length:
        final value = int.tryParse(t[i + 2]);
        if (value != null) {
          if (t[i + 1] == 'cp') {
            score = value;
          } else if (t[i + 1] == 'mate') {
            score = value > 0 ? _mateScore - value : -_mateScore - value;
          }
        }
      case 'depth' when i + 1 < t.length:
        depth = int.tryParse(t[i + 1]) ?? 0;
      case 'pv' when i + 1 < t.length:
        pv = t.sublist(i + 1);
        move = t[i + 1];
    }
    if (move != null) break; // the pv runs to the end of the line
  }
  if (score == null || move == null) return null;
  return UciInfo(
      multiPv: multiPv, scoreCp: score, firstMove: move, pv: pv, depth: depth);
}

/// The move from a `bestmove e2e4 ponder e7e5` line, or null when there is no
/// move (`bestmove (none)`) or the line is not a bestmove line.
String? parseBestMove(String line) {
  if (!line.startsWith('bestmove')) return null;
  final t = line.split(RegExp(r'\s+'));
  if (t.length < 2 || t[1] == '(none)' || t[1] == '0000') return null;
  return t[1];
}

