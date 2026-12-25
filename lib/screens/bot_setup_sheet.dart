import 'dart:math';

import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_setup.dart';
import '../theme.dart';

/// Bottom sheet to choose the opponent and colour. Returns the setup, or null
/// if the person closes it.
Future<GameSetup?> showBotSetupSheet(BuildContext context) {
  return showModalBottomSheet<GameSetup>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _BotSetup(),
  );
}

enum _ColorChoice { white, black, random }

class _BotSetup extends StatefulWidget {
  const _BotSetup();

  @override
  State<_BotSetup> createState() => _BotSetupState();
}

class _BotSetupState extends State<_BotSetup> {
  bool _maya = true;
  double _level = 3;
  _ColorChoice _color = _ColorChoice.white;

  void _start() {
    final side = switch (_color) {
      _ColorChoice.white => Side.white,
      _ColorChoice.black => Side.black,
      _ColorChoice.random => Random().nextBool() ? Side.white : Side.black,
    };
    Navigator.pop(
      context,
      GameSetup.bot(
        humanSide: side,
        bot: _maya ? const BotChoice.adaptive() : BotChoice.fixed(_level.round()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Play a bot',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              _Label('Opponent', c),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: true, label: Text('Maya')),
                  ButtonSegment(value: false, label: Text('Pick a level')),
                ],
                selected: {_maya},
                onSelectionChanged: (s) => setState(() => _maya = s.first),
              ),
              const SizedBox(height: 8),
              if (_maya)
                Text(
                  'Maya is a friendly bot. After each game she plays a little stronger or weaker, so your games stay close.',
                  style: TextStyle(fontSize: 14, height: 1.4, color: c.ink2),
                )
              else ...[
                Row(children: [
                  Expanded(
                    child: Slider(
                      min: 1,
                      max: BotChoice.levels.toDouble(),
                      divisions: BotChoice.levels - 1,
                      value: _level,
                      label: 'Level ${_level.round()}',
                      semanticFormatterCallback: (v) =>
                          'Level ${v.round()} of ${BotChoice.levels}',
                      onChanged: (v) => setState(() => _level = v),
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    child: Text('Level ${_level.round()} of ${BotChoice.levels}',
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ]),
                Text(
                  _level.round() == 1
                      ? 'Gentle: makes plenty of mistakes.'
                      : _level.round() == BotChoice.levels
                          ? 'Full strength. Very hard to beat.'
                          : 'Higher levels make fewer mistakes.',
                  style: TextStyle(fontSize: 14, color: c.ink2),
                ),
              ],
              const SizedBox(height: 16),
              _Label('You play', c),
              SegmentedButton<_ColorChoice>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: _ColorChoice.white, label: Text('White')),
                  ButtonSegment(value: _ColorChoice.black, label: Text('Black')),
                  ButtonSegment(value: _ColorChoice.random, label: Text('Random')),
                ],
                selected: {_color},
                onSelectionChanged: (s) => setState(() => _color = s.first),
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: _start,
                child: const Text('Start game'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, this.c);
  final String text;
  final AppColors c;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.02,
                color: c.muted)),
      );
}
