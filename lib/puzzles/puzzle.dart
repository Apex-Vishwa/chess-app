import 'package:dartchess/dartchess.dart';

/// A puzzle theme with the words shown to the player.
class PuzzleTheme {
  const PuzzleTheme(this.id, this.title, this.blurb);
  final String id;
  final String title;
  final String blurb;
}

/// The themes in the library, in the order they are offered.
const puzzleThemes = [
  PuzzleTheme('mateIn1', 'Checkmate in one', 'Find the move that ends the game'),
  PuzzleTheme('mateIn2', 'Checkmate in two', 'A forcing move, then the mate'),
  PuzzleTheme('mateIn3', 'Checkmate in three', 'Look a little further ahead'),
  PuzzleTheme('fork', 'Forks', 'One piece attacks two at once'),
  PuzzleTheme('pin', 'Pins', 'A piece that cannot move without a loss'),
  PuzzleTheme('skewer', 'Skewers', 'Attack the big piece, win what is behind'),
  PuzzleTheme('discoveredAttack', 'Discovered attacks', 'Move one piece, unleash another'),
  PuzzleTheme('backRankMate', 'Back rank', 'The king trapped behind its own pawns'),
  PuzzleTheme('hangingPiece', 'Free pieces', 'Spot what is left undefended'),
  PuzzleTheme('trappedPiece', 'Trapped pieces', 'A piece with nowhere safe to go'),
  PuzzleTheme('deflection', 'Deflection', 'Lure a defender away'),
  PuzzleTheme('advancedPawn', 'Pawns about to promote', 'Push through to a new queen'),
  PuzzleTheme('endgame', 'Endgames', 'Fewer pieces, sharper technique'),
];

PuzzleTheme? themeById(String id) {
  for (final t in puzzleThemes) {
    if (t.id == id) return t;
  }
  return null;
}

/// One puzzle: a starting position and the moves of the solution.
///
/// Library puzzles use the Lichess layout: [fen] is the position before the
/// opponent's last move, [moves] starts with that move and then alternates
/// between the solver and the opponent. Puzzles made from your own mistakes
/// start with the solver to move ([autoFirst] is false).
class Puzzle {
  const Puzzle({
    required this.id,
    required this.fen,
    required this.moves,
    this.rating = 1500,
    this.themes = const [],
    this.autoFirst = true,
    this.alternatives = const {},
    this.note,
  });

  final String id;
  final String fen;
  final List<String> moves;

  /// Internal difficulty. Never shown on the beginner path.
  final int rating;
  final List<String> themes;

  /// The opponent's first move is played for you, to show how it arose.
  final bool autoFirst;

  /// Other first moves that are as good as `moves.first` (mistake puzzles).
  final Set<String> alternatives;

  /// A line of explanation shown once solved (mistake puzzles).
  final String? note;

  /// How many moves the solver has to find.
  int get solverMoves => (moves.length - (autoFirst ? 1 : 0) + 1) ~/ 2;

  /// A rough word for the difficulty.
  String get level => rating < 1100 ? 'Easy' : (rating < 1700 ? 'Medium' : 'Hard');

  /// Parses `id,fen,moves,rating,themes` (themes separated by `;`).
  static Puzzle? parse(String line) {
    final f = line.trim().split(',');
    if (f.length < 5) return null;
    final rating = int.tryParse(f[3]);
    if (rating == null) return null;
    return Puzzle(
      id: f[0],
      fen: f[1],
      moves: f[2].split(' '),
      rating: rating,
      themes: f[4].isEmpty ? const [] : f[4].split(';'),
    );
  }

  /// Checks that every move is legal when played in order.
  bool get isValid {
    try {
      Position p = Chess.fromSetup(Setup.parseFen(fen));
      for (final uci in moves) {
        final m = Move.parse(uci);
        if (m == null) return false;
        final n = p.normalizeMove(m);
        if (!p.isLegal(n)) return false;
        p = p.play(n);
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
