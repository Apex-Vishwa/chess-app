import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart' show Side;
import 'package:material_ui/material_ui.dart';

import 'settings/app_settings.dart';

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
    required this.warmSoft,
    required this.warmInk,
    required this.blueSoft,
    required this.blueInk,
    required this.starOn,
    required this.track,
  });

  final Color bg, surface, surface2, ink, ink2, muted, line;
  final Color accent, accentText, onAccent, accentSoft, accentInk;
  final Color warmSoft, warmInk, blueSoft, blueInk, starOn, track;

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
    warmSoft: Color(0xFFFCEBD5),
    warmInk: Color(0xFF7A3906),
    blueSoft: Color(0xFFDCE7F8),
    blueInk: Color(0xFF17448A),
    starOn: Color(0xFFD98A0B),
    track: Color(0x47FFFFFF),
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
    warmSoft: Color(0xFF33240F),
    warmInk: Color(0xFFF7C88F),
    blueSoft: Color(0xFF16243A),
    blueInk: Color(0xFFAFCBFF),
    starOn: Color(0xFFF2B04A),
    track: Color(0x4006201D),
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
    colorScheme:
        ColorScheme.fromSeed(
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

/// A page with the app's soft background behind it. Use instead of [Scaffold].
class AppScaffold extends StatelessWidget {
  const AppScaffold({super.key, this.appBar, this.body, this.tabTitle});
  final PreferredSizeWidget? appBar;
  final Widget? body;

  /// For a main tab: a big heading instead of an app bar.
  final String? tabTitle;

  @override
  Widget build(BuildContext context) {
    return Backdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: appBar,
        body: tabTitle == null
            ? body
            : SafeArea(
                bottom: false,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
                    child: Text(tabTitle!, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: context.colors.ink)),
                  ),
                  Expanded(child: body ?? const SizedBox()),
                ]),
              ),
      ),
    );
  }
}

/// Paints the chosen background. Cheap: a gradient or a few big squares,
/// drawn once and cached.
class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) {
        final style = AppSettings.instance.backdropId;
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: switch (style) {
                'mono' => Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF)),
                    CustomPaint(
                      painter: _BigChecksPainter(
                        dark ? const Color(0x2EFFFFFF) : const Color(0x1F000000),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ],
                ),
                'bold' => Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: dark
                              ? const [Color(0xFF0B1B3A), Color(0xFF0C4A55), Color(0xFF0F6B63)]
                              : const [Color(0xFF8FD9CB), Color(0xFFB4DCF2), Color(0xFFCDBFF0)],
                        ),
                      ),
                    ),
                    CustomPaint(
                      painter: _BigChecksPainter(
                        dark ? const Color(0x22FFFFFF) : const Color(0x2A0B5A52),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ],
                ),
                'glow' => DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.9, -1.05),
                      radius: 1.3,
                      colors: [
                        Color.alphaBlend(c.accent.withValues(alpha: dark ? 0.24 : 0.20), c.bg),
                        c.bg,
                      ],
                    ),
                  ),
                ),
              'wash' => DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: dark
                          ? const [
                              Color(0xFF12262A),
                              Color(0xFF0E1115),
                              Color(0xFF151A26),
                            ]
                          : const [
                              Color(0xFFDDEFEC),
                              Color(0xFFF3F4F6),
                              Color(0xFFE3E9F4),
                            ],
                      stops: const [0, 0.5, 1],
                    ),
                  ),
                ),
                'checks' => CustomPaint(
                  painter: _ChecksPainter(
                    c.bg,
                    c.accent.withValues(alpha: dark ? 0.07 : 0.06),
                  ),
                  child: const SizedBox.expand(),
                ),
                _ => ColoredBox(color: c.bg),
              },
            ),
            child,
          ],
        );
      },
    );
  }
}

class _BigChecksPainter extends CustomPainter {
  _BigChecksPainter(this.tint);
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 3;
    final paint = Paint()..color = tint;
    for (var y = 0; y * s < size.height; y++) {
      for (var x = 0; x < 3; x++) {
        if ((x + y).isOdd) {
          canvas.drawRect(Rect.fromLTWH(x * s, y * s, s, s), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_BigChecksPainter old) => old.tint != tint;
}

class _ChecksPainter extends CustomPainter {
  _ChecksPainter(this.base, this.tint);
  final Color base, tint;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    const s = 72.0;
    final paint = Paint()..color = tint;
    for (var y = 0; y * s < size.height; y++) {
      for (var x = 0; x * s < size.width; x++) {
        if ((x + y).isOdd) {
          canvas.drawRect(Rect.fromLTWH(x * s, y * s, s, s), paint);
        }
      }
    }
    // Fade the pattern out towards the bottom so content stays calm.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [base.withValues(alpha: 0), base],
          stops: const [0.15, 0.95],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_ChecksPainter old) =>
      old.base != base || old.tint != tint;
}
