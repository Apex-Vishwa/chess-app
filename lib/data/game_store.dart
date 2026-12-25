import 'package:dartchess/dartchess.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../game/chess_game.dart';
import '../game/game_setup.dart';

/// A game as stored on the phone.
class SavedGame {
  const SavedGame({
    required this.id,
    required this.game,
    required this.setup,
    required this.autoFlip,
    required this.ratingCounted,
    required this.updatedAt,
  });

  final int id;
  final ChessGame game;
  final GameSetup setup;
  final bool autoFlip;

  /// Whether this finished game has already been counted for Maya's strength.
  final bool ratingCounted;
  final DateTime updatedAt;
}

/// Saves games in a private SQLite database on the phone. Nothing leaves the
/// device. A game is written after every move, so a crash or a phone call
/// never loses one.
class GameStore {
  GameStore._();
  static final GameStore instance = GameStore._();

  Database? _db;

  Future<Database> get _database async {
    final existing = _db;
    if (existing != null) return existing;
    final path = p.join(await getDatabasesPath(), 'chess_app.db');
    final db = await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) => db.execute('''
        CREATE TABLE games (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          mode TEXT NOT NULL,
          moves TEXT NOT NULL,
          resigned TEXT,
          draw_agreed INTEGER NOT NULL DEFAULT 0,
          auto_flip INTEGER NOT NULL DEFAULT 0,
          finished INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL,
          bot TEXT,
          human_side TEXT,
          rating_counted INTEGER NOT NULL DEFAULT 0
        )
      '''),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE games ADD COLUMN bot TEXT');
          await db.execute('ALTER TABLE games ADD COLUMN human_side TEXT');
          await db.execute(
              'ALTER TABLE games ADD COLUMN rating_counted INTEGER NOT NULL DEFAULT 0');
        }
      },
    );
    return _db = db;
  }

  Future<int> create(GameSetup setup, {required bool autoFlip}) async {
    final db = await _database;
    return db.insert('games', {
      'mode': setup.isBot ? 'bot' : 'pass_and_play',
      'moves': '',
      'auto_flip': autoFlip ? 1 : 0,
      'bot': setup.isBot ? setup.bot.encode() : null,
      'human_side': setup.isBot ? setup.humanSide.name : null,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> save(int id, ChessGame game, {required bool autoFlip}) async {
    final db = await _database;
    await db.update(
      'games',
      {
        'moves': game.movesAsText,
        'resigned': game.resignedSide?.name,
        'draw_agreed': game.drawAgreed ? 1 : 0,
        'auto_flip': autoFlip ? 1 : 0,
        'finished': game.isOver ? 1 : 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markRatingCounted(int id) async {
    final db = await _database;
    await db.update('games', {'rating_counted': 1},
        where: 'id = ?', whereArgs: [id]);
  }

  /// The most recent game that is not finished and has at least one move.
  Future<SavedGame?> latestUnfinished() => _latest('finished = 0');

  /// The most recent finished game that has at least two moves (worth reviewing).
  Future<SavedGame?> latestFinished() => _latest('finished = 1');

  Future<SavedGame?> _latest(String condition) async {
    final db = await _database;
    final rows = await db.query(
      'games',
      where: "$condition AND moves != ''",
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    try {
      final resigned = row['resigned'] as String?;
      final game = ChessGame.fromSaved(
        ChessGame.splitSavedMoves(row['moves'] as String),
        resignedSide: resigned == null ? null : Side.values.byName(resigned),
        drawAgreed: row['draw_agreed'] == 1,
      );
      final isBot = row['mode'] == 'bot';
      final humanSide = row['human_side'] as String?;
      return SavedGame(
        id: row['id'] as int,
        game: game,
        setup: isBot
            ? GameSetup.bot(
                humanSide:
                    humanSide == null ? Side.white : Side.values.byName(humanSide),
                bot: BotChoice.decode(row['bot'] as String?),
              )
            : const GameSetup.passAndPlay(),
        autoFlip: row['auto_flip'] == 1,
        ratingCounted: row['rating_counted'] == 1,
        updatedAt:
            DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
      );
    } on FormatException {
      // A damaged save must not block the app: set it aside and move on.
      await db.update('games', {'finished': 1},
          where: 'id = ?', whereArgs: [row['id']]);
      return null;
    }
  }
  Future<void> discard(int id) async {
    final db = await _database;
    await db.delete('games', where: 'id = ?', whereArgs: [id]);
  }
}
