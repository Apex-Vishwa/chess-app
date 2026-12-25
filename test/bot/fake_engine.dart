import 'dart:async';

import 'package:chess_app/bot/bot_player.dart';

/// A scripted stand-in for Stockfish: records what it is sent and answers
/// from [onCommand].
class FakeEngine implements UciEngine {
  FakeEngine({this.onCommand});

  final _controller = StreamController<String>.broadcast();
  final List<String> sent = [];

  /// Called with each command; return lines to emit in reply.
  List<String> Function(String command)? onCommand;

  bool disposed = false;

  @override
  Stream<String> get lines => _controller.stream;

  @override
  void send(String command) {
    sent.add(command);
    final replies = onCommand?.call(command) ?? const <String>[];
    if (replies.isNotEmpty) {
      scheduleMicrotask(() {
        for (final line in replies) {
          _controller.add(line);
        }
      });
    }
  }

  void emit(String line) => _controller.add(line);

  @override
  Future<void> dispose() async {
    disposed = true;
    await _controller.close();
  }
}
