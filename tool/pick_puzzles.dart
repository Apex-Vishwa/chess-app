// Picks a few thousand puzzles from the Lichess open puzzle database (CC0).
//
//   dart run tool/pick_puzzles.dart <lichess_db_puzzle.csv> assets/puzzles/puzzles.csv
//
// Keeps popular, well-rated puzzles and spreads them evenly over themes and
// difficulty, so the app stays small (a few hundred KB) and every theme has
// puzzles from easy to hard.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:chess_app/puzzles/puzzle.dart';

const perBand = 40;
const bands = [0, 800, 1100, 1400, 1700, 2000, 4000];

// A puzzle is filed under the first of these it has.
const priority = [
  'mateIn1',
  'mateIn2',
  'mateIn3',
  'backRankMate',
  'fork',
  'pin',
  'skewer',
  'discoveredAttack',
  'trappedPiece',
  'deflection',
  'hangingPiece',
  'advancedPawn',
  'endgame',
];

int bandOf(int rating) {
  for (var i = 0; i < bands.length - 1; i++) {
    if (rating < bands[i + 1]) return i;
  }
  return bands.length - 2;
}

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('usage: dart run tool/pick_puzzles.dart <input.csv> <output.csv>');
    exit(64);
  }
  final random = Random(42);
  final known = priority.toSet();
  // theme -> band -> reservoir
  final kept = <String, List<List<String>>>{
    for (final t in priority) t: [for (var i = 0; i < bands.length - 1; i++) <String>[]],
  };
  final seen = <String, List<int>>{
    for (final t in priority) t: List.filled(bands.length - 1, 0),
  };

  var lines = 0;
  final lineStream = File(args[0]).openRead().transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in lineStream) {
    if (lines++ == 0) continue; // header
    final f = line.split(',');
    if (f.length < 8) continue;
    final rating = int.tryParse(f[3]);
    final deviation = int.tryParse(f[4]);
    final popularity = int.tryParse(f[5]);
    final plays = int.tryParse(f[6]);
    if (rating == null || deviation == null || popularity == null || plays == null) continue;
    if (popularity < 90 || plays < 300 || deviation > 90 || rating < 400 || rating > 2600) continue;
    final moves = f[2].split(' ');
    if (moves.length > 8 || moves.length < 2) continue;
    final themes = f[7].split(' ');
    String? primary;
    for (final t in priority) {
      if (themes.contains(t)) {
        primary = t;
        break;
      }
    }
    if (primary == null) continue;
    final band = bandOf(rating);
    final out = '${f[0]},${f[1]},${f[2]},$rating,${themes.where(known.contains).join(';')}';
    final n = ++seen[primary]![band];
    final pool = kept[primary]![band];
    if (pool.length < perBand) {
      pool.add(out);
    } else {
      final j = random.nextInt(n);
      if (j < perBand) pool[j] = out;
    }
  }

  var written = 0;
  var rejected = 0;
  final sink = StringBuffer('# id,fen,moves,rating,themes. From the Lichess open puzzle database (CC0).\n');
  for (final t in priority) {
    for (final pool in kept[t]!) {
      pool.shuffle(random);
      for (final row in pool) {
        final p = Puzzle.parse(row);
        if (p == null || !p.isValid) {
          rejected++;
          continue;
        }
        sink.writeln(row);
        written++;
      }
    }
  }
  File(args[1]).writeAsStringSync(sink.toString());
  stdout.writeln('read ${lines - 1} rows, wrote $written puzzles, rejected $rejected');
  for (final t in priority) {
    stdout.writeln('$t: ${kept[t]!.map((b) => b.length).join(' ')}');
  }
}
