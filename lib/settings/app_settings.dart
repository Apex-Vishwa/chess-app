import 'package:chessground/chessground.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme.dart';

class BoardTheme {
  const BoardTheme(this.id, this.labelKey, this.scheme);
  final String id;
  final String labelKey;
  final ChessboardColorScheme scheme;
}

const boardThemes = [
  BoardTheme('walnut', 'boardWalnut', walnutBoard),
  BoardTheme('green', 'boardGreen', ChessboardColorScheme.green),
  BoardTheme('blue', 'boardBlue', ChessboardColorScheme.blue),
  BoardTheme('grey', 'boardGrey', ChessboardColorScheme.grey),
  BoardTheme('contrast', 'boardContrast', ChessboardColorScheme.ic),
];

const pieceSetChoices = [
  PieceSet.cburnett,
  PieceSet.merida,
  PieceSet.alpha,
  PieceSet.staunty,
  PieceSet.symmetric,
];

/// The player's choices, saved on the phone. Nothing here ever leaves it.
class AppSettings extends ChangeNotifier {
  AppSettings();

  static final AppSettings instance = AppSettings();

  ThemeMode themeMode = ThemeMode.system;

  /// A language code from the launch list, or null to follow the phone.
  String? language;
  String boardId = 'walnut';
  String pieceId = 'cburnett';
  bool haptics = true;
  String backdropId = 'mono';
  /// Whether the optional Live screen may use the internet.
  bool liveEnabled = true;

  ChessboardColorScheme get boardColors => boardThemes
      .firstWhere((b) => b.id == boardId, orElse: () => boardThemes.first)
      .scheme;

  PieceSet get pieceSet => pieceSetChoices.firstWhere(
    (p) => p.name == pieceId,
    orElse: () => PieceSet.cburnett,
  );

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode = switch (prefs.getString('theme_mode')) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    language = prefs.getString('language');
    boardId = prefs.getString('board') ?? 'walnut';
    pieceId = prefs.getString('pieces') ?? 'cburnett';
    haptics = prefs.getBool('haptics') ?? true;
    backdropId = prefs.getString('backdrop') ?? 'mono';
    liveEnabled = prefs.getBool('live') ?? true;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', themeMode.name);
    if (language == null) {
      await prefs.remove('language');
    } else {
      await prefs.setString('language', language!);
    }
    await prefs.setString('board', boardId);
    await prefs.setString('pieces', pieceId);
    await prefs.setBool('haptics', haptics);
    await prefs.setString('backdrop', backdropId);
    await prefs.setBool('live', liveEnabled);
  }

  Future<void> update({
    ThemeMode? themeMode,
    String? language,
    bool clearLanguage = false,
    String? boardId,
    String? pieceId,
    bool? haptics,
    String? backdropId,
    bool? liveEnabled,
  }) async {
    this.themeMode = themeMode ?? this.themeMode;
    if (clearLanguage) this.language = null;
    if (language != null) this.language = language;
    this.boardId = boardId ?? this.boardId;
    this.pieceId = pieceId ?? this.pieceId;
    this.haptics = haptics ?? this.haptics;
    this.backdropId = backdropId ?? this.backdropId;
    this.liveEnabled = liveEnabled ?? this.liveEnabled;
    notifyListeners();
    await _save();
  }
}
