import 'lessons.dart';

/// Stage 4: how the great players thought. Each lesson replays one famous game
/// with notes and asks you to guess the key moves.
final List<Lesson> stage4Lessons = [
  Lesson(
    id: 's4-morphy',
    stage: 4,
    title: 'Morphy: pieces first',
    blurb: 'The Opera Game, 1858',
    kind: LessonKind.champion,
    gameId: 'morphy-opera',
    teach: const [
      'Paul Morphy won this game in 17 moves against two opponents at once. The idea behind it is the most useful one in the opening: the side with more pieces in play usually wins.',
      'Watch how every Morphy move either brings a new piece out or attacks something. Black spends moves on pins and pawn grabs, and soon pays for it.',
    ],
  ),
  Lesson(
    id: 's4-anderssen',
    stage: 4,
    title: 'Anderssen: attack at any price',
    blurb: 'The Immortal Game, 1851',
    kind: LessonKind.champion,
    gameId: 'anderssen-immortal',
    teach: const [
      'Anderssen gives up two rooks and a queen in this game and still wins. That is not a recipe for your own games, but it shows the power of a lead in activity against a king stuck in the middle.',
      'Look for the moments where he does not take the material on offer.',
    ],
  ),
  Lesson(
    id: 's4-lasker',
    stage: 4,
    title: 'Lasker: the double bishop sacrifice',
    blurb: 'Lasker vs Bauer, 1889',
    kind: LessonKind.champion,
    gameId: 'lasker-bauer',
    teach: const [
      'Both bishops aim at the black king, with a knight ready to join in. Lasker gives up first one bishop and then the other to drag the king into the open.',
      'This pattern appears in thousands of games. Once you know it, you will spot it in your own.',
    ],
  ),
  Lesson(
    id: 's4-fischer-byrne',
    stage: 4,
    title: 'Fischer: a surprise queen sacrifice',
    blurb: 'Byrne vs Fischer, 1956',
    kind: LessonKind.champion,
    gameId: 'fischer-byrne',
    teach: const [
      'A thirteen year old Fischer plays Black. His queen sacrifice looks like a blunder, but he has seen that his pieces will win more than the queen is worth.',
      'You are playing Black here, so the board is turned around.',
    ],
  ),
  Lesson(
    id: 's4-fischer-spassky',
    stage: 4,
    title: 'Fischer: a clear plan',
    blurb: 'World Championship, 1972',
    kind: LessonKind.champion,
    gameId: 'fischer-spassky-6',
    teach: const [
      'Fischer plays a calm opening, trades the pieces that help his opponent, and builds up in the centre and on the kingside. Nothing flashy happens until the end.',
      'Try to say, at each moment, what White is aiming for.',
    ],
  ),
  Lesson(
    id: 's4-kasparov',
    stage: 4,
    title: 'Kasparov: calculating to the end',
    blurb: 'Kasparov vs Topalov, 1999',
    kind: LessonKind.champion,
    gameId: 'kasparov-topalov',
    teach: const [
      'Kasparov spent much of this game looking far ahead. His rook sacrifice on move 24 starts a king hunt that goes on for twenty more moves.',
      'You do not have to calculate that far. Just notice how each forcing move limits Black\'s replies.',
    ],
  ),
];