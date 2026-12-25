import 'package:chess_app/main.dart';
import 'package:chessground/chessground.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home opens a new pass-and-play game with the board', (tester) async {
    await tester.pumpWidget(const ChessApp());
    await tester.pumpAndSettle();

    expect(find.text('Pass and play'), findsOneWidget);
    // No saved game in a fresh install (and storage errors never block the app).
    expect(find.text('Continue your game'), findsNothing);

    await tester.ensureVisible(find.text('Pass and play'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pass and play'));
    await tester.pumpAndSettle();

    expect(find.byType(Chessboard), findsOneWidget);
    expect(find.text('White to move'), findsOneWidget);
    expect(find.text('Moves appear here'), findsOneWidget);
    // Nothing to undo yet.
    expect(find.text('Undo'), findsOneWidget);
  });
}
