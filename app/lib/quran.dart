// The Quran: the Tanzil Project's Uthmani text, kept exactly as published, by the pages of the
// Madinah mushaf.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'quran_data.dart';

class Surah {
  const Surah._(this.number, this.verses, this.ar, this.en, this.th);
  final int number;
  final int verses;
  final String ar, en, th;

  String name({required bool thai}) => thai ? th : en;

  static final List<Surah> all = [
    for (final (i, (verses, ar, en, th)) in surahData.indexed) Surah._(i + 1, verses, ar, en, th),
  ];

  /// The page it begins on.
  int get page => Quran.pageOf(number, 1);

  /// Every surah whose number or name has [text] in it.
  static List<Surah> search(String text) {
    final q = text.trim().toLowerCase();
    if (q.isEmpty) return all;
    final n = int.tryParse(q);
    if (n != null) return all.where((s) => '${s.number}'.startsWith('$n')).toList();
    return all.where((s) => s.th.contains(q) || s.en.toLowerCase().contains(q) || s.ar.contains(q)).toList();
  }
}

class Verse {
  const Verse(this.surah, this.number, this.text);
  final int surah, number;

  /// As published, but for the basmala that opens a surah's first verse: see [Quran.basmala].
  final String text;
}

/// Verses of one surah on one page.
class QuranPart {
  QuranPart(this.surah, this.verses);
  final Surah surah;
  final List<Verse> verses;

  bool get isStart => verses.first.number == 1;
}

class Quran {
  Quran._(this._verses);

  static const pages = 604;
  static const asset = 'assets/quran/quran-uthmani.txt';

  /// The verses of each surah.
  final List<List<Verse>> _verses;

  static Future<Quran>? _loading;
  static Future<Quran> load() => _loading ??= rootBundle
      .load(asset)
      .then((d) => Quran.parse(utf8.decode(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes))));

  /// Reads Tanzil's "surah|verse|text" lines, up to the copyright notice at the end.
  @visibleForTesting
  static Quran parse(String file) {
    final verses = [for (final _ in surahData) <Verse>[]];
    for (final line in const LineSplitter().convert(file)) {
      final parts = line.split('|');
      if (parts.length != 3) continue;
      final surah = int.parse(parts[0]), number = int.parse(parts[1]);
      var text = parts[2];
      if (number == 1) text = text.substring(basmala(surah, text).length).trimLeft();
      verses[surah - 1].add(Verse(surah, number, text));
      if (number == 1 && hasBasmala(surah)) _basmalas[surah] = basmala(surah, parts[2]);
    }
    return Quran._(verses);
  }

  static final _basmalas = <int, String>{};

  /// Whether [surah] opens with a basmala that isn't itself a verse: in Al-Fatihah it is one,
  /// and At-Tawbah has none.
  static bool hasBasmala(int surah) => surah != 1 && surah != 9;

  /// The basmala at the start of [first], the text of [surah]'s first verse in the file: its
  /// first four words.
  static String basmala(int surah, String first) => hasBasmala(surah) ? first.split(' ').take(4).join(' ') : '';

  String? basmalaOf(int surah) => _basmalas[surah];

  List<Verse> versesOf(int surah) => _verses[surah - 1];

  static int _compare((int, int) a, (int, int) b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2;

  /// The page (from 1) that a verse is on.
  static int pageOf(int surah, int verse) => pageStarts.lastIndexWhere((p) => _compare(p, (surah, verse)) <= 0) + 1;

  /// The juz (from 1) that [page] begins in.
  static int juzOf(int page) => juzStarts.lastIndexWhere((j) => _compare(j, pageStarts[page - 1]) <= 0) + 1;

  /// The surahs on [page], first and last.
  static (Surah, Surah) surahsOn(int page) {
    final first = pageStarts[page - 1].$1;
    if (page == pages) return (Surah.all[first - 1], Surah.all.last);
    final (next, verse) = pageStarts[page];
    return (Surah.all[first - 1], Surah.all[(verse == 1 ? next - 1 : next) - 1]);
  }

  List<QuranPart> page(int page) {
    final (first, last) = surahsOn(page);
    bool here(Verse v) =>
        _compare(pageStarts[page - 1], (v.surah, v.number)) <= 0 &&
        (page == pages || _compare((v.surah, v.number), pageStarts[page]) < 0);
    return [
      for (var s = first.number; s <= last.number; s++)
        if (versesOf(s).where(here).toList() case final verses when verses.isNotEmpty)
          QuranPart(Surah.all[s - 1], verses),
    ];
  }

  /// [n] in the digits the mushaf uses.
  static String digits(int n) => '$n'.split('').map((c) => '٠١٢٣٤٥٦٧٨٩'[int.parse(c)]).join();
}
