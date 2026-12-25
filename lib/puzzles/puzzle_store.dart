import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'puzzle.dart';
import 'puzzle_run.dart';

/// The puzzle library shipped inside the app, plus what the player has solved
/// and a hidden skill estimate used to pick puzzles of the right difficulty.
/// Ratings are never shown to the player.
class PuzzleStore {
  PuzzleStore({List<Puzzle>? puzzles, Random? random}) : _random = random ?? Random() {
    if (puzzles != null) {
      _puzzles = puzzles;
      _loaded = true;
    }
  }

  static final PuzzleStore instance = PuzzleStore();

  static const asset = 'assets/puzzles/puzzles.csv';
  static const _solvedKey = 'puzzle_solved';
  static const _skillKey = 'puzzle_skill';

  final Random _random;
  List<Puzzle> _puzzles = const [];
  bool _loaded = false;
  final Set<String> _solved = {};
  double _skill = 900;

  List<Puzzle> get puzzles => _puzzles;
  int get solvedCount => _solved.length;
  bool isSolved(String id) => _solved.contains(id);
  double get skill => _skill;

  Future<void> load() async {
    if (!_loaded) {
      final text = await rootBundle.loadString(asset);
      _puzzles = parse(text);
      _loaded = true;
    }
    final prefs = await SharedPreferences.getInstance();
    _solved
      ..clear()
      ..addAll(prefs.getStringList(_solvedKey) ?? const []);
    _skill = prefs.getDouble(_skillKey) ?? 900;
  }

  static List<Puzzle> parse(String text) {
    final out = <Puzzle>[];
    for (final line in const LineSplitter().convert(text)) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final p = Puzzle.parse(line);
      if (p != null) out.add(p);
    }
    return out;
  }

  /// How many puzzles there are for [theme] (all of them when null).
  int countFor(String? theme) =>
      theme == null ? _puzzles.length : _puzzles.where((p) => p.themes.contains(theme)).length;

  /// The next puzzle of [theme] that has not been solved, close to the player's
  /// level. Falls back to solved ones once everything has been solved.
  Puzzle? next({String? theme, Set<String> skip = const {}}) {
    final pool = [
      for (final p in _puzzles)
        if ((theme == null || p.themes.contains(theme)) && !skip.contains(p.id)) p
    ];
    if (pool.isEmpty) return null;
    final fresh = pool.where((p) => !_solved.contains(p.id)).toList();
    final from = fresh.isNotEmpty ? fresh : pool;
    from.sort((a, b) => (a.rating - _skill).abs().compareTo((b.rating - _skill).abs()));
    // Choose among the closest few so it does not feel the same every time.
    final top = from.take(min(8, from.length)).toList();
    return top[_random.nextInt(top.length)];
  }

  /// Records how a puzzle went and moves the hidden skill estimate.
  Future<void> record(Puzzle puzzle, PuzzleResult result) async {
    final score = switch (result) {
      PuzzleResult.clean => 1.0,
      PuzzleResult.helped => 0.5,
      PuzzleResult.failed => 0.0,
    };
    final expected = 1 / (1 + pow(10, (puzzle.rating - _skill) / 400));
    _skill = (_skill + 32 * (score - expected)).clamp(400, 2600).toDouble();
    if (result != PuzzleResult.failed) _solved.add(puzzle.id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_solvedKey, _solved.toList());
    await prefs.setDouble(_skillKey, _skill);
  }
}
