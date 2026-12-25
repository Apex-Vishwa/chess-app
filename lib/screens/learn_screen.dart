import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../lessons/lessons.dart';
import '../lessons/progress_store.dart';
import '../theme.dart';
import 'lesson_screen.dart';
import 'placement_screen.dart';

/// The learning path: every lesson is open, nothing is locked. The stage with
/// the next lesson is open; the others fold away until tapped.
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key, this.active = true});

  /// False while another tab is showing; turning true reloads progress.
  final bool active;

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  Map<String, int> _progress = {};
  bool _loaded = false;
  int? _openStage;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(LearnScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _refresh();
  }

  Future<void> _refresh() async {
    final p = await ProgressStore.instance.load();
    if (!mounted) return;
    setState(() {
      _progress = p;
      _loaded = true;
    });
  }

  Future<void> _open(Lesson lesson) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LessonScreen(lesson: lesson)),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final next = _loaded ? nextLesson(_progress) : null;
    final openStage = _openStage ?? next?.stage ?? 1;
    return AppScaffold(
      tabTitle: context.tr('yourPath'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(context.tr('pathSub'), style: TextStyle(fontSize: 15, height: 1.4, color: c.muted)),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PlacementScreen()));
                _refresh();
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                foregroundColor: c.accentText,
                side: BorderSide(color: c.accent, width: 1.5),
                shape: const StadiumBorder(),
              ),
              child: Text(context.tr('findLevel'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 16),
          for (final stage in stages) ...[
            _StageCard(
              stage: stage,
              lessons: lessonsOfStage(stage.number),
              progress: _progress,
              nextId: next?.id,
              open: stage.number == openStage,
              onToggle: () => setState(() => _openStage = stage.number == openStage ? 0 : stage.number),
              onOpenLesson: _open,
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({
    required this.stage,
    required this.lessons,
    required this.progress,
    required this.nextId,
    required this.open,
    required this.onToggle,
    required this.onOpenLesson,
  });
  final Stage stage;
  final List<Lesson> lessons;
  final Map<String, int> progress;
  final String? nextId;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<Lesson> onOpenLesson;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = lessons.where((l) => progress.containsKey(l.id)).length;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.line),
      ),
      child: Column(children: [
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: open ? c.accent : c.surface2,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('${stage.number}',
                    style: TextStyle(fontWeight: FontWeight.w700, color: open ? c.onAccent : c.ink2)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(stage.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.ink)),
                  if (!open) ...[
                    const SizedBox(height: 3),
                    Text(stage.blurb, style: TextStyle(fontSize: 13, height: 1.35, color: c.muted)),
                  ],
                ]),
              ),
              const SizedBox(width: 8),
              Text('$done of ${lessons.length}', style: TextStyle(fontSize: 13, color: c.muted)),
            ]),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(children: [
              for (final l in lessons)
                _Node(
                  lesson: l,
                  stars: progress[l.id] ?? 0,
                  done: progress.containsKey(l.id),
                  current: l.id == nextId,
                  onTap: () => onOpenLesson(l),
                ),
            ]),
          ),
      ]),
    );
  }
}

class _Node extends StatelessWidget {
  const _Node({
    required this.lesson,
    required this.stars,
    required this.done,
    required this.current,
    required this.onTap,
  });
  final Lesson lesson;
  final int stars;
  final bool done, current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: '${lesson.title}. ${lesson.blurb}. ${done ? '$stars of 3 stars' : current ? 'Up next' : 'Not started'}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? c.accent : Colors.transparent,
                border: Border.all(color: done || current ? c.accent : c.line, width: 2),
              ),
              child: done ? Icon(Icons.check_rounded, size: 18, color: c.onAccent) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(lesson.title,
                    style: TextStyle(fontSize: 15, fontWeight: current ? FontWeight.w700 : FontWeight.w500, color: c.ink)),
                const SizedBox(height: 2),
                Text(done ? 'Finished' : lesson.blurb,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.muted)),
              ]),
            ),
            if (current)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(999)),
                child: Text(context.tr('start'),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.onAccent)),
              ),
            const SizedBox(width: 6),
            Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 1; i <= 3; i++)
                Icon(i <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 16, color: i <= stars ? c.starOn : c.line),
            ]),
          ]),
        ),
      ),
    );
  }
}
