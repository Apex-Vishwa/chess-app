import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import 'champion_screens.dart';
import 'home_screen.dart';
import 'learn_screen.dart';
import 'play_hub.dart';
import 'settings_screen.dart';

/// The five main tabs, as in the approved designs.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0;

  void _select(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const icons = [
      Icons.home_rounded,
      Icons.flag_rounded,
      Icons.grid_on_rounded,
      Icons.emoji_events_rounded,
      Icons.tune_rounded,
    ];
    const keys = ['navHome', 'navLearn', 'navPlay', 'navChampions', 'navSettings'];
    return Backdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IndexedStack(index: _tab, children: [
          HomeScreen(active: _tab == 0, onSelectTab: _select),
          LearnScreen(active: _tab == 1),
          PlayHub(active: _tab == 2),
          const ChampionsScreen(embedded: true),
          const SettingsScreen(embedded: true),
        ]),
        bottomNavigationBar: NavigationBar(
          height: 74,
          backgroundColor: c.surface,
          surfaceTintColor: Colors.transparent,
          indicatorColor: c.accentSoft,
          selectedIndex: _tab,
          onDestinationSelected: _select,
          destinations: [
            for (var i = 0; i < 5; i++)
              NavigationDestination(
                icon: Icon(icons[i], color: c.muted),
                selectedIcon: Icon(icons[i], color: c.accentInk),
                label: context.tr(keys[i]),
              ),
          ],
        ),
      ),
    );
  }
}
