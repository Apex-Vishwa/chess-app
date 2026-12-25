import 'package:dartchess/dartchess.dart';

import 'exercise.dart';
import 'lessons.dart';

/// Stage 3: the tactics that win games, a few key openings, pawn endgames and
/// how to choose a plan. Each lesson ends with a link to matching puzzles.
final List<Lesson> stage3Lessons = [
  Lesson(
    id: 's3-fork',
    stage: 3,
    title: 'Forks',
    blurb: 'One move, two targets',
    puzzleTheme: 'fork',
    teach: const [
      'A fork is a move where one piece attacks two or more things at once. The other side can only save one of them.',
      'Knights are the best forkers because they jump, but queens and pawns fork too. Look for squares where your piece would attack the king and something valuable.',
    ],
    demoFen: 'r3k3/8/8/3N4/8/8/8/4K3 w - - 0 1',
    demoArrows: ['d5c7'],
    exercises: [
      RulesExercise(
        'Find the knight move that attacks the king and the rook together.',
        fen: 'r3k3/8/8/3N4/8/8/8/4K3 w - - 0 1',
        goal: RulesGoal.oneOf({'d5c7'},
            wrongDefault: 'Look for a square from which the knight attacks both the king on e8 and the rook on a8.',
            success: 'Check and a fork! The king must move, and you take the rook next.'),
      ),
      RulesExercise(
        'A pawn can fork too. Push the pawn so it attacks two knights.',
        fen: '4k3/8/2n1n3/8/3P4/8/8/4K3 w - - 0 1',
        goal: RulesGoal.oneOf({'d4d5'},
            wrongDefault: 'Push the pawn one square. It will attack both knights.',
            success: 'Both knights are attacked and only one can run. A pawn is worth the least, so this is a bargain.'),
      ),
    ],
  ),
  Lesson(
    id: 's3-pin',
    stage: 3,
    title: 'Pins',
    blurb: 'A piece that cannot move',
    puzzleTheme: 'pin',
    teach: const [
      'A pin is an attack on a piece that has something more valuable behind it. If it moves, the piece behind is lost.',
      'If the piece behind is the king, the pinned piece is not allowed to move at all. If it is the queen, moving is legal, but it costs a lot.',
    ],
    demoFen: '4k3/8/2n5/8/8/8/8/4KB2 w - - 0 1',
    demoArrows: ['f1b5'],
    exercises: [
      RulesExercise(
        'Pin the knight to the king with your bishop.',
        fen: '4k3/8/2n5/8/8/8/8/4KB2 w - - 0 1',
        goal: RulesGoal.oneOf({'f1b5'},
            wrongDefault: 'The knight on c6 and the king on e8 share a diagonal with b5. Put your bishop there.',
            success: 'Pinned! The knight cannot move without exposing its king.'),
      ),
      RulesExercise(
        'Pin the knight to the queen behind it.',
        fen: '3q2k1/8/5n2/8/8/8/3B4/4K3 w - - 0 1',
        goal: RulesGoal.oneOf({'d2g5'},
            wrongDefault: 'Find the square that lines up bishop, knight and queen on one diagonal.',
            success: 'The knight is pinned to the queen. If it moves, your bishop takes the queen.'),
      ),
    ],
  ),
  Lesson(
    id: 's3-skewer',
    stage: 3,
    title: 'Skewers',
    blurb: 'Attack the big piece first',
    puzzleTheme: 'skewer',
    teach: const [
      'A skewer is a pin turned around. You attack a valuable piece, and when it steps aside, you take the piece that was hiding behind it.',
      'Look for two enemy pieces on one line, with the more valuable one in front.',
    ],
    demoFen: 'q2k4/8/8/8/8/8/8/4K2R w - - 0 1',
    demoArrows: ['h1h8'],
    exercises: [
      RulesExercise(
        'Check the king so that the queen behind it falls.',
        fen: 'q2k4/8/8/8/8/8/8/4K2R w - - 0 1',
        goal: RulesGoal.oneOf({'h1h8'},
            wrongDefault: 'The king and the queen are on the same row. Attack along that row.',
            success: 'Check! The king must move, and then you take the queen.'),
      ),
      RulesExercise(
        'Skewer the king and the rook on the fifth row.',
        fen: '8/8/8/1r2k3/8/8/8/4K2R w - - 0 1',
        goal: RulesGoal.oneOf({'h1h5'},
            wrongDefault: 'Bring your rook to the fifth row, on the side of the king.',
            success: 'The king has to move, and the rook behind it is yours.'),
      ),
    ],
  ),
  Lesson(
    id: 's3-discovered',
    stage: 3,
    title: 'Discovered attacks',
    blurb: 'Move one piece, unleash another',
    puzzleTheme: 'discoveredAttack',
    teach: const [
      'Sometimes one of your pieces stands in front of another. When the front piece moves away, the piece behind it suddenly attacks. That is a discovered attack.',
      'The front piece can do something useful on its way, like taking a piece. If the discovery gives check, the other side has no time to answer your threat.',
    ],
    demoFen: '1q2k3/8/8/4B3/8/8/8/4R1K1 w - - 0 1',
    demoArrows: ['e5b8'],
    exercises: [
      RulesExercise(
        'Take the queen with the bishop. Your rook will give check at the same time.',
        fen: '1q2k3/8/8/4B3/8/8/8/4R1K1 w - - 0 1',
        goal: RulesGoal.oneOf({'e5b8'},
            wrongDefault: 'Move the bishop so that it wins something, and the rook behind it gives check.',
            success: 'Bishop takes queen, and the discovered check means they cannot take back.'),
      ),
      RulesExercise(
        'The same trick with a knight. Take the queen and unleash the rook.',
        fen: '4k3/3q4/8/4N3/8/8/8/4R1K1 w - - 0 1',
        goal: RulesGoal.oneOf({'e5d7'},
            wrongDefault: 'The knight can take something and open the e-file for the rook at once.',
            success: 'Knight takes queen with a discovered check. Excellent!'),
      ),
    ],
  ),
  Lesson(
    id: 's3-openings',
    stage: 3,
    title: 'Key openings',
    blurb: 'Centre, knights, bishops, castle',
    teach: const [
      'You do not need to memorise lines. Three ideas guide the first moves: take space in the centre with a pawn, bring your knights and bishops out, and castle early.',
      'These ideas are behind famous openings like the Italian Game and the Ruy Lopez. Both start 1.e4 e5 2.Nf3 Nc6, and then the bishop comes out to attack the knight\'s defender.',
    ],
    demoFen: 'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3',
    demoArrows: ['f1c4', 'f1b5'],
    exercises: [
      RulesExercise(
        'Take space in the centre with a pawn.',
        fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        goal: RulesGoal.oneOf({'e2e4', 'd2d4'},
            wrongDefault: 'Push one of the two centre pawns, the e-pawn or the d-pawn, two squares.',
            success: 'The centre is where your pieces get the most room.'),
      ),
      RulesExercise(
        'Black copied you. Bring a knight out towards the centre.',
        fen: 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2',
        goal: RulesGoal.oneOf({'g1f3', 'b1c3'},
            wrongDefault: 'Knights belong near the centre. Try the one on g1, so it also attacks the e5 pawn.',
            success: 'A developing move that also attacks the pawn on e5.'),
      ),
      RulesExercise(
        'Now develop your bishop, aiming at the king\'s side.',
        fen: 'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3',
        goal: RulesGoal.oneOf({'f1c4', 'f1b5'},
            wrongDefault: 'Bring the f1 bishop out to c4 (Italian Game) or b5 (Ruy Lopez).',
            success: 'A great square: the bishop now eyes the centre and prepares castling.'),
      ),
    ],
  ),
  Lesson(
    id: 's3-pawn-endgames',
    stage: 3,
    title: 'Pawn endgames',
    blurb: 'Kings and pawns only',
    puzzleTheme: 'endgame',
    teach: const [
      'When only kings and pawns are left, the king becomes a strong piece. The king goes in front of its pawn and escorts it.',
      'If your king reaches the row two squares ahead of the pawn, standing in front of it, the pawn will promote. Do not rush the pawn: move the king first.',
      'Passed pawns, which have no enemy pawn in front or beside them, are worth running. If the enemy king is too far to catch it, just push!',
    ],
    demoFen: '4k3/8/4K3/4P3/8/8/8/8 w - - 0 1',
    demoArrows: ['e6d6'],
    exercises: [
      RulesExercise(
        'Walk the king past the black king, so the pawn can follow.',
        fen: '4k3/8/4K3/4P3/8/8/8/8 w - - 0 1',
        goal: RulesGoal.oneOf({'e6d6', 'e6f6'},
            wrongDefault: 'Keep the king ahead of the pawn. Step to the side, onto the sixth row.',
            success: 'The king stays ahead of the pawn, so it can go all the way.'),
      ),
      RulesExercise(
        'The black king is far away. Push the passed pawn.',
        fen: '8/8/P7/8/7k/8/8/4K3 w - - 0 1',
        goal: RulesGoal.oneOf({'a6a7'},
            wrongDefault: 'The black king cannot catch the pawn. Push it forward.',
            success: 'One more step and it becomes a queen.'),
      ),
    ],
  ),
  Lesson(
    id: 's3-planning',
    stage: 3,
    title: 'Making a plan',
    blurb: 'What should I do now?',
    puzzleTheme: 'hangingPiece',
    teach: const [
      'Strong players ask the same questions on every move. What does my opponent threaten? Is my king safe? Which of my pieces is doing the least? Then they pick a move that answers them.',
      'Start with the threat, because a threatened piece is a free gift if you ignore it.',
    ],
    demoFen: '4k3/8/8/3p4/4N3/8/8/4K3 w - - 0 1',
    demoArrows: ['e4g5'],
    exercises: [
      RulesExercise(
        'Their pawn attacks your knight. Move the knight to a square no black piece can take.',
        fen: '4k3/8/8/3p4/4N3/8/8/4K3 w - - 0 1',
        goal: RulesGoal.matching(
          (before, move, after) =>
              move is NormalMove &&
              move.from == Square.e4 &&
              after.board.attacksTo(move.to, Side.black).isEmpty,
          wrongDefault: 'Move the knight to a square where nothing of theirs can capture it.',
          success: 'Safe. Always check the threats before you make your own plan.',
        ),
      ),
      RulesExercise(
        'Your king is still in the middle. Make it safe and bring the rook into play.',
        fen: 'r1bqk1nr/pppp1ppp/2n5/2b1p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 4 4',
        goal: RulesGoal.oneOf({'e1h1'},
            wrongDefault: 'Castle: move the king two squares towards the h-rook.',
            success: 'Castled. The king is safe, and the rook is ready for the middle of the board.'),
        hintLast: 'Move the king two squares to the right.',
      ),
    ],
  ),
];
