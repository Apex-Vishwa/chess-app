import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart' show Side;
import 'package:material_ui/material_ui.dart';

/// Colours from the approved screen designs (light and dark).
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.ink,
    required this.ink2,
    required this.muted,
    required this.line,
    required this.accent,
    required this.accentText,
    required this.onAccent,
    required this.accentSoft,
    required this.accentInk,
  });

  final Color bg, surface, surface2, ink, ink2, muted, line;
  final Color accent, accentText, onAccent, accentSoft, accentInk;

  static const light = AppColors(
    bg: Color(0xFFF3F4F6),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFE9ECF0),
    ink: Color(0xFF14181E),
    ink2: Color(0xFF3F4856),
    muted: Color(0xFF586272),
    line: Color(0xFFD8DDE4),
    accent: Color(0xFF0E6B63),
    accentText: Color(0xFF0E6B63),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFD5ECE9),
    accentInk: Color(0xFF0A4F49),
  );

  static const dark = AppColors(
    bg: Color(0xFF0E1115),
    surface: Color(0xFF171B21),
    surface2: Color(0xFF222831),
    ink: Color(0xFFEDF0F4),
    ink2: Color(0xFFC3CAD4),
    muted: Color(0xFF9CA5B2),
    line: Color(0xFF2E3540),
    accent: Color(0xFF3CC7B5),
    accentText: Color(0xFF5FD6C6),
    onAccent: Color(0xFF06201D),
    accentSoft: Color(0xFF12312E),
    accentInk: Color(0xFF8BE5D9),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => this;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.accent,
      brightness: brightness,
    ).copyWith(
      primary: c.accent,
      onPrimary: c.onAccent,
      surface: c.surface,
      onSurface: c.ink,
    ),
    extensions: [c],
  );
}

/// The "Walnut" board from the designs. More boards arrive with Settings.
const walnutBoard = ChessboardColorScheme(
  lightSquare: Color(0xFFEEDDBF),
  darkSquare: Color(0xFFA57B55),
  background: SolidColorChessboardBackground(
    lightSquare: Color(0xFFEEDDBF),
    darkSquare: Color(0xFFA57B55),
  ),
  whiteCoordBackground: SolidColorChessboardBackground(
    lightSquare: Color(0xFFEEDDBF),
    darkSquare: Color(0xFFA57B55),
    coordinates: true,
  ),
  blackCoordBackground: SolidColorChessboardBackground(
    lightSquare: Color(0xFFEEDDBF),
    darkSquare: Color(0xFFA57B55),
    coordinates: true,
    orientation: Side.black,
  ),
  lastMove: HighlightDetails(solidColor: Color(0x99F3D77F)),
  selected: HighlightDetails(solidColor: Color(0x6614551E)),
  validMoves: Color(0x4014551E),
  validPremoves: Color(0x40203085),
);
