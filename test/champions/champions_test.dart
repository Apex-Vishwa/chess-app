import 'package:flutter_test/flutter_test.dart';
import 'package:chess_app/champions/champions.dart';

void main() {
  test('every game replays legally from the start', () {
    for (final c in champions) {
      for (final g in c.games) {
        final r = g.replay();
        expect(r.moves.length, g.san.length, reason: g.id);
        expect(r.moves, isNotEmpty);
      }
    }
  });

  test('full games end the way the result says', () {
    for (final c in champions) {
      for (final g in c.games) {
        final end = g.replay().positions.last;
        if (g.excerpt) continue;
        if (g.moves.endsWith('#')) expect(end.isCheckmate, isTrue, reason: g.id);
      }
    }
  });

  test('key moments are moves of the champion, with notes in range', () {
    for (final c in champions) {
      for (final g in c.games) {
        final r = g.replay();
        final seen = <int>{};
        for (final m in g.moments) {
          expect(seen.add(m.ply), isTrue, reason: '${g.id} repeats ply ${m.ply}');
          expect(m.ply, lessThan(r.moves.length), reason: g.id);
          expect(r.positions[m.ply].turn, g.championSide, reason: '${g.id} ply ${m.ply}');
          expect(m.why.length, greaterThan(40));
        }
        for (final ply in g.notes.keys) {
          expect(ply, lessThan(r.moves.length), reason: g.id);
        }
        expect(g.moments.length, greaterThanOrEqualTo(3), reason: g.id);
      }
    }
  });

  test('ids are unique and lookups work', () {
    final ids = [for (final c in champions) for (final g in c.games) g.id];
    expect(ids.toSet().length, ids.length);
    expect(gameById('morphy-opera')!.champion, 'morphy');
    expect(championById('fischer')!.games.length, 2);
    expect(allMoments.length, greaterThan(15));
  });

  test('the sacrifices are what the notes say', () {
    final g = gameById('kasparov-topalov')!;
    final r = g.replay();
    final (_, san) = r.positions[46].makeSan(r.moves[46]);
    expect(san, 'Rxd4');
    final (_, san2) = gameById('anderssen-immortal')!.replay().let((r) => r.positions[44].makeSan(r.moves[44]));
    expect(san2, 'Be7#');
  });
}

extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}