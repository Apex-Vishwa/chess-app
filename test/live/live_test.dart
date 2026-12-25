import 'package:chess_app/live/live_service.dart';
import 'package:chess_app/screens/champion_screens.dart';
import 'package:chess_app/settings/app_settings.dart';
import 'package:chess_app/l10n/strings.dart';
import 'package:chess_app/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _pgn = '''
[Event "Test"]
[White "Gukesh, Dommaraju"]
[Black "Sindarov, Javokhir"]
[Result "*"]
[WhiteElo "2783"]
[WhiteTitle "GM"]

1. e4 { [%clk 1:59:50] } 1... c5 { [%clk 1:59:40] } 2. Nf3 { [%clk 1:59:00] } *

[Event "Test"]
[White "A"]
[Black "B"]
[Result "1-0"]

1. d4 d5 1-0
''';

const _json = '''
{"active":[
 {"tour":{"name":"Past one","info":{"location":"Oslo"}},"round":{"id":"r1","name":"Round 1","ongoing":false,"finished":true}},
 {"tour":{"name":"Live one"},"round":{"id":"r2","name":"Round 2","ongoing":true}}
],"upcoming":[],"past":{"currentPageResults":[
 {"tour":{"name":"Old"},"round":{"id":"r3","name":"Final","finished":true}}]}}
''';

class _Fake implements LiveSource {
  _Fake({this.offline = false});
  final bool offline;
  @override
  Future<List<LiveEvent>> events() async {
    if (offline) throw const LiveOffline();
    return parseEvents(_json);
  }

  @override
  Future<List<LiveGame>> games(String roundId) async {
    if (offline) throw const LiveOffline();
    return parseGames(_pgn);
  }
}

Widget _app(Widget child) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: supportedAppLocales,
      home: child,
    );

void main() {
  test('parses broadcast rounds', () {
    final e = parseEvents(_json);
    expect(e.map((x) => x.roundId), ['r1', 'r2', 'r3']);
    expect(e[1].ongoing, isTrue);
    expect(e[0].location, 'Oslo');
  });

  test('parses games, names, clocks and moves', () {
    final games = parseGames(_pgn);
    expect(games, hasLength(2));
    final g = games.first;
    expect(g.white, 'Dommaraju Gukesh');
    expect(g.whiteTitle, 'GM');
    expect(g.whiteElo, 2783);
    expect(g.sans, ['e4', 'c5', 'Nf3']);
    expect(g.plies, 3);
    expect(g.finished, isFalse);
    expect(g.whiteClock, const Duration(hours: 1, minutes: 59));
    expect(g.blackClock, const Duration(hours: 1, minutes: 59, seconds: 40));
    expect(games[1].finished, isTrue);
    expect(clockText(g.whiteClock), '1:59:00');
    expect(clockText(null), '–');
  });

  setUp(() => AppSettings.instance.liveEnabled = true);

  testWidgets('Live tab lists broadcasts and opens a board', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(ChampionsScreen(liveSource: _Fake())));
    await tester.tap(find.text('Live (online)'));
    await tester.pumpAndSettle();
    expect(find.text('Live one'), findsOneWidget);
    await tester.tap(find.text('Live one'));
    await tester.pumpAndSettle();
    expect(find.text('Dommaraju Gukesh'), findsOneWidget);
    expect(find.text('1. e4'), findsOneWidget);
    // Leave so the refresh timer stops.
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('Live tab shows a friendly offline message', (tester) async {
    await tester.pumpWidget(_app(ChampionsScreen(liveSource: _Fake(offline: true))));
    await tester.tap(find.text('Live (online)'));
    await tester.pumpAndSettle();
    expect(find.text('You are offline'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Replay famous games instead'));
    await tester.pumpAndSettle();
    expect(find.text("Guess the champion's move"), findsOneWidget);
  });

  testWidgets('Live tab never goes online when switched off', (tester) async {
    AppSettings.instance.liveEnabled = false;
    await tester.pumpWidget(_app(ChampionsScreen(liveSource: _ThrowingSource())));
    await tester.tap(find.text('Live (online)'));
    await tester.pumpAndSettle();
    expect(find.text('Live matches are off'), findsOneWidget);
  });
}

class _ThrowingSource implements LiveSource {
  @override
  Future<List<LiveEvent>> events() => throw StateError('must not be called');
  @override
  Future<List<LiveGame>> games(String roundId) => throw StateError('must not be called');
}
