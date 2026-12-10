import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_pray/app_state.dart';
import 'package:just_pray/main.dart';
import 'package:just_pray/quran.dart';
import 'package:just_pray/quran_data.dart';
import 'package:just_pray/quran_reader.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final file = File(Quran.asset).readAsStringSync();
  final quran = Quran.parse(file);

  test('every verse the reader shows is the published text, letter for letter', () {
    final published = [
      for (final line in file.split('\n'))
        if (line.split('|') case [final s, final v, final text]) (int.parse(s), int.parse(v), text),
    ];
    expect(published, hasLength(6236));
    final shown = [
      for (var p = 1; p <= Quran.pages; p++)
        for (final part in quran.page(p))
          for (final v in part.verses)
            (
              v.surah,
              v.number,
              v.number == 1 && Quran.hasBasmala(v.surah) ? '${quran.basmalaOf(v.surah)} ${v.text}' : v.text,
            ),
    ];
    expect(shown, published);
  });

  test('the notice Tanzil asks for is still in the file', () {
    expect(file, contains('Tanzil Quran Text (Uthmani, Version 1.1)'));
    expect(file, contains('CHANGING IT IS NOT ALLOWED'));
  });

  test('each surah has its verses, and a basmala but for Al-Fatihah and At-Tawbah', () {
    expect(Surah.all, hasLength(114));
    for (final s in Surah.all) {
      expect(quran.versesOf(s.number), hasLength(s.verses), reason: s.en);
      expect(quran.versesOf(s.number).map((v) => v.number), List.generate(s.verses, (i) => i + 1));
      final basmala = quran.basmalaOf(s.number);
      expect(basmala?.split(' ').length, s.number == 1 || s.number == 9 ? isNull : 4, reason: s.en);
    }
    expect(quran.versesOf(1).first.text.split(' '), hasLength(4)); // the basmala, as a verse
  });

  test('pages and juz are where the Madinah mushaf has them', () {
    expect(pageStarts, hasLength(Quran.pages));
    expect(Surah.all[0].page, 1);
    expect(Surah.all[1].page, 2);
    expect(Surah.all[17].page, 293); // Al-Kahf
    expect(Surah.all[35].page, 440); // Ya-Sin
    expect(Surah.all[66].page, 562); // Al-Mulk
    expect(Surah.all[113].page, 604);
    expect(Quran.juzOf(1), 1);
    expect(Quran.juzOf(22), 2);
    expect(Quran.juzOf(562), 29);
    expect(Quran.juzOf(582), 30);
    expect(Quran.surahsOn(604), (Surah.all[111], Surah.all[113]));
    expect(Quran.surahsOn(562), (Surah.all[66], Surah.all[66]));
    expect(quran.page(604).map((p) => p.surah.number), [112, 113, 114]);
  });

  test('a surah can be found by number or by its name in any of the languages', () {
    expect(Surah.search('67').single.en, 'Al-Mulk');
    expect(Surah.search('มุลก์').single.number, 67);
    expect(Surah.search('MULK').single.number, 67);
    expect(Surah.search('الملك').single.number, 67);
    expect(Surah.search('zzz'), isEmpty);
    expect(Surah.search(' '), hasLength(114));
  });

  group('on screen', () {
    setUpAll(() async {
      await initializeDateFormatting();
      for (final (family, path) in [
        ('AmiriQuran', 'assets/fonts/AmiriQuran-Regular.ttf'),
        ('LINESeedSansTH', 'assets/fonts/LINESeedSansTH_A_Bd.ttf'),
      ]) {
        final font = FontLoader(family);
        font.addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
        await font.load();
      }
    });

    Future<AppState> start(WidgetTester tester, Map<String, Object> prefs, {Size size = const Size(390, 844)}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      tester.platformDispatcher.localesTestValue = const [Locale('en')];
      SharedPreferences.setMockInitialValues(prefs);
      final state = await AppState.load();
      await tester.runAsync(Quran.load);
      await tester.pumpWidget(JustPrayApp(state: state));
      await tester.pump();
      return state;
    }

    Future<void> run(WidgetTester tester) async {
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    testWidgets('it opens with no location, finds a surah, turns pages and remembers', (tester) async {
      final state = await start(tester, {});
      await tester.tap(find.text('Quran'));
      await run(tester);
      expect(find.text('Al-Faatiha'), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
      await tester.enterText(find.byType(CupertinoSearchTextField), 'mulk');
      await tester.pump();
      await tester.tap(find.text('Al-Mulk'));
      await run(tester);
      expect(find.text('Juz 29 · Page 562'), findsOneWidget);
      expect(state.quranPage, 562);

      await tester.tap(find.text('Bookmark'));
      await tester.pump();
      expect(state.quranMarks, [562]);

      // the next page is to the left, so it comes with a swipe to the right
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await run(tester);
      expect(state.quranPage, 563);
      expect(find.text('Bookmark'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Reading'));
      await run(tester);
      await tester.tap(find.byType(CupertinoSwitch).first);
      await run(tester);
      expect(state.quranLarge, isTrue);
      expect(find.byType(CupertinoSlider), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final size in const [Size(320, 568), Size(390, 844), Size(402, 874), Size(412, 915), Size(820, 1180)]) {
      testWidgets('every page lays out, and fits a usual phone, at $size', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var scrolling = 0;
        final sizes = <double?>{};
        for (var p = 1; p <= Quran.pages; p += size.width > 320 && size.width < 500 ? 1 : 25) {
          await tester.pumpWidget(
            CupertinoApp(
              home: SafeArea(
                child: SizedBox(
                  height: size.height - 190,
                  child: QuranPage(key: ValueKey(p), quran: quran, page: p),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: 'page $p');
          final drawn = [for (final t in tester.widgetList<RichText>(find.byType(RichText))) t.text.toPlainText()]
              .join('\n')
              .replaceAll('\u00A0', ' ');
          for (final part in quran.page(p)) {
            expect(drawn, contains(part.verses.map((v) => '${v.text} \u06DD${Quran.digits(v.number)}').join(' ')));
          }
          sizes.add(tester.widgetList<RichText>(find.byType(RichText)).last.text.style?.fontSize);
          final view = tester.state<ScrollableState>(find.byType(Scrollable).first);
          if (view.position.maxScrollExtent > 0) scrolling++;
        }
        expect(sizes, hasLength(1), reason: 'the text is one size throughout');
        // at the smallest text a page may be taller than a small phone, but not a usual one
        if (size.width > 320) expect(scrolling, 0);
      });
    }
  });
}
