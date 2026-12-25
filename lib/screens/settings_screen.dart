import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../settings/app_settings.dart';
import '../theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.settings, this.embedded = false});
  final AppSettings? settings;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final s = settings ?? AppSettings.instance;
    final c = context.colors;
    return AppScaffold(
      tabTitle: embedded ? context.tr('navSettings') : null,
      appBar: embedded ? null : AppBar(title: Text(context.tr('settings')), backgroundColor: Colors.transparent),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _Heading(context.tr('appearance')),
            _Label(context.tr('themeMode')),
            _Choices<ThemeMode>(
              value: s.themeMode,
              options: [
                (ThemeMode.system, context.tr('themeSystem')),
                (ThemeMode.light, context.tr('themeLight')),
                (ThemeMode.dark, context.tr('themeDark')),
              ],
              onChanged: (m) => s.update(themeMode: m),
            ),
            _Label(context.tr('backdrop')),
            _Choices<String>(
              value: s.backdropId,
              options: [for (final b in const ['mono', 'bold', 'plain', 'glow', 'wash', 'checks']) (b, context.tr('bg${b[0].toUpperCase()}${b.substring(1)}'))],
              onChanged: (id) => s.update(backdropId: id),
            ),
            _Label(context.tr('board')),
            _Choices<String>(
              value: s.boardId,
              options: [for (final b in boardThemes) (b.id, context.tr(b.labelKey))],
              onChanged: (id) => s.update(boardId: id),
            ),
            _Label(context.tr('pieces')),
            _Choices<String>(
              value: s.pieceId,
              options: [for (final p in pieceSetChoices) (p.name, p.label)],
              onChanged: (id) => s.update(pieceId: id),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('haptics'), style: TextStyle(color: c.ink)),
              value: s.haptics,
              onChanged: (v) => s.update(haptics: v),
            ),
            _Heading(context.tr('internet')),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('liveSetting'), style: TextStyle(color: c.ink)),
              subtitle: Text(context.tr('liveSettingSub'), style: TextStyle(color: c.muted, height: 1.35)),
              value: s.liveEnabled,
              onChanged: (v) => s.update(liveEnabled: v),
            ),
            const SizedBox(height: 8),
            _Heading(context.tr('language')),
            _Choices<String?>(
              value: s.language,
              options: [
                (null, context.tr('themeSystem')),
                for (final l in appLanguages) (l.code, l.nativeName),
              ],
              onChanged: (code) => code == null ? s.update(clearLanguage: true) : s.update(language: code),
            ),
            const SizedBox(height: 28),
            Text(context.tr('about'), style: TextStyle(fontSize: 14, height: 1.4, color: c.muted)),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(text,
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: context.colors.ink)),
      );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 6),
        child: Text(text, style: TextStyle(fontSize: 14, color: context.colors.muted)),
      );
}

/// A row of choices that wraps on small screens. The picked one is filled.
class _Choices<T> extends StatelessWidget {
  const _Choices({required this.value, required this.options, required this.onChanged});
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (v, label) in options)
          Semantics(
            button: true,
            selected: v == value,
            label: label,
            excludeSemantics: true,
            child: ChoiceChip(
              label: Text(label),
              selected: v == value,
              showCheckmark: true,
              onSelected: (_) => onChanged(v),
              selectedColor: c.accentSoft,
              labelStyle: TextStyle(color: c.ink, fontWeight: v == value ? FontWeight.w700 : FontWeight.w400),
            ),
          ),
      ],
    );
  }
}
