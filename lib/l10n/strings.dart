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

List<Locale> get supportedAppLocales => [
  for (final l in appLanguages) Locale(l.code),
];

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
  'themeMode': ['Colours', 'रंग', 'Colores', 'Cores', 'Цвета', 'Warna'],
  'themeSystem': [
    'Match my phone',
    'फ़ोन के अनुसार',
    'Igual que el teléfono',
    'Igual ao celular',
    'Как в телефоне',
    'Ikuti ponsel',
  ],
  'themeLight': ['Light', 'हल्का', 'Claro', 'Claro', 'Светлая', 'Terang'],
  'themeDark': ['Dark', 'गहरा', 'Oscuro', 'Escuro', 'Тёмная', 'Gelap'],
  'language': ['Language', 'भाषा', 'Idioma', 'Idioma', 'Язык', 'Bahasa'],
  'board': ['Board', 'बोर्ड', 'Tablero', 'Tabuleiro', 'Доска', 'Papan'],
  'pieces': ['Pieces', 'मोहरे', 'Piezas', 'Peças', 'Фигуры', 'Bidak'],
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
  'backdrop': ['Background', 'पृष्ठभूमि', 'Fondo', 'Fundo', 'Фон', 'Latar'],
  'bgPlain': ['Plain', 'सादा', 'Liso', 'Liso', 'Однотонный', 'Polos'],
  'tabFamous': ['Famous games', 'मशहूर खेल', 'Partidas famosas', 'Partidas famosas', 'Знаменитые партии', 'Partai terkenal'],
  'tabLive': ['Live (online)', 'लाइव (ऑनलाइन)', 'En vivo (online)', 'Ao vivo (online)', 'Онлайн-трансляции', 'Langsung (online)'],
  'liveIntro': [
    'Watch top matches move by move. This is the only part of the app that uses the internet.',
    'शीर्ष मुकाबले चाल दर चाल देखें। ऐप का सिर्फ़ यही हिस्सा इंटरनेट इस्तेमाल करता है।',
    'Mira las mejores partidas jugada a jugada. Es la única parte de la app que usa internet.',
    'Veja as melhores partidas lance a lance. É a única parte do app que usa internet.',
    'Смотрите лучшие партии ход за ходом. Только этот раздел использует интернет.',
    'Tonton pertandingan top langkah demi langkah. Hanya bagian ini yang memakai internet.',
  ],
  'liveNow': ['Live now · updates by itself', 'अभी लाइव · अपने आप अपडेट', 'En vivo · se actualiza solo', 'Ao vivo · atualiza sozinho', 'Идёт сейчас · обновляется само', 'Sedang berlangsung · diperbarui otomatis'],
  'liveFinished': ['Finished', 'समाप्त', 'Terminada', 'Encerrada', 'Завершено', 'Selesai'],
  'liveUpcoming': ['Not started yet', 'अभी शुरू नहीं हुआ', 'Aún no empieza', 'Ainda não começou', 'Ещё не началось', 'Belum dimulai'],
  'liveNoneLive': [
    'No games are live right now. Here are recent broadcasts you can still replay.',
    'अभी कोई खेल लाइव नहीं है। ये हाल के प्रसारण हैं जिन्हें आप देख सकते हैं।',
    'Ahora no hay partidas en vivo. Aquí tienes transmisiones recientes.',
    'Nenhuma partida ao vivo agora. Veja transmissões recentes.',
    'Сейчас нет прямых трансляций. Вот недавние.',
    'Tidak ada pertandingan langsung saat ini. Berikut siaran terbaru.',
  ],
  'liveOffHead': ['You are offline', 'आप ऑफ़लाइन हैं', 'Sin conexión', 'Você está offline', 'Нет подключения', 'Kamu sedang offline'],
  'liveOffText': [
    'Live matches need the internet. Everything else in the app works without it.',
    'लाइव मुकाबलों के लिए इंटरनेट चाहिए। ऐप का बाकी सब कुछ बिना इंटरनेट चलता है।',
    'Las partidas en vivo necesitan internet. Todo lo demás funciona sin conexión.',
    'As partidas ao vivo precisam de internet. O resto do app funciona sem ela.',
    'Для трансляций нужен интернет. Всё остальное работает без него.',
    'Pertandingan langsung butuh internet. Fitur lain tetap jalan tanpa internet.',
  ],
  'liveTryAgain': ['Try again', 'फिर कोशिश करें', 'Reintentar', 'Tentar de novo', 'Повторить', 'Coba lagi'],
  'liveReplay': ['Replay famous games instead', 'इसके बजाय मशहूर खेल देखें', 'Repetir partidas famosas', 'Rever partidas famosas', 'Лучше разобрать знаменитые партии', 'Putar ulang partai terkenal'],
  'liveDisabledHead': ['Live matches are off', 'लाइव मुकाबले बंद हैं', 'Partidas en vivo desactivadas', 'Partidas ao vivo desativadas', 'Трансляции выключены', 'Pertandingan langsung mati'],
  'liveDisabledText': [
    'The app is not using the internet. Turn Live matches on in Settings to watch.',
    'ऐप इंटरनेट इस्तेमाल नहीं कर रहा। देखने के लिए सेटिंग्स में लाइव मुकाबले चालू करें।',
    'La app no usa internet. Activa las partidas en vivo en Ajustes para verlas.',
    'O app não usa internet. Ative as partidas ao vivo nas Configurações.',
    'Приложение не использует интернет. Включите трансляции в настройках.',
    'Aplikasi tidak memakai internet. Aktifkan pertandingan langsung di Pengaturan.',
  ],
  'liveCredit': [
    "Live moves come from Lichess's free public broadcasts. No account and no ads.",
    'लाइव चालें Lichess के मुफ़्त सार्वजनिक प्रसारण से आती हैं। कोई खाता नहीं, कोई विज्ञापन नहीं।',
    'Las jugadas vienen de las transmisiones públicas y gratuitas de Lichess. Sin cuenta ni anuncios.',
    'Os lances vêm das transmissões públicas e gratuitas do Lichess. Sem conta e sem anúncios.',
    'Ходы берутся из бесплатных публичных трансляций Lichess. Без аккаунта и рекламы.',
    'Langkah langsung berasal dari siaran publik gratis Lichess. Tanpa akun dan iklan.',
  ],
  'liveToMove': ['to move', 'चाल बाकी', 'le toca', 'a jogar', 'ход', 'giliran'],
  'liveOtherGames': ['Other games in this round', 'इस राउंड के अन्य खेल', 'Otras partidas de esta ronda', 'Outras partidas desta rodada', 'Другие партии тура', 'Pertandingan lain di ronde ini'],
  'liveNoGames': ['No games have started in this round yet.', 'इस राउंड में अभी कोई खेल शुरू नहीं हुआ।', 'Aún no hay partidas en esta ronda.', 'Ainda não há partidas nesta rodada.', 'В этом туре ещё нет партий.', 'Belum ada pertandingan di ronde ini.'],
  'liveFollowing': ['Following the live move', 'लाइव चाल देख रहे हैं', 'Siguiendo la última jugada', 'Acompanhando o último lance', 'Слежу за последним ходом', 'Mengikuti langkah terbaru'],
  'liveGoLive': ['Jump to the latest move', 'आख़िरी चाल पर जाएँ', 'Ir a la última jugada', 'Ir ao último lance', 'К последнему ходу', 'Ke langkah terbaru'],
  'liveSetting': ['Live matches', 'लाइव मुकाबले', 'Partidas en vivo', 'Partidas ao vivo', 'Онлайн-трансляции', 'Pertandingan langsung'],
  'liveSettingSub': [
    'Only the Live screen goes online. Turn off and the app never uses the internet.',
    'सिर्फ़ लाइव स्क्रीन ऑनलाइन जाती है। बंद करने पर ऐप कभी इंटरनेट इस्तेमाल नहीं करता।',
    'Solo la pantalla En vivo usa internet. Si lo apagas, la app nunca la usa.',
    'Só a tela Ao vivo usa internet. Desligado, o app nunca a usa.',
    'Только экран трансляций выходит в сеть. Выключите — и приложение не использует интернет.',
    'Hanya layar Langsung yang online. Matikan dan aplikasi tidak pernah memakai internet.',
  ],
  'internet': ['Internet', 'इंटरनेट', 'Internet', 'Internet', 'Интернет', 'Internet'],
  'bgMono': ['Black and white', 'काला और सफ़ेद', 'Blanco y negro', 'Preto e branco', 'Чёрно-белый', 'Hitam putih'],
  'bgBold': [
    'Bold',
    'गहरा',
    'Intenso',
    'Intenso',
    'Яркий',
    'Tegas',
  ],
  'bgGlow': [
    'Soft glow',
    'हल्की चमक',
    'Brillo suave',
    'Brilho suave',
    'Мягкое свечение',
    'Cahaya lembut',
  ],
  'bgWash': [
    'Gradient',
    'ग्रेडिएंट',
    'Degradado',
    'Degradê',
    'Градиент',
    'Gradasi',
  ],
  'bgChecks': [
    'Chequered',
    'चौखाने',
    'Cuadros',
    'Xadrez',
    'Клетки',
    'Kotak-kotak',
  ],
  'navHome': ['Home', 'होम', 'Inicio', 'Início', 'Главная', 'Beranda'],
  'navLearn': ['Learn', 'सीखें', 'Aprender', 'Aprender', 'Учиться', 'Belajar'],
  'navPlay': ['Play', 'खेलें', 'Jugar', 'Jogar', 'Играть', 'Main'],
  'navChampions': ['Champions', 'चैम्पियन', 'Campeones', 'Campeões', 'Чемпионы', 'Juara'],
  'navSettings': ['Settings', 'सेटिंग्स', 'Ajustes', 'Ajustes', 'Настройки', 'Pengaturan'],
  'readyTitle': ['Ready when you are', 'जब आप तैयार हों', 'Listo cuando tú lo estés', 'Pronto quando você estiver', 'Начнём, когда будете готовы', 'Siap kapan pun kamu siap'],
  'readySub': [
    'Pick up where you left off, or just play.',
    'जहाँ छोड़ा था वहीं से शुरू करें, या बस खेलें।',
    'Sigue donde lo dejaste, o simplemente juega.',
    'Continue de onde parou, ou apenas jogue.',
    'Продолжите с того места, где остановились, или просто играйте.',
    'Lanjutkan dari terakhir, atau langsung main.',
  ],
  'resume': ['Resume', 'जारी रखें', 'Reanudar', 'Retomar', 'Продолжить', 'Lanjut'],
  'start': ['Start', 'शुरू करें', 'Empezar', 'Começar', 'Начать', 'Mulai'],
  'continueBtn': ['Continue', 'जारी रखें', 'Continuar', 'Continuar', 'Продолжить', 'Lanjutkan'],
  'lessonsDone': [
    '{a} of {b} lessons done',
    '{b} में से {a} पाठ पूरे',
    '{a} de {b} lecciones hechas',
    '{a} de {b} lições feitas',
    'Пройдено уроков: {a} из {b}',
    '{a} dari {b} pelajaran selesai',
  ],
  'yourPath': ['Your path', 'आपका रास्ता', 'Tu camino', 'Seu caminho', 'Ваш путь', 'Jalurmu'],
  'pathSub': [
    'Four stages, from first moves to champion games. Every stage is open, so jump ahead whenever you like.',
    'चार चरण, पहली चाल से चैम्पियन के खेलों तक। हर चरण खुला है, जब चाहें आगे बढ़ें।',
    'Cuatro etapas, desde las primeras jugadas hasta partidas de campeones. Todo está abierto, salta cuando quieras.',
    'Quatro etapas, dos primeiros lances às partidas de campeões. Tudo está aberto, pule quando quiser.',
    'Четыре этапа, от первых ходов до партий чемпионов. Всё открыто, переходите вперёд, когда захотите.',
    'Empat tahap, dari langkah pertama hingga partai juara. Semua terbuka, lompat kapan saja.',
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
String translate(
  String key,
  String code, {
  Map<String, Object> args = const {},
}) {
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
