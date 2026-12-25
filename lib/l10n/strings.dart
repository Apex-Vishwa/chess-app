import 'package:material_ui/material_ui.dart';

/// Launch languages, in the order of the columns in [_table].
class AppLanguage {
  const AppLanguage(this.code, this.nativeName);
  final String code;
  final String nativeName;
}

const appLanguages = [
  AppLanguage('en', 'English'),
  AppLanguage('hi', 'हिन्दी'),
  AppLanguage('es', 'Español'),
  AppLanguage('pt', 'Português'),
  AppLanguage('ru', 'Русский'),
  AppLanguage('id', 'Bahasa Indonesia'),
];

List<Locale> get supportedAppLocales => [for (final l in appLanguages) Locale(l.code)];

/// Every key of the translated text, one list per key: English first, then
/// the other launch languages in the order of [appLanguages].
///
/// Only the menus, settings and navigation are translated so far. Lesson text,
/// puzzle notes and champion notes are still English and are translated in a
/// later pass. A native speaker should read each language before release.
const Map<String, List<String>> _table = {
  'tagline': [
    'Free, offline, no ads.',
    'मुफ़्त, ऑफ़लाइन, बिना विज्ञापन।',
    'Gratis, sin conexión, sin anuncios.',
    'Grátis, offline, sem anúncios.',
    'Бесплатно, без интернета, без рекламы.',
    'Gratis, offline, tanpa iklan.',
  ],
  'continueGame': [
    'Continue your game',
    'अपना खेल जारी रखें',
    'Continúa tu partida',
    'Continue sua partida',
    'Продолжить партию',
    'Lanjutkan permainanmu',
  ],
  'movesPlayed': [
    '{n} moves played',
    '{n} चालें चली गईं',
    '{n} jugadas hechas',
    '{n} lances feitos',
    'Ходов сыграно: {n}',
    '{n} langkah dimainkan',
  ],
  'againstBot': [
    'against {name}',
    '{name} के खिलाफ',
    'contra {name}',
    'contra {name}',
    'против {name}',
    'melawan {name}',
  ],
  'whiteToMove': [
    'White to move',
    'सफ़ेद की चाल',
    'Juegan blancas',
    'Brancas jogam',
    'Ход белых',
    'Giliran Putih',
  ],
  'blackToMove': [
    'Black to move',
    'काले की चाल',
    'Juegan negras',
    'Pretas jogam',
    'Ход чёрных',
    'Giliran Hitam',
  ],
  'learnStart': [
    'Learn to play',
    'खेलना सीखें',
    'Aprende a jugar',
    'Aprenda a jogar',
    'Учиться играть',
    'Belajar bermain',
  ],
  'learnStartSub': [
    'Short lessons, from the very first move',
    'छोटे पाठ, पहली चाल से',
    'Lecciones cortas, desde el primer movimiento',
    'Lições curtas, desde o primeiro lance',
    'Короткие уроки, начиная с самого первого хода',
    'Pelajaran singkat, mulai dari langkah pertama',
  ],
  'learnContinue': [
    'Continue learning',
    'सीखना जारी रखें',
    'Sigue aprendiendo',
    'Continue aprendendo',
    'Продолжить обучение',
    'Lanjutkan belajar',
  ],
  'learnContinueSub': [
    'Pick up where you left off',
    'जहाँ छोड़ा था वहीं से शुरू करें',
    'Retoma donde lo dejaste',
    'Continue de onde parou',
    'Продолжайте с того места, где остановились',
    'Lanjutkan dari tempat terakhir',
  ],
  'puzzles': [
    'Puzzles',
    'पहेलियाँ',
    'Problemas',
    'Quebra-cabeças',
    'Задачи',
    'Teka-teki',
  ],
  'puzzlesSub': [
    'Find the best move. Hints are free',
    'सबसे अच्छी चाल खोजें। संकेत मुफ़्त हैं',
    'Encuentra la mejor jugada. Las pistas son gratis',
    'Encontre o melhor lance. As dicas são grátis',
    'Найдите лучший ход. Подсказки бесплатны',
    'Temukan langkah terbaik. Petunjuk gratis',
  ],
  'champions': [
    'Champions',
    'चैंपियन',
    'Campeones',
    'Campeões',
    'Чемпионы',
    'Juara',
  ],
  'championsSub': [
    'Replay famous games and guess the move',
    'मशहूर खेल दोबारा देखें और चाल का अनुमान लगाएँ',
    'Repite partidas famosas y adivina la jugada',
    'Reveja partidas famosas e adivinhe o lance',
    'Повторите знаменитые партии и угадайте ход',
    'Putar ulang pertandingan terkenal dan tebak langkahnya',
  ],
  'playBot': [
    'Play a bot',
    'बॉट के साथ खेलें',
    'Juega contra un bot',
    'Jogue contra um bot',
    'Играть с ботом',
    'Main lawan bot',
  ],
  'playBotSub': [
    'Maya adapts to you, or pick a level',
    'माया आपके हिसाब से ढलती है, या स्तर चुनें',
    'Maya se adapta a ti, o elige un nivel',
    'A Maya se adapta a você, ou escolha um nível',
    'Майя подстраивается под вас, или выберите уровень',
    'Maya menyesuaikan diri denganmu, atau pilih level',
  ],
  'passPlay': [
    'Pass and play',
    'बारी-बारी से खेलें',
    'Dos jugadores',
    'Dois jogadores',
    'Вдвоём на одном телефоне',
    'Main berdua',
  ],
  'passPlaySub': [
    'Two players, one phone',
    'दो खिलाड़ी, एक फ़ोन',
    'Dos jugadores, un teléfono',
    'Dois jogadores, um celular',
    'Два игрока, один телефон',
    'Dua pemain, satu ponsel',
  ],
  'reviewLast': [
    'Review your last game',
    'अपना पिछला खेल देखें',
    'Revisa tu última partida',
    'Revise sua última partida',
    'Разобрать последнюю партию',
    'Tinjau permainan terakhirmu',
  ],
  'reviewLastSub': [
    'See every move explained in plain words',
    'हर चाल सरल शब्दों में समझें',
    'Mira cada jugada explicada con palabras sencillas',
    'Veja cada lance explicado em palavras simples',
    'Каждый ход объяснён простыми словами',
    'Lihat setiap langkah dijelaskan dengan kata sederhana',
  ],
  'findLevel': [
    'Find your level',
    'अपना स्तर जानें',
    'Descubre tu nivel',
    'Descubra seu nível',
    'Узнайте свой уровень',
    'Temukan levelmu',
  ],
  'findLevelSub': [
    'A few quick questions, to skip what you know',
    'कुछ छोटे सवाल, ताकि जो आप जानते हैं उसे छोड़ सकें',
    'Unas preguntas rápidas para saltarte lo que ya sabes',
    'Algumas perguntas rápidas para pular o que você já sabe',
    'Несколько быстрых вопросов, чтобы пропустить знакомое',
    'Beberapa pertanyaan singkat untuk melewati yang sudah kamu tahu',
  ],
  'settings': [
    'Settings',
    'सेटिंग्स',
    'Ajustes',
    'Configurações',
    'Настройки',
    'Pengaturan',
  ],
  'appearance': [
    'Appearance',
    'रूप-रंग',
    'Apariencia',
    'Aparência',
    'Оформление',
    'Tampilan',
  ],
  'themeMode': [
    'Colours',
    'रंग',
    'Colores',
    'Cores',
    'Цвета',
    'Warna',
  ],
  'themeSystem': [
    'Match my phone',
    'फ़ोन के अनुसार',
    'Igual que el teléfono',
    'Igual ao celular',
    'Как в телефоне',
    'Ikuti ponsel',
  ],
  'themeLight': [
    'Light',
    'हल्का',
    'Claro',
    'Claro',
    'Светлая',
    'Terang',
  ],
  'themeDark': [
    'Dark',
    'गहरा',
    'Oscuro',
    'Escuro',
    'Тёмная',
    'Gelap',
  ],
  'language': [
    'Language',
    'भाषा',
    'Idioma',
    'Idioma',
    'Язык',
    'Bahasa',
  ],
  'board': [
    'Board',
    'बोर्ड',
    'Tablero',
    'Tabuleiro',
    'Доска',
    'Papan',
  ],
  'pieces': [
    'Pieces',
    'मोहरे',
    'Piezas',
    'Peças',
    'Фигуры',
    'Bidak',
  ],
  'haptics': [
    'Vibrate on moves',
    'चाल चलने पर कंपन',
    'Vibrar al mover',
    'Vibrar ao mover',
    'Вибрация при ходах',
    'Getar saat melangkah',
  ],
  'boardWalnut': ['Walnut', 'अखरोट', 'Nogal', 'Nogueira', 'Орех', 'Kenari'],
  'boardGreen': ['Green', 'हरा', 'Verde', 'Verde', 'Зелёная', 'Hijau'],
  'boardBlue': ['Blue', 'नीला', 'Azul', 'Azul', 'Синяя', 'Biru'],
  'boardGrey': ['Grey', 'धूसर', 'Gris', 'Cinza', 'Серая', 'Abu-abu'],
  'boardContrast': [
    'High contrast',
    'ऊँचा कंट्रास्ट',
    'Alto contraste',
    'Alto contraste',
    'Высокий контраст',
    'Kontras tinggi',
  ],
  'about': [
    'Free and open source. No ads, no accounts, nothing leaves your phone.',
    'मुफ़्त और ओपन सोर्स। कोई विज्ञापन नहीं, कोई खाता नहीं, आपके फ़ोन से कुछ बाहर नहीं जाता।',
    'Gratis y de código abierto. Sin anuncios, sin cuentas, nada sale de tu teléfono.',
    'Grátis e de código aberto. Sem anúncios, sem contas, nada sai do seu celular.',
    'Бесплатное приложение с открытым кодом. Без рекламы и аккаунтов, ничего не покидает телефон.',
    'Gratis dan sumber terbuka. Tanpa iklan, tanpa akun, tidak ada yang keluar dari ponselmu.',
  ],
};

/// Looks up [key] for [code] (a language code). Falls back to English.
String translate(String key, String code, {Map<String, Object> args = const {}}) {
  final row = _table[key];
  if (row == null) return key;
  final i = appLanguages.indexWhere((l) => l.code == code);
  var text = row[i < 0 ? 0 : i];
  args.forEach((k, v) => text = text.replaceAll('{$k}', '$v'));
  return text;
}

/// Every key, for tests.
Iterable<String> get translationKeys => _table.keys;
int get translationColumns => appLanguages.length;
List<String> translationRow(String key) => _table[key]!;

extension TranslateContext on BuildContext {
  /// Text for [key] in the app's current language.
  String tr(String key, {Map<String, Object> args = const {}}) =>
      translate(key, Localizations.localeOf(this).languageCode, args: args);
}
