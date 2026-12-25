import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'lessons.dart';

/// Remembers the best stars (1 to 3) for each finished lesson, on the phone.
class ProgressStore {
  ProgressStore._();
  static final ProgressStore instance = ProgressStore._();

  static const _key = 'lesson_stars';

  Future<Map<String, int>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final e in decoded.entries)
          if (e.value is int) e.key as String: (e.value as int).clamp(1, 3),
      };
    } catch (_) {
      return {}; // never block learning on a storage problem
    }
  }

  /// Saves [stars] for [id] unless an earlier run already did better.
  Future<Map<String, int>> record(String id, int stars) async {
    final all = await load();
    final best = stars.clamp(1, 3);
    if ((all[id] ?? 0) < best) all[id] = best;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(all));
    } catch (_) {}
    return all;
  }
}

/// The first lesson, in map order, that has no stars yet. Null when all done.
Lesson? nextLesson(Map<String, int> progress) {
  for (final l in allLessons) {
    if (l.miniGame && l.exercises.isEmpty) continue;
    if (!progress.containsKey(l.id)) return l;
  }
  return null;
}
