import 'package:material_ui/material_ui.dart';

import '../lessons/lessons.dart';
import '../lessons/progress_store.dart';
import '../theme.dart';
import 'lesson_screen.dart';

/// The learning map: every lesson is open, nothing is locked.
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  Map<String, int> _progress = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _refresh();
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
    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        title: const Text('Learn to play', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            for (final stage in stages) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Stage ${stage.number} · ${stage.title}',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.ink)),
                    const SizedBox(height: 2),
                    Text(stage.blurb, style: TextStyle(fontSize: 14, color: c.muted)),
                  ],
                ),
              ),
              for (final lesson in lessonsOfStage(stage.number))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _LessonTile(
                    lesson: lesson,
                    stars: _progress[lesson.id] ?? 0,
                    isNext: next?.id == lesson.id,
                    onTap: () => _open(lesson),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.lesson,
    required this.stars,
    required this.isNext,
    required this.onTap,
  });
  final Lesson lesson;
  final int stars;
  final bool isNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = stars > 0;
    return Semantics(
      button: true,
      label: '${lesson.title}. ${lesson.blurb}. ${done ? '$stars of 3 stars' : isNext ? 'Up next' : 'Not started'}',
      excludeSemantics: true,
      child: Material(
        color: isNext ? c.accentSoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: isNext ? c.accent : c.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lesson.title,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink)),
                    const SizedBox(height: 2),
                    Text(isNext ? 'Up next · ${lesson.blurb}' : lesson.blurb,
                        style: TextStyle(fontSize: 13, color: c.muted)),
                  ],
                ),
              ),
              if (done)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 1; i <= 3; i++)
                    Icon(i <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 20, color: i <= stars ? const Color(0xFFE8A317) : c.line),
                ])
              else
                Icon(Icons.chevron_right_rounded, color: c.muted),
            ]),
          ),
        ),
      ),
    );
  }
}
