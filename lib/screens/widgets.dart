import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// A full-width tappable card with a title, a line of text and a chevron.
class RowCard extends StatelessWidget {
  const RowCard({super.key, required this.title, required this.subtitle, required this.onTap, this.trailing});
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: c.line)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.ink)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: TextStyle(fontSize: 13, height: 1.35, color: c.muted)),
                ]),
              ),
              const SizedBox(width: 8),
              if (trailing != null)
                Text(trailing!, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.accentText))
              else
                Icon(Icons.chevron_right_rounded, color: c.muted),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A tile with a coloured icon, used in two columns on Home.
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    required this.soft,
    required this.fg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color soft, fg;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: c.line)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 22, color: fg),
              ),
              const SizedBox(height: 10),
              Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.ink)),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(fontSize: 13, height: 1.35, color: c.muted)),
            ]),
          ),
        ),
      ),
    );
  }
}
