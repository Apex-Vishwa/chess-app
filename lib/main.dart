import 'package:material_ui/material_ui.dart';

import 'l10n/strings.dart';
import 'screens/home_screen.dart';
import 'settings/app_settings.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await AppSettings.instance.load();
  } catch (_) {
    // Defaults are fine if the saved settings cannot be read.
  }
  runApp(const ChessApp());
}

class ChessApp extends StatelessWidget {
  const ChessApp({super.key, this.settings});
  final AppSettings? settings;

  @override
  Widget build(BuildContext context) {
    final s = settings ?? AppSettings.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => MaterialApp(
        title: 'Chess',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: s.themeMode,
        locale: s.language == null ? null : Locale(s.language!),
        supportedLocales: supportedAppLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
                localeResolutionCallback: (device, supported) {
          if (device != null) {
            for (final l in supported) {
              if (l.languageCode == device.languageCode) return l;
            }
          }
          return const Locale('en');
        },
        home: const HomeScreen(),
      ),
    );
  }
}