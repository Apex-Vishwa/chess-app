import 'dart:convert';

import 'package:dartchess/dartchess.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../review/review_models.dart';
import 'puzzle.dart';

/// Positions where the player went wrong in their own games. They come back
/// later as puzzles: find the move that should have been played.
class MistakeStore {
  MistakeStore();

  static final MistakeStore instance = MistakeStore();

  static const _key = 'mistake_puzzles';
  static const maxKept = 200;

  final List<Puzzle> _items = [];
  final Set<String> _done = {};

  /// Stored puzzles, newest first.
  List<Puzzle> get items => List.unmodifiable(_items);
  int get count => _items.length;
  int get unsolvedCount => _items.where((p) => !_done.contains(p.id)).length;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    _items.clear();
    _done.clear();
    if (raw == null) return;
    try {
      for (final e in jsonDecode(raw) as List) {
        final m = e as Map<String, dynamic>;
        final p = Puzzle(
          id: m['id'] as String,
          fen: m['fen'] as String,
          moves: [m['best'] as String],
          autoFirst: false,
          alternatives: {for (final a in (m['alt'] as List? ?? const [])) a as String},
          note: m['note'] as String?,
          themes: const ['mine'],
        );
        _items.add(p);
        if (m['done'] == true) _done.add(p.id);
      }
    } catch (_) {
      _items.clear();
      _done.clear();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode([
        for (final p in _items)
          {
            'id': p.id,
            'fen': p.fen,
            'best': p.moves.first,
            if (p.alternatives.isNotEmpty) 'alt': p.alternatives.toList(),
            if (p.note != null) 'note': p.note,
            if (_done.contains(p.id)) 'done': true,
          }
      ]),
    );
  }

  bool isSolved(String id) => _done.contains(id);

  /// The next one not solved yet, oldest first, or null.
  Puzzle? next({Set<String> skip = const {}}) {
    for (final p in _items.reversed) {
      if (!_done.contains(p.id) && !skip.contains(p.id)) return p;
    }
    return null;
  }

  Future<void> markSolved(String id) async {
    _done.add(id);
    await _save();
  }

  /// Keeps the positions where the human's move was a mistake. [positions] are
  /// the positions before each move of the game. Returns how many were new.
  Future<int> addFromReview({
    required List<MoveReview> moves,
    required List<Position> positions,
    required Side human,
  }) async {
    var added = 0;
    for (final m in moves) {
      if (m.side != human || m.label != MoveLabel.mistake) continue;
      if (m.ply >= positions.length || m.top.isEmpty) continue;
      final before = positions[m.ply];
      final fen = before.fen;
      if (_items.any((p) => p.fen == fen)) continue;
      final best = m.top.first;
      final alt = {
        for (final s in m.top.skip(1))
          if (s.scoreCp >= best.scoreCp - 30) s.uci
      };
      _items.insert(
        0,
        Puzzle(
          id: 'm${fen.hashCode.toRadixString(36)}',
          fen: fen,
          moves: [best.uci],
          autoFirst: false,
          alternatives: alt,
          themes: const ['mine'],
          note: 'The best move was ${best.san}. ${m.reason}',
        ),
      );
      added++;
    }
    while (_items.length > maxKept) {
      _items.removeLast();
    }
    if (added > 0) await _save();
    return added;
  }
}
