# Chess

A free chess app for Android: learn from the first move, solve puzzles, replay famous games, and play bots that adapt to you.

- **Free.** No ads, no subscription, no accounts, no in-app purchases.
- **Offline.** Everything works without internet, except the optional Live matches screen, which reads public Lichess broadcasts (and can be switched off in Settings). The chess engine ([Stockfish](https://stockfishchess.org)) runs on your phone.
- **Private.** Nothing is collected and nothing leaves your phone. See [the privacy policy](docs/privacy.html).
- **Six languages for the menus:** English, Hindi, Spanish, Portuguese, Russian, Indonesian. (Lessons, puzzles and champion notes are English for now; help with translations is welcome.)
- **Accessible:** dark mode, high-contrast board, colour choices, text follows your phone's size setting.

## What is inside

| Part | What it does |
| --- | --- |
| Learn | Four stages of short lessons, from how the pieces move to champion games. "Find your level" lets you skip what you know. |
| Puzzles | About 3,000 puzzles from the Lichess puzzle database (CC0), with free hints. |
| Champions | Replay games by Morphy, Anderssen, Lasker, Fischer and Kasparov and guess the move. |
| Play a bot | Maya adapts to your level, or pick a fixed level. |
| Review | Every move of a finished game explained in plain words, with what-if tries. |

## Build

You need Flutter (3.50 or newer). On Windows, keep the SDK and caches wherever you have space.

```
flutter pub get
flutter test
flutter run                      # debug on a phone or emulator
flutter build appbundle --release   # needs your own upload key, see below
```

### Signing

Create an upload key once and keep it private (never commit it):

```
keytool -genkey -v -keystore upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties`:

```
storeFile=C:/path/to/upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

`android/key.properties` and key files are git-ignored. Without them, release builds are signed with the debug key (fine for testing, not for the store).

### Updating the puzzle set

`dart run tool/pick_puzzles.dart <lichess_db_puzzle.csv>` picks puzzles for `assets/puzzles/puzzles.csv`.

## Licence

GPL-3.0-or-later, see [LICENSE](LICENSE). Stockfish is GPL-3.0 as well. Chess piece sets come from the chessground package (see its licences). Puzzles are from the Lichess database (CC0).