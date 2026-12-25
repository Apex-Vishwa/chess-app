import 'package:dartchess/dartchess.dart';

/// A moment in a game where the replay stops and asks: what would the player
/// of this game do here?
class KeyMoment {
  const KeyMoment(this.ply, this.prompt, this.why);

  /// Index into the move list of the move to guess (0 = White's first move).
  final int ply;

  /// What to look for, as a hint to the question.
  final String prompt;

  /// Plain words about why the move played was so good.
  final String why;
}

/// One famous game. Only the moves come from the historical record; every word
/// of explanation is written for this app.
class ChampionGame {
  const ChampionGame({
    required this.id,
    required this.champion,
    required this.title,
    required this.year,
    required this.white,
    required this.black,
    required this.result,
    required this.intro,
    required this.moves,
    required this.championSide,
    this.notes = const {},
    this.moments = const [],
    this.excerpt = false,
  });

  final String id;
  final String champion;
  final String title;
  final int year;
  final String white;
  final String black;
  final String result;

  /// A few sentences of background before the replay starts.
  final String intro;

  /// SAN moves separated by spaces, without move numbers.
  final String moves;
  final Side championSide;

  /// Short comments shown when a move is reached, keyed by ply.
  final Map<int, String> notes;
  final List<KeyMoment> moments;

  /// Only the first part of the game is included.
  final bool excerpt;

  List<String> get san => moves.split(' ');

  KeyMoment? momentAt(int ply) {
    for (final m in moments) {
      if (m.ply == ply) return m;
    }
    return null;
  }

  /// All the moves and the position before each of them (one longer than the
  /// moves). Throws if a move is not legal, which the tests catch.
  ({List<Move> moves, List<Position> positions}) replay() {
    final moveList = <Move>[];
    final positions = <Position>[Chess.initial];
    var p = positions.first;
    for (final s in san) {
      final m = p.parseSan(s);
      if (m == null) throw StateError('Illegal move $s in $id');
      moveList.add(m);
      p = p.play(m);
      positions.add(p);
    }
    return (moves: moveList, positions: positions);
  }
}

class Champion {
  const Champion({
    required this.id,
    required this.name,
    required this.years,
    required this.tagline,
    required this.style,
    required this.games,
  });

  final String id;
  final String name;
  final String years;

  /// One line for the list.
  final String tagline;

  /// A few sentences on how this player thought about chess.
  final String style;
  final List<ChampionGame> games;
}

const champions = <Champion>[
  Champion(
    id: 'morphy',
    name: 'Paul Morphy',
    years: '1837–1884',
    tagline: 'Get every piece into the game, then strike',
    style:
        'Morphy was the best player in the world in the late 1850s, and he understood something his rivals did not: '
        'the side with more active pieces usually wins. He brought his pieces out quickly, fought for the centre and '
        'opened lines before his opponent had finished developing. Then he sacrificed material to finish the attack.',
    games: [_opera],
  ),
  Champion(
    id: 'anderssen',
    name: 'Adolf Anderssen',
    years: '1818–1879',
    tagline: 'Bold sacrifices for beautiful attacks',
    style:
        'Anderssen, a German teacher, was the leading player before Morphy and a master of daring combinations. '
        'He loved open positions and would give up queens and rooks for a mating attack. His games from 1851 are still '
        'shown as examples of how far a lead in activity can be pushed.',
    games: [_immortal],
  ),
  Champion(
    id: 'lasker',
    name: 'Emanuel Lasker',
    years: '1868–1941',
    tagline: 'Fighting chess, and a famous bishop sacrifice',
    style:
        'Lasker was world champion for 27 years, longer than anybody. He played the person as much as the position, '
        'choosing moves that were practical and awkward for the opponent. He was also a fine attacker, and his double '
        'bishop sacrifice has been copied for more than a hundred years.',
    games: [_lasker],
  ),
  Champion(
    id: 'fischer',
    name: 'Bobby Fischer',
    years: '1943–2008',
    tagline: 'Clear plans, precise moves, no wasted time',
    style:
        'Fischer became world champion in 1972. He liked clean, direct chess: develop sensibly, make a clear plan and '
        'calculate everything to the end. He was great at turning a small edge into a win, and at finding the one '
        'surprising move in a quiet position.',
    games: [_fischerByrne, _fischerSpassky],
  ),
  Champion(
    id: 'kasparov',
    name: 'Garry Kasparov',
    years: 'born 1963',
    tagline: 'Energy, preparation and deep calculation',
    style:
        'Kasparov was ranked number one for twenty years. He prepared his openings deeper than anyone else, played '
        'with huge energy and calculated long, forcing lines with great accuracy. He was not afraid to sacrifice a '
        'rook if it kept the initiative.',
    games: [_kasparovTopalov],
  ),
];

ChampionGame? gameById(String id) {
  for (final c in champions) {
    for (final g in c.games) {
      if (g.id == id) return g;
    }
  }
  return null;
}

Champion? championById(String id) {
  for (final c in champions) {
    if (c.id == id) return c;
  }
  return null;
}

/// Every key moment of every game, with the game it belongs to.
List<(ChampionGame, KeyMoment)> get allMoments => [
      for (final c in champions)
        for (final g in c.games)
          for (final m in g.moments) (g, m),
    ];

// ---------------------------------------------------------------------------

const _opera = ChampionGame(
  id: 'morphy-opera',
  champion: 'morphy',
  title: 'The Opera Game',
  year: 1858,
  white: 'Paul Morphy',
  black: 'Duke of Brunswick and Count Isouard',
  result: '1-0',
  intro:
      'Morphy played this game in a private box at the Paris opera while the performance went on. His opponents, two '
      'noblemen playing together, ignored the basic rules of development. Morphy punishes each slip. It is a perfect '
      'first example of how a lead in piece activity becomes a win.',
  championSide: Side.white,
  moves:
      'e4 e5 Nf3 d6 d4 Bg4 dxe5 Bxf3 Qxf3 dxe5 Bc4 Nf6 Qb3 Qe7 Nc3 c6 Bg5 b5 Nxb5 cxb5 Bxb5+ Nbd7 O-O-O Rd8 '
      'Rxd7 Rxd7 Rd1 Qe6 Bxd7+ Nxd7 Qb8+ Nxb8 Rd8#',
  notes: {
    0: 'Morphy starts by taking space in the centre and opening lines for his bishop and queen.',
    5: 'Black pins the knight on f3. It is a natural-looking move, but it spends time without bringing a new piece out.',
    9: 'After the trades the position is open, and White is ahead in development.',
    10: 'The bishop eyes the weak f7 square, which only the king defends.',
    14: 'Another piece joins the game. Morphy keeps developing while Black does not.',
    19: 'Black has taken a pawn, but all his pieces are still at home.',
    22: 'Castling long puts the rook on the d-file at once, where it pins the knight.',
    26: 'The second rook joins in. Black\'s king is now cut off from safety.',
  },
  moments: [
    KeyMoment(12, 'White can attack two things at once with the queen.',
        'Qb3 attacks the f7 pawn and the b7 pawn at the same time. Black can cover both only with Qe7, which '
            'blocks his own bishop, and White goes on developing.'),
    KeyMoment(18, 'There is a sacrifice that opens the position around the black king.',
        'Nxb5 gives up a knight for a pawn, but it breaks open Black\'s queenside. After cxb5 the bishop takes on b5 '
            'with check, and the knight on d7 is pinned against the king.'),
    KeyMoment(24, 'Trade a rook to bring the last piece into the attack.',
        'Rxd7 removes the knight that is pinned and guarding the d-file. Black has to recapture with the rook, and then '
            'White\'s second rook arrives on d1, so every White piece is aimed at the king.'),
    KeyMoment(30, 'A queen sacrifice leads to checkmate.',
        'Qb8+ forces the knight on d7 to take the queen. That leaves the d-file open, and Rd8 is mate: the rook covers '
            'd7 and f8, and the bishop on g5 covers e7.'),
  ],
);

const _immortal = ChampionGame(
  id: 'anderssen-immortal',
  champion: 'anderssen',
  title: 'The Immortal Game',
  year: 1851,
  white: 'Adolf Anderssen',
  black: 'Lionel Kieseritzky',
  result: '1-0',
  intro:
      'A friendly game played during the first international chess tournament, in London. Anderssen opens with a gambit '
      'and ignores material for piece activity. He gives up both rooks and the queen, and mates with three minor pieces '
      'left on the board. People have called it immortal ever since.',
  championSide: Side.white,
  moves:
      'e4 e5 f4 exf4 Bc4 Qh4+ Kf1 b5 Bxb5 Nf6 Nf3 Qh6 d3 Nh5 Nh4 Qg5 Nf5 c6 g4 Nf6 Rg1 cxb5 h4 Qg6 h5 Qg5 Qf3 Ng8 '
      'Bxf4 Qf6 Nc3 Bc5 Nd5 Qxb2 Bd6 Bxg1 e5 Qxa1+ Ke2 Na6 Nxg7+ Kd8 Qf6+ Nxf6 Be7#',
  notes: {
    2: 'The King\'s Gambit: White offers a pawn to open the f-file and get a quick attack.',
    6: 'Black\'s check forces the king to move, and White loses the right to castle. Anderssen accepts that on purpose.',
    8: 'White picks up a pawn with the bishop, but it is the activity of his pieces that matters here.',
    16: 'The knight lands on f5 and eyes g7 and h6. Black\'s queen has to run around.',
    28: 'White has given up a pawn or two and the right to castle, but his pieces are far more active than Black\'s.',
    32: 'The knight on d5 is a strong centralised piece and threatens to jump to c7 or e7.',
  },
  moments: [
    KeyMoment(34, 'White can give up a rook and ignore a hanging queen.',
        'Bd6! leaves the rooks on a1 and g1 to be taken. But the bishop on d6 stops the black king from '
            'escaping, and every White piece is aimed at it. Anderssen does not mind losing material; he is thinking '
            'about the king.'),
    KeyMoment(42, 'The finish is a queen sacrifice that forces a single reply.',
        'Qf6+ is a queen sacrifice. Black has to take it with the knight, which drags that knight away and lets the '
            'bishop go to e7 with mate.'),
    KeyMoment(44, 'Find the checkmate.',
        'Be7 is checkmate. The king on d8 is boxed in by its own bishop on c8 and pawn on d7, the knight on d5 covers '
            'c7 and the knight on g7 covers e8. Three small pieces mate the king while White is still behind in '
            'material by a queen and two rooks.'),
  ],
);

const _lasker = ChampionGame(
  id: 'lasker-bauer',
  champion: 'lasker',
  title: 'The double bishop sacrifice',
  year: 1889,
  white: 'Emanuel Lasker',
  black: 'Johann Bauer',
  result: '1-0',
  excerpt: true,
  intro:
      'A young Lasker shows a pattern that every attacking player should know. A bishop takes a pawn on h7 with check, '
      'the queen follows with check, and a second bishop comes in on g7. This replay stops at move 24, after the '
      'attack has already won material. Lasker went on to win the game.',
  championSide: Side.white,
  moves:
      'f4 d5 e3 Nf6 b3 e6 Bb2 Be7 Bd3 b6 Nc3 Bb7 Nf3 Nbd7 O-O O-O Ne2 c5 Ng3 Qc7 Ne5 Nxe5 Bxe5 Qc6 Qe2 a6 Nh5 Nxh5 '
      'Bxh7+ Kxh7 Qxh5+ Kg8 Bxg7 Kxg7 Qg4+ Kh7 Rf3 e5 Rh3+ Qh6 Rxh6+ Kxh6 Qd7 Bf6 Qxb7 Kg7 Rf1',
  notes: {
    0: 'Lasker\'s opening is slow and flexible, with the bishop aimed at the black king from b2.',
    20: 'The knight lands on e5, a strong outpost that Black cannot attack with a pawn.',
    22: 'The bishop on e5 now looks straight at g7.',
    26: 'The knight on h5 attacks g7 and is the key helper for the sacrifices to come.',
  },
  moments: [
    KeyMoment(28, 'Lasker can give up a bishop on the edge of the black king\'s home.',
        'Bxh7+ takes a pawn with check. If the king takes, the queen comes to h5 with another check, and the king is '
            'pulled out of its shelter.'),
    KeyMoment(32, 'Another bishop sacrifice, and the king has to come out again.',
        'Bxg7! removes the last pawn near the king. If Black does not take, White mates on g7 or h6. If he takes, '
            'the queen checks again and his king has nowhere to hide.'),
    KeyMoment(36, 'After the queen check, bring a rook into the attack.',
        'Rf3 swings the rook over the third rank to h3. With the pieces all pointing at the h-file Black cannot '
            'defend everything.'),
    KeyMoment(38, 'A rook check that wins the queen or forces the king forward.',
        'Rh3+ forces the black queen to h6 or lets White take it. After Rxh6 Kxh6 White has won the queen for a rook, '
            'and the king is still in danger.'),
  ],
);

const _fischerByrne = ChampionGame(
  id: 'fischer-byrne',
  champion: 'fischer',
  title: 'The Game of the Century',
  year: 1956,
  white: 'Donald Byrne',
  black: 'Bobby Fischer',
  result: '0-1',
  intro:
      'Fischer was thirteen years old, playing Black against a strong international master. Around move 17 he finds a '
      'queen sacrifice that no one expected. The sacrifice wins back more than enough material, and the king gets '
      'chased all over the board.',
  championSide: Side.black,
  moves:
      'Nf3 Nf6 c4 g6 Nc3 Bg7 d4 O-O Bf4 d5 Qb3 dxc4 Qxc4 c6 e4 Nbd7 Rd1 Nb6 Qc5 Bg4 Bg5 Na4 Qa3 Nxc3 bxc3 Nxe4 '
      'Bxe7 Qb6 Bc4 Nxc3 Bc5 Rfe8+ Kf1 Be6 Bxb6 Bxc4+ Kg1 Ne2+ Kf1 Nxd4+ Kg1 Ne2+ Kf1 Nc3+ Kg1 axb6 Qb4 Ra4 '
      'Qxb6 Nxd1 h3 Rxa2 Kh2 Nxf2 Re1 Rxe1 Qd8+ Bf8 Nxe1 Bd5 Nf3 Ne4 Qb8 b5 h4 h5 Ne5 Kg7 Kg1 Bc5+ Kf1 Ng3+ Ke1 '
      'Bb4+ Kd1 Bb3+ Kc1 Ne2+ Kb1 Nc3+ Kc1 Rc2#',
  notes: {
    1: 'Fischer chooses a flexible setup, with the bishop on g7 and the king castled quickly.',
    19: 'The bishop pins the f3 knight. Black is happy to invite complications.',
    28: 'White has won a pawn and plays Bc4, but his king is still in the centre.',
    38: 'The checks on e2 and c3 are not a draw attempt. Black uses them to gain time and win more material.',
    56: 'White has won the queen but his pieces are scattered, and the black pieces keep attacking.',
  },
  moments: [
    KeyMoment(21, 'Black can open a line against the knight on c3 and the pawn on e4.',
        'Na4 attacks the queen on c5 and then trades off White\'s knight on c3. After the trade, the pawn on e4 becomes a '
            'target, and White\'s pawns are broken up.'),
    KeyMoment(33, 'A quiet bishop move that gives up the queen.',
        'Be6! lets White take the queen on b6. But the bishop threatens to take on c4 with check, and White\'s king is '
            'caught in the centre. For his queen, Black wins a rook, two bishops and a pawn, and the attack never stops.'),
    KeyMoment(81, 'Finish with checkmate.',
        'Rc2 is checkmate. The rook on c2 is protected by the bishop on b3, and the knight on c3 covers b1 and d1, so '
            'the white king on c1 has nowhere to go.'),
  ],
);

const _fischerSpassky = ChampionGame(
  id: 'fischer-spassky-6',
  champion: 'fischer',
  title: 'World Championship, game 6',
  year: 1972,
  white: 'Bobby Fischer',
  black: 'Boris Spassky',
  result: '1-0',
  intro:
      'In the match for the world title Fischer opened with 1.c4 for the first time in his career, surprising Spassky. '
      'The game shows a clean plan: trade the active pieces, then use space and open lines to break through on the '
      'kingside. Many players regard it as one of the best games ever played.',
  championSide: Side.white,
  moves:
      'c4 e6 Nf3 d5 d4 Nf6 Nc3 Be7 Bg5 O-O e3 h6 Bh4 b6 cxd5 Nxd5 Bxe7 Qxe7 Nxd5 exd5 Rc1 Be6 Qa4 c5 Qa3 Rc8 Bb5 a6 '
      'dxc5 bxc5 O-O Ra7 Be2 Nd7 Nd4 Qf8 Nxe6 fxe6 e4 d4 f4 Qe7 e5 Rb8 Bc4 Kh8 Qh3 Nf8 b3 a5 f5 exf5 Rxf5 Nh7 '
      'Rcf1 Qd8 Qg3 Re7 h4 Rbb7 e6 Rbc7 Qe5 Qe8 a4 Qd8 R1f2 Qe8 R2f3 Qd8 Bd3 Qe8 Qe4 Nf6 Rxf6 gxf6 Rxf6 Kg8 Bc4 '
      'Kh8 Qf4',
  notes: {
    0: 'Fischer, who nearly always played 1.e4, opens with the English. Spassky had not prepared for it.',
    16: 'The pieces come off, and White gets the easier game with a clearer plan.',
    26: 'A small pin on the knight. The bishop is looking at Black\'s king.',
    36: 'The knight takes the bishop on e6, and Black recaptures with the f-pawn. White\'s plan is to attack the weakened e6 pawn.',
    42: 'The pawn on e5 cramps Black. Fischer has more space and more active pieces.',
    58: 'Fischer is slowly improving his position, with no hurry.',
  },
  moments: [
    KeyMoment(38, 'White can grab space in the centre and block the black pieces.',
        'e4! puts a pawn on a strong central square and attacks d5. Black pushes with d4, and White follows with f4 and '
            'e5, building a big space advantage in the centre and on the kingside.'),
    KeyMoment(52, 'Bring the rook forward to win a pawn and attack.',
        'Rxf5 takes the pawn that Black just offered. White keeps the pressure with every piece pointed at the black king, '
            'and Black is unable to bring his own pieces over in time.'),
    KeyMoment(74, 'End the game with a rook sacrifice.',
        'Rxf6! gives up a rook for a knight, but it breaks open Black\'s king. After gxf6 Rxf6 White has won back the '
            'material, and the black king is exposed to the queen and bishop. Spassky resigned a few moves later.'),
  ],
);

const _kasparovTopalov = ChampionGame(
  id: 'kasparov-topalov',
  champion: 'kasparov',
  title: 'Kasparov\'s Immortal',
  year: 1999,
  white: 'Garry Kasparov',
  black: 'Veselin Topalov',
  result: '1-0',
  intro:
      'Kasparov uses the aggressive Pirc setup against the king, with long castling and a pawn storm on the queenside. '
      'The key moment is a rook sacrifice on move 24, which opens the king and starts a long chase across the board. '
      'Players still analyse the lines behind it.',
  championSide: Side.white,
  moves:
      'e4 d6 d4 Nf6 Nc3 g6 Be3 Bg7 Qd2 c6 f3 b5 Nge2 Nbd7 Bh6 Bxh6 Qxh6 Bb7 a3 e5 O-O-O Qe7 Kb1 a6 Nc1 O-O-O '
      'Nb3 exd4 Rxd4 c5 Rd1 Nb6 g3 Kb8 Na5 Ba8 Bh3 d5 Qf4+ Ka7 Rhe1 d4 Nd5 Nbxd5 exd5 Qd6 Rxd4 cxd4 Re7+ Kb6 '
      'Qxd4+ Kxa5 b4+ Ka4 Qc3 Qxd5 Ra7 Bb7 Rxb7 Qc4 Qxf6 Kxa3 Qxa6+ Kxb4 c3+ Kxc3 Qa1+ Kd2 Qb2+ Kd1 Bf1 Rd2 '
      'Rd7 Rxd7 Bxc4 bxc4 Qxh8 Rd3 Qa8 c3 Qa4+ Ke1 f4 f5 Kc1 Rd2 Qa7',
  notes: {
    6: 'Be3 and Qd2 set up the Bh6 trade that Kasparov wants, to weaken the black king.',
    20: 'Both sides have castled queenside, so now each king is under pressure from the other\'s pawns and pieces.',
    34: 'The knight leaps to a5 and threatens the bishop on b7, in the middle of the black king\'s cover.',
    42: 'The knight sacrifice on d5 gets rid of the black knight that protects the king.',
    58: 'The king on a4 has gone from home to the open board, and White keeps the chase going.',
    68: 'Black\'s king runs across the board, while White\'s pieces chase it.',
  },
  moments: [
    KeyMoment(46, 'Give up a whole rook to expose the king.',
        'Rxd4!! gives up a whole rook for a pawn. After cxd4 White\'s other rook checks on e7, and the black king is '
            'dragged out into the open, where White\'s pieces hunt it. Kasparov had to see this far in advance.'),
    KeyMoment(48, 'A rook check that begins a king hunt.',
        'Re7+ gives check and forces the king forward, to b6. White\'s queen then takes on d4 with check, and the king '
            'is out in the open with no defenders nearby.'),
    KeyMoment(58, 'Win a bishop with a rook sacrifice on b7.',
        'Rxb7! sacrifices another rook to pull Black\'s queen away to c4. The white queen then takes the knight on f6 '
            'with a decisive attack on the exposed black king.'),
  ],
);
