import 'package:dartchess/dartchess.dart';

import 'exercise.dart';
import 'lessons_stage3.dart';
import 'lessons_stage4.dart';

/// What a lesson screen does after the teaching card.
enum LessonKind {
  /// Practice exercises on the board.
  practice,

  /// A relaxed game against a friendly bot that explains its moves.
  firstGame,

  /// A famous game replayed with notes and guess-the-move.
  champion,
}

/// One short lesson: a few plain sentences, then practice on the real board.
class Lesson {
  const Lesson({
    required this.id,
    required this.stage,
    required this.title,
    required this.blurb,
    this.teach = const [],
    this.demoFen,
    this.demoMovesOf,
    this.demoArrows = const [],
    this.exercises = const [],
    this.miniGame = false,
    this.kind = LessonKind.practice,
    this.puzzleTheme,
    this.gameId,
  });

  /// Stable id used to save progress. Never change one once released.
  final String id;
  final int stage;
  final String title;

  /// A few words shown on the learning map.
  final String blurb;

  /// Short paragraphs shown before the practice.
  final List<String> teach;

  /// Position (full FEN, or pieces only) shown while teaching.
  final String? demoFen;

  /// A square on the demo board whose moves are shown as dots.
  final String? demoMovesOf;

  /// Arrows on the demo board, as `e2e4` strings.
  final List<String> demoArrows;

  final List<Exercise> exercises;

  /// One-piece star-collecting challenge, also offered as a warm-up.
  final bool miniGame;
  final LessonKind kind;

  /// Puzzle theme offered at the end of the lesson, if any.
  final String? puzzleTheme;

  /// The champion game of a [LessonKind.champion] lesson.
  final String? gameId;
}

class Stage {
  const Stage(this.number, this.title, this.blurb);
  final int number;
  final String title;
  final String blurb;
}

const stages = [
  Stage(1, 'Never played', 'The board, how every piece moves, and the special rules.'),
  Stage(2, 'First games', 'What pieces are worth, safe trades, first checkmates and a first game.'),
  Stage(3, 'Pro moves', 'Forks, pins, skewers, discovered attacks, key openings, pawn endgames and planning.'),
  Stage(4, 'Like a world champion', 'Famous games, how the great players thought, and guessing their moves.'),
];

const _standardStart = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

final List<Lesson> allLessons = [
  // ------------------------------------------------------------------ stage 1
  Lesson(
    id: 's1-board',
    stage: 1,
    title: 'The board',
    blurb: 'Learn the names of the squares',
    teach: const [
      'A chess board has 64 squares, eight rows of eight, in two colours.',
      'Every square has a name. The letters a to h run along the bottom. The numbers 1 to 8 run up the side. The square where the letter e meets the number 4 is called e4.',
      'White starts at the bottom and moves first.',
    ],
    demoFen: _standardStart,
    exercises: [
      TapExercise('Tap the square e4.', targets: ['e4', 'a1', 'd5', 'h8']),
      TapExercise('Tap the square c6.', targets: ['c6', 'g2', 'f7']),
    ],
  ),
  Lesson(
    id: 's1-rook',
    stage: 1,
    title: 'The rook',
    blurb: 'Straight lines, as far as you like',
    miniGame: true,
    teach: const [
      'The rook moves in straight lines: forwards, backwards and sideways, as many squares as it likes.',
      'It cannot jump over other pieces. It can take an enemy piece by landing on its square.',
    ],
    demoFen: '8/8/8/8/3R4/8/8/8',
    demoMovesOf: 'd4',
    exercises: [
      CollectExercise('Move the rook to the star.', boardFen: '8/8/8/8/8/8/8/R7', stars: ['a6']),
      CollectExercise('Collect all three stars.', boardFen: '8/8/8/8/8/8/8/R7', stars: ['a5', 'e5', 'e1']),
      CollectExercise('Your own pawn is in the way. Find a path to both stars.',
          boardFen: '8/8/8/8/8/8/P7/R7', stars: ['h1', 'h5']),
    ],
  ),
  Lesson(
    id: 's1-bishop',
    stage: 1,
    title: 'The bishop',
    blurb: 'Diagonals, always on one colour',
    miniGame: true,
    teach: const [
      'The bishop moves along diagonals, as far as it likes.',
      'A bishop always stays on the same colour of square it started on. That is why each side has two bishops: one for each colour.',
    ],
    demoFen: '8/8/8/8/3B4/8/8/8',
    demoMovesOf: 'd4',
    exercises: [
      CollectExercise('Move the bishop to the star.', boardFen: '8/8/8/8/8/8/8/2B5', stars: ['f4']),
      CollectExercise('Collect both stars.', boardFen: '8/8/8/8/8/8/8/2B5', stars: ['e3', 'h6']),
      CollectExercise('Two diagonals make an L. Collect both stars.',
          boardFen: '8/8/8/8/8/8/8/5B2', stars: ['b5', 'e8']),
    ],
  ),
  Lesson(
    id: 's1-queen',
    stage: 1,
    title: 'The queen',
    blurb: 'The strongest piece',
    miniGame: true,
    teach: const [
      'The queen is the strongest piece. She moves like a rook and a bishop together: in straight lines and along diagonals, as far as she likes.',
    ],
    demoFen: '8/8/8/8/3Q4/8/8/8',
    demoMovesOf: 'd4',
    exercises: [
      CollectExercise('Move the queen to the star.', boardFen: '8/8/8/8/8/8/8/3Q4', stars: ['d8']),
      CollectExercise('Collect all three stars.', boardFen: '8/8/8/8/8/8/8/3Q4', stars: ['h5', 'h1', 'a8']),
    ],
  ),
  Lesson(
    id: 's1-knight',
    stage: 1,
    title: 'The knight',
    blurb: 'The jumper',
    miniGame: true,
    teach: const [
      'The knight moves in an L shape: two squares in one direction and then one square to the side.',
      'It is the only piece that can jump over other pieces.',
    ],
    demoFen: '8/8/8/8/3N4/8/8/8',
    demoMovesOf: 'd4',
    exercises: [
      CollectExercise('Move the knight to the star.', boardFen: '8/8/8/8/8/8/8/1N6', stars: ['c3']),
      CollectExercise('Hop to all three stars.', boardFen: '8/8/8/8/8/8/8/1N6', stars: ['d2', 'f3', 'e5']),
      CollectExercise('Knights jump over pieces. Collect both stars.',
          boardFen: '8/8/8/8/8/8/5PPP/5BNR', stars: ['f3', 'd4']),
    ],
  ),
  Lesson(
    id: 's1-king',
    stage: 1,
    title: 'The king',
    blurb: 'One step at a time',
    miniGame: true,
    teach: const [
      'The king moves one square in any direction.',
      'The king is the most important piece. If it is trapped, the game is lost. You will see how soon.',
    ],
    demoFen: '8/8/8/8/3K4/8/8/8',
    demoMovesOf: 'd4',
    exercises: [
      CollectExercise('Move the king to the star.', boardFen: '8/8/8/8/8/8/8/4K3', stars: ['e2']),
      CollectExercise('Walk the king to all three stars.', boardFen: '8/8/8/8/8/8/8/4K3', stars: ['d2', 'c3', 'c4']),
    ],
  ),
  Lesson(
    id: 's1-pawn',
    stage: 1,
    title: 'The pawn',
    blurb: 'Forward, and capture sideways',
    miniGame: true,
    teach: const [
      'Pawns move forward one square. On their first move they may go two squares.',
      'A pawn cannot move backwards. It takes pieces differently from how it moves: one square diagonally forward.',
    ],
    demoFen: '8/8/8/3p4/4P3/8/8/8',
    demoMovesOf: 'e4',
    exercises: [
      CollectExercise('A pawn may go two squares on its first move.',
          boardFen: '8/8/8/8/8/8/3P4/8', stars: ['d4']),
      CollectExercise('Now one square at a time.', boardFen: '8/8/8/8/3P4/8/8/8', stars: ['d5', 'd6']),
      CollectExercise('Pawns capture diagonally. Take both black pawns.',
          boardFen: '8/8/4p3/3p4/4P3/8/8/8', stars: ['d5', 'e6']),
    ],
  ),
  Lesson(
    id: 's1-check',
    stage: 1,
    title: 'Check',
    blurb: 'When the king is attacked',
    teach: const [
      'When a piece attacks the enemy king, it is called check. A player in check must deal with it right away.',
      'There are three ways out: move the king to a safe square, block the attack with another piece, or capture the piece that gives check.',
    ],
    demoFen: 'k3r3/8/8/1B6/8/8/8/4K3 w - - 0 1',
    demoArrows: ['e8e1'],
    exercises: [
      RulesExercise(
        'Your king is in check from the rook. Capture the rook!',
        fen: 'k3r3/8/8/1B6/8/8/8/4K3 w - - 0 1',
        goal: RulesGoal.oneOf({'b5e8'},
            wrongDefault: 'That also gets out of check, but this time capture the piece that is attacking you.',
            success: 'Yes! The bishop took the attacker, so the check is gone.'),
      ),
      RulesExercise(
        'You are in check. Move the king to a safe square.',
        fen: 'k3r3/8/8/8/8/8/8/4K3 w - - 0 1',
        goal: RulesGoal.matching((b, m, a) => m is NormalMove && m.from == Square.fromName('e1'),
            success: 'Right. The king stepped off the rook\'s line.'),
      ),
      RulesExercise(
        'You are in check. Block it with your rook.',
        fen: '4r2k/8/8/8/R7/8/8/4K3 w - - 0 1',
        goal: RulesGoal.oneOf({'a4e4'},
            wrongDefault: 'That works too, but this time put your rook between the rook and the king.',
            success: 'Blocked! Your rook now stands between them.'),
      ),
    ],
  ),
  Lesson(
    id: 's1-mate',
    stage: 1,
    title: 'Checkmate',
    blurb: 'Check with no escape',
    teach: const [
      'If a king is in check and cannot get out of it, that is checkmate. The game is over and the player who gave checkmate wins.',
      'To give checkmate, make a check where the king cannot move away, nothing can block, and nothing can capture the attacker.',
    ],
    demoFen: '6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1',
    demoArrows: ['a1a8'],
    exercises: [
      RulesExercise(
        'Give checkmate in one move.',
        fen: '6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1',
        goal: RulesGoal.matching((b, m, a) => a.isCheckmate,
            wrongDefault: 'Not checkmate. Look for a check that the king cannot escape.',
            success: 'Checkmate! The king\'s own pawns block its escape.'),
        hintLast: 'The rook goes to the back row.',
      ),
      RulesExercise(
        'Checkmate in one move. Your king helps your queen.',
        fen: '7k/5K2/8/8/8/8/Q7/8 w - - 0 1',
        goal: RulesGoal.matching((b, m, a) => a.isCheckmate,
            wrongDefault: 'Not checkmate. The king can still escape. Try another move.',
            success: 'Checkmate! Your king guards the squares the queen cannot reach.'),
      ),
      RulesExercise(
        'Checkmate in one move.',
        fen: '7k/8/6K1/8/8/8/8/R7 w - - 0 1',
        goal: RulesGoal.matching((b, m, a) => a.isCheckmate,
            wrongDefault: 'Not checkmate yet. Where can the black king go?',
            success: 'Checkmate! Rook and king working together.'),
      ),
    ],
  ),
  Lesson(
    id: 's1-castling',
    stage: 1,
    title: 'Castling',
    blurb: 'Tuck the king away',
    teach: const [
      'Castling is a special move that moves two pieces at once: the king and a rook. It tucks the king into safety and brings the rook into play.',
      'The king moves two squares towards a rook, and that rook jumps to the other side of the king.',
      'You can only castle if neither piece has moved before, nothing stands between them, the king is not in check, and the king does not pass through an attacked square.',
    ],
    demoFen: 'r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1',
    demoArrows: ['e1g1'],
    exercises: [
      RulesExercise(
        'Castle on the short side (towards the h-file).',
        fen: 'r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1',
        goal: RulesGoal.oneOf({'e1h1'},
            wrongDefault: 'Move the king two squares to the right to castle on the short side.',
            success: 'Castled! The king is tucked away and the rook is ready.'),
        hintLast: 'Move the king two squares to the right.',
      ),
      RulesExercise(
        'Now castle on the long side (towards the a-file).',
        fen: 'r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1',
        goal: RulesGoal.oneOf({'e1a1'},
            wrongDefault: 'Move the king two squares to the left to castle on the long side.',
            success: 'Long castling done. The king goes two squares, the rook jumps over it.'),
        hintLast: 'Move the king two squares to the left.',
      ),
    ],
  ),
  Lesson(
    id: 's1-enpassant',
    stage: 1,
    title: 'En passant',
    blurb: 'The pawn\'s secret capture',
    teach: const [
      'A pawn can move two squares on its first move. If it lands right next to an enemy pawn, that pawn may capture it as if it had moved only one square.',
      'This must be done on the very next move, or the chance is gone. It is called en passant, which means "in passing".',
    ],
    demoFen: '4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1',
    demoArrows: ['e5d6'],
    exercises: [
      RulesExercise(
        'Black just moved a pawn two squares to d5. Capture it en passant.',
        fen: '4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1',
        goal: RulesGoal.oneOf({'e5d6'},
            wrongDefault: 'Take the d5 pawn as if it had moved one square: move your pawn to d6.',
            success: 'En passant! Your pawn landed on d6 and the d5 pawn is gone.'),
      ),
      RulesExercise(
        'White just moved a pawn two squares to e4. You play Black. Capture en passant.',
        fen: '4k3/8/8/8/3pP3/8/8/4K3 b - e3 0 1',
        goal: RulesGoal.oneOf({'d4e3'},
            wrongDefault: 'Take the e4 pawn as if it had moved one square: move your pawn to e3.',
            success: 'En passant again! Now from Black\'s side.'),
      ),
    ],
  ),
  Lesson(
    id: 's1-promotion',
    stage: 1,
    title: 'Promotion',
    blurb: 'A pawn becomes a queen',
    teach: const [
      'When a pawn reaches the far end of the board, it must turn into another piece: a queen, rook, bishop or knight.',
      'Most of the time the queen is the best choice, because she is the strongest.',
    ],
    demoFen: '8/4P1k1/8/8/8/8/8/4K3 w - - 0 1',
    demoArrows: ['e7e8'],
    exercises: [
      RulesExercise(
        'Push the pawn to the last row and promote it.',
        fen: '8/4P1k1/8/8/8/8/8/4K3 w - - 0 1',
        goal: RulesGoal.matching((b, m, a) => m is NormalMove && m.promotion != null,
            wrongDefault: 'Move the pawn forward to the last row.',
            success: 'Promoted! A pawn that travelled all the way can become anything.'),
        hintLast: 'Move the pawn to the last row, then pick a piece.',
      ),
      RulesExercise(
        'A pawn can take and promote at the same time. Do it!',
        fen: '3r2k1/4P3/8/8/8/8/8/4K3 w - - 0 1',
        goal: RulesGoal.matching((b, m, a) => m is NormalMove && m.promotion != null,
            wrongDefault: 'Promote the pawn: it can capture the rook on d8 or step to e8.',
            success: 'Promoted! Taking the rook while promoting is a strong idea.'),
      ),
    ],
  ),
  Lesson(
    id: 's1-draws',
    stage: 1,
    title: 'Draws',
    blurb: 'When nobody wins',
    teach: const [
      'A game can end in a draw. That is not a loss: it is a shared result.',
      'Stalemate: the player to move is not in check but has no legal move. It is a draw, even if that player has far fewer pieces.',
      'Other draws: not enough pieces left to give checkmate, the same position three times, fifty moves with no capture and no pawn move, or both players agree.',
      'When you are winning, check that your move does not accidentally stalemate your opponent.',
    ],
    demoFen: 'k7/8/1K6/8/8/8/8/2Q5 w - - 0 1',
    demoArrows: ['c1c7'],
    exercises: [
      RulesExercise(
        'You are winning. Give checkmate, and do not stalemate!',
        fen: 'k7/8/1K6/8/8/8/8/2Q5 w - - 0 1',
        goal: RulesGoal.matching((b, m, a) => a.isCheckmate,
            wrongMessage: (b, m, a) => a.isStalemate
                ? 'That is stalemate! Black has no move but is not in check, so it is a draw. Try again.'
                : 'Not checkmate yet. Try again.',
            success: 'Checkmate, and no stalemate. Careful play wins the game.'),
        hintLast: 'The queen gives check on the back row.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ stage 2
  Lesson(
    id: 's2-values',
    stage: 2,
    title: 'What pieces are worth',
    blurb: 'Pawn 1, knight 3, bishop 3, rook 5, queen 9',
    teach: const [
      'Not every piece is worth the same. Players count them in points: a pawn is 1, a knight or a bishop is 3, a rook is 5, and a queen is 9. The king cannot be traded, so it has no price.',
      'When you can take something, ask: what am I winning, and what might I lose?',
    ],
    demoFen: '4k3/8/8/1p1r4/8/2N5/8/4K3 w - - 0 1',
    demoArrows: ['c3d5'],
    exercises: [
      RulesExercise(
        'Your knight can take a pawn or a rook. Take the more valuable piece.',
        fen: '4k3/8/8/1p1r4/8/2N5/8/4K3 w - - 0 1',
        goal: RulesGoal.oneOf({'c3d5'},
            wrong: {'c3b5': 'The pawn is worth 1 point. The rook is worth 5. Take the rook!'},
            wrongDefault: 'Look for the capture that wins the most points.',
            success: 'A rook is worth 5 points. Great choice!'),
      ),
      RulesExercise(
        'Your bishop can take a queen or a knight. Which is worth more?',
        fen: '4k3/8/4q3/8/6B1/8/4n3/4K3 w - - 0 1',
        goal: RulesGoal.oneOf({'g4e6'},
            wrong: {'g4e2': 'The knight is worth 3. The queen is worth 9. Take the queen!'},
            wrongDefault: 'Look for the capture that wins the most points.',
            success: 'You won the queen: 9 points!'),
      ),
    ],
  ),
  Lesson(
    id: 's2-trades',
    stage: 2,
    title: 'Safe trades',
    blurb: 'Take only when it is a good deal',
    teach: const [
      'A piece is protected when a friendly piece could take back after a capture. Taking a protected piece with a more valuable one loses points.',
      'Before you take, count: what do you win, and what can they take back?',
      'Trading a smaller piece for a bigger piece is always a good deal, even if they take back.',
    ],
    demoFen: '6k1/8/8/1p5p/p7/8/8/3QK3 w - - 0 1',
    demoArrows: ['d1h5'],
    exercises: [
      RulesExercise(
        'Two pawns can be taken by your queen. One is protected. Take the safe one.',
        fen: '6k1/8/8/1p5p/p7/8/8/3QK3 w - - 0 1',
        goal: RulesGoal.oneOf({'d1h5'},
            wrong: {'d1a4': 'The pawn on a4 is protected by the b5 pawn. You would lose your queen (9) for a pawn (1).'},
            wrongDefault: 'Take the pawn that nobody protects.',
            success: 'Safe! Nothing can take your queen on h5.'),
      ),
      RulesExercise(
        'Their knight is protected by the queen. Is taking it still a good trade?',
        fen: '3qk3/8/8/3n4/4P3/8/8/4K3 w - - 0 1',
        goal: RulesGoal.oneOf({'e4d5'},
            wrongDefault: 'A pawn (1) for a knight (3) is a good trade. Take the knight with your pawn.',
            success: 'Yes! Even if the queen takes back, you gave 1 point and won 3.'),
      ),
    ],
  ),
  Lesson(
    id: 's2-queen-mate',
    stage: 2,
    title: 'Checkmate with the queen',
    blurb: 'Queen and king against a lone king',
    teach: const [
      'With a queen and a king you can always checkmate a lone king. Use the queen to shrink the space the enemy king has, and bring your own king closer to help.',
      'Keep the queen a knight\'s jump away from the enemy king, so it cannot take her.',
      'Watch out for stalemate: always leave the enemy king one square to move to, until the last move.',
    ],
    exercises: [
      RulesExercise(
        'Checkmate in one move.',
        fen: '7k/8/5K2/8/8/8/8/6Q1 w - - 0 1',
        goal: RulesGoal.mateWithin(1, success: 'Checkmate! The king protects the queen.'),
        opponent: kingRunner,
      ),
      RulesExercise(
        'Checkmate within three moves. The black king will run.',
        fen: 'k7/8/2K5/8/8/8/7Q/8 w - - 0 1',
        goal: RulesGoal.mateWithin(3, success: 'Checkmate! Queen and king together.'),
        opponent: kingRunner,
      ),
    ],
  ),
  Lesson(
    id: 's2-rook-mate',
    stage: 2,
    title: 'Checkmate with the rook',
    blurb: 'The ladder',
    teach: const [
      'A rook and a king can also checkmate a lone king, but you need your king to help.',
      'The idea: push the enemy king to the edge of the board, then give check on the edge row while your king guards the squares next to it.',
    ],
    exercises: [
      RulesExercise(
        'Checkmate in one move.',
        fen: 'k7/8/1K6/8/8/8/8/7R w - - 0 1',
        goal: RulesGoal.mateWithin(1, success: 'Checkmate! The rook on the back row, the king guarding the rest.'),
        opponent: kingRunner,
      ),
      RulesExercise(
        'Checkmate within two moves. The black king will run.',
        fen: '3k4/7R/8/8/8/8/8/R3K3 w - - 0 1',
        goal: RulesGoal.mateWithin(2, success: 'Checkmate! Two rooks make a ladder that no king can climb.'),
        opponent: kingRunner,
      ),
    ],
  ),
  Lesson(
    id: 's2-opening',
    stage: 2,
    title: 'How to start a game',
    blurb: 'Three simple rules for the first moves',
    teach: const [
      'Rule 1: take the centre. Move a pawn in the middle two squares (e4 or d4). Pieces in the centre can reach more of the board.',
      'Rule 2: bring out your knights and bishops. Pieces on their starting squares do nothing.',
      'Rule 3: castle early to protect your king. And keep your queen at home for now, so the other side cannot chase her with developing moves.',
    ],
    demoFen: _standardStart,
    demoArrows: ['e2e4', 'g1f3'],
    exercises: [
      RulesExercise(
        'Take the centre with a pawn.',
        fen: _standardStart,
        goal: RulesGoal.oneOf({'e2e4', 'd2d4'},
            wrongDefault: 'Good move, but try the first rule: push the e-pawn or the d-pawn two squares.',
            success: 'A pawn in the centre gives your pieces room.'),
        hintLast: 'Push your e-pawn or d-pawn two squares.',
      ),
      RulesExercise(
        'Black answered. Now bring out a knight or a bishop.',
        fen: 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2',
        goal: RulesGoal.oneOf({'g1f3', 'b1c3', 'f1c4', 'f1b5'},
            wrong: {
              'd1h5': 'The queen is strong, but if she comes out early the other side can chase her with developing moves. Bring out a knight or a bishop first.',
            },
            wrongDefault: 'Bring out a knight or a bishop. They do nothing on their starting squares.',
            success: 'Developed! That piece now eyes the centre.'),
        hintLast: 'Develop a knight or a bishop.',
      ),
      RulesExercise(
        'Your pieces are out. Make your king safe.',
        fen: 'r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 0 5',
        goal: RulesGoal.oneOf({'e1h1'},
            wrongDefault: 'Your king is still in the middle. Castle: move the king two squares towards the h-rook.',
            success: 'Castled! The king is safe and the rook is ready to join in.'),
        hintLast: 'Move the king two squares to the right.',
      ),
    ],
  ),
  const Lesson(
    id: 's2-first-game',
    stage: 2,
    title: 'Your first game',
    blurb: 'A friendly bot that explains its moves',
    kind: LessonKind.firstGame,
    teach: [
      'Time to play a whole game. This bot is friendly and plays gently. After each of its moves it tells you in a few words why it played it.',
      'There is no rating and nothing to lose. You can take back a move any time.',
    ],
  ),
  ...stage3Lessons,
  ...stage4Lessons,
];

Lesson? lessonById(String id) {
  for (final l in allLessons) {
    if (l.id == id) return l;
  }
  return null;
}

List<Lesson> lessonsOfStage(int stage) => [
      for (final l in allLessons)
        if (l.stage == stage) l,
    ];

/// Lessons that are one-piece star-collecting mini-games.
List<Lesson> get miniGames => [
      for (final l in allLessons)
        if (l.miniGame) l,
    ];
