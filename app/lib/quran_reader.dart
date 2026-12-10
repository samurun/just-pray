// Reading the Quran, a page of the mushaf at a time.
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'device.dart';
import 'l10n.dart';
import 'look.dart';
import 'quran.dart';

class QuranReader extends StatefulWidget {
  const QuranReader({super.key, required this.state, required this.page, this.surah});
  final AppState state;

  /// The page it opens on.
  final int page;

  /// The surah it was opened for, which may begin partway down the page.
  final int? surah;

  @override
  State<QuranReader> createState() => _QuranReaderState();
}

class _QuranReaderState extends State<QuranReader> {
  late final _pages = PageController(initialPage: widget.page - 1);
  late int _page = widget.page;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    Device.keepAwake(state.quranAwake);
    // after this frame: the list under this page is listening
    WidgetsBinding.instance.addPostFrameCallback((_) => state.quranPage = _page);
  }

  @override
  void dispose() {
    Device.keepAwake(false);
    _pages.dispose();
    super.dispose();
  }

  void _turned(int index) {
    setState(() => _page = index + 1);
    state.quranPage = _page;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final (first, last) = Quran.surahsOn(_page);
    final name = [first, if (last != first) last].map((x) => x.name(thai: s.th)).join(' – ');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: MediaQuery.platformBrightnessOf(context) == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: ColoredBox(
        color: context.look.paper,
        child: DefaultTextStyle(
          style: TextStyle(fontFamily: kFont, color: context.look.ink, fontSize: 15, decoration: TextDecoration.none),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListenableBuilder(
                  listenable: state,
                  builder: (context, _) => Column(
                    children: [
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            _button(
                              s.back,
                              () => Navigator.of(context).pop(),
                              Icon(CupertinoIcons.chevron_back, size: 20, color: context.look.ink),
                            ),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Column(
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        name,
                                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        s.juzPage(Quran.juzOf(_page), _page),
                                        style: TextStyle(fontSize: 14, color: context.look.inkSoft),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            _button(
                              s.reading,
                              () => _showReadingSheet(context, state),
                              MediaQuery.withNoTextScaling(
                                child: Text.rich(
                                  TextSpan(
                                    text: s.textSizeGlyph,
                                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                                    children: [TextSpan(text: s.textSizeGlyph, style: const TextStyle(fontSize: 14))],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: FutureBuilder(
                          future: Quran.load(),
                          builder: (context, quran) => quran.hasData
                              ? PageView.builder(
                                  controller: _pages,
                                  // the next page is to the left, as in a mushaf
                                  reverse: true,
                                  itemCount: Quran.pages,
                                  onPageChanged: _turned,
                                  itemBuilder: (context, i) => QuranPage(
                                    key: ValueKey(i),
                                    quran: quran.data!,
                                    page: i + 1,
                                    size: state.quranLarge ? state.quranSize : null,
                                    surah: i + 1 == widget.page ? widget.surah : null,
                                  ),
                                )
                              : const SizedBox(),
                        ),
                      ),
                      _footer(context, s),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _button(String label, VoidCallback onTap, Widget child) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: context.look.boxSoft, shape: BoxShape.circle),
        child: child,
      ),
    ),
  );

  Widget _footer(BuildContext context, S s) {
    final marked = state.quranMarks.contains(_page);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Semantics(
                label: s.page(_page),
                excludeSemantics: true,
                child: Text(
                  '$_page / ${Quran.pages}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: context.look.inkSoft, fontFeatures: kTabular),
                ),
              ),
              Semantics(
                button: true,
                selected: marked,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    state.toggleQuranMark(_page);
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Row(
                      children: [
                        Icon(
                          marked ? CupertinoIcons.bookmark_fill : CupertinoIcons.bookmark,
                          size: 18,
                          color: context.look.accent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          marked ? s.bookmarked : s.bookmark,
                          style: TextStyle(fontWeight: FontWeight.w700, color: context.look.accent),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Container(
                height: 6,
                color: context.look.box,
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: _page / Quran.pages,
                  heightFactor: 1,
                  child: ColoredBox(color: context.look.accent),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One page of the Quran: sized to fit the screen, or at [size], scrolling.
class QuranPage extends StatefulWidget {
  const QuranPage({super.key, required this.quran, required this.page, this.size, this.surah});
  final Quran quran;
  final int page;
  final double? size;

  /// Scroll to where this surah begins.
  final int? surah;

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  static const _smallest = 18.0, _largest = 30.0;
  static const _lineHeight = 1.95;
  static const _headHeight = 58.0;

  // A pause mark, and the space the text has before it.
  static final _pause = RegExp(r' ([\u06D6-\u06DC\u06E9])');

  final _start = GlobalKey();
  late final _parts = widget.quran.page(widget.page);

  // the short first two pages are centred, as in a mushaf; large text would leave gaps if justified
  TextAlign get _align => widget.page <= 2
      ? TextAlign.center
      : widget.size == null
      ? TextAlign.justify
      : TextAlign.start;

  // the size and line height that fit, kept until the space changes
  Size? _fitFor;
  late double _fit, _height;

  @override
  void initState() {
    super.initState();
    if (widget.surah == null || _parts.first.surah.number == widget.surah) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final start = _start.currentContext;
      if (start != null) Scrollable.ensureVisible(start);
    });
  }

  /// A verse's text. The font sets pause marks up against the line above, so they are drawn smaller,
  /// which lowers them, after a no-break space, which keeps them beside their word.
  static Iterable<TextSpan> _words(String text, double size) sync* {
    var from = 0;
    for (final m in _pause.allMatches(text)) {
      yield TextSpan(text: text.substring(from, m.start));
      // the sajdah sign stands on the line, as a letter does
      final small = m[1] != '\u06E9';
      yield TextSpan(
        text: '\u00A0${m[1]}',
        style: small ? TextStyle(fontSize: size * 0.72) : null,
      );
      from = m.end;
    }
    // no-break, so a line never begins with a verse's number
    yield TextSpan(text: '${text.substring(from)}\u00A0');
  }

  static TextSpan _verses(QuranPart part, double size, double height, Color ink, Color mark) => TextSpan(
    style: TextStyle(fontFamily: kQuranFont, fontSize: size, height: height, color: ink, letterSpacing: 0),
    locale: const Locale('ar'),
    children: [
      for (final (i, v) in part.verses.indexed) ...[
        ..._words(v.text, size),
        TextSpan(
          text: '۝${Quran.digits(v.number)}${i == part.verses.length - 1 ? '' : ' '}',
          style: TextStyle(color: mark),
        ),
      ],
    ],
  );

  /// The height of the page at [size], its lines [height] times that apart.
  static double _measure(List<QuranPart> parts, double size, double height, double width) {
    var total = 0.0;
    for (final part in parts) {
      if (part.isStart) {
        total += _headHeight;
        if (Quran.hasBasmala(part.surah.number)) total += (size * height).ceil() + 1;
      }
      final p = TextPainter(
        text: _verses(part, size, height, const Color(0xFF000000), const Color(0xFF000000)),
        textDirection: TextDirection.rtl,
      )..layout(maxWidth: width);
      total += p.height;
      p.dispose();
    }
    return total;
  }

  // the last space fitted to, and the size for it: one for every page
  static (Size, double)? _fitted;

  /// The largest size at which the fullest pages, and so all of them, fit in [space].
  static double _sizeFor(Quran quran, Size space) {
    if (_fitted case (final s, final size) when s == space) return size;
    final pages = [for (var p = 1; p <= Quran.pages; p++) quran.page(p)];
    // a surah's heading and basmala take the room of some 120 letters
    int weight(List<QuranPart> parts) => parts.fold(
      0,
      (sum, part) => sum + (part.isStart ? 120 : 0) + part.verses.fold(0, (sum, v) => sum + v.text.length + 4),
    );
    final weights = {for (final p in pages) p: weight(p)};
    pages.sort((a, b) => weights[b]!.compareTo(weights[a]!));
    var size = _largest;
    for (final parts in pages.take(60)) {
      if (_measure(parts, size, _lineHeight, space.width) <= space.height) continue;
      var low = _smallest, high = size;
      while (high - low > 0.1) {
        final mid = (low + high) / 2;
        _measure(parts, mid, _lineHeight, space.width) <= space.height ? low = mid : high = mid;
      }
      size = low;
    }
    _fitted = (space, size);
    return size;
  }

  void _fitTo(Size space) {
    if (_fitFor == space) return;
    _fitFor = space;
    _fit = _sizeFor(widget.quran, space);
    // spread the lines over what little space is left
    _height = _lineHeight;
    for (var h = _lineHeight + 0.02; h < 2.3 && _measure(_parts, _fit, h, space.width) <= space.height; h += 0.02) {
      _height = h;
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const side = 24.0;
      final size = widget.size;
      if (size == null) _fitTo(Size(box.maxWidth - side * 2, box.maxHeight));
      final look = context.look;
      final f = size ?? _fit, height = size == null ? _height : _lineHeight;
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: side),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(
            mainAxisAlignment: size == null ? MainAxisAlignment.center : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final part in _parts) ...[
                if (part.isStart) ...[
                  Container(
                    key: part.surah.number == widget.surah ? _start : null,
                    height: _headHeight,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: look.box, width: 1.5)),
                      ),
                      child: Text(
                        'سورة ${part.surah.ar}',
                        textDirection: TextDirection.rtl,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(fontFamily: kQuranFont, fontSize: 23, height: 1.6),
                      ),
                    ),
                  ),
                  if (widget.quran.basmalaOf(part.surah.number) case final basmala?)
                    Text(
                      basmala,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      maxLines: 1,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontFamily: kQuranFont,
                        fontSize: math.min(f, 34),
                        height: height * f / math.min(f, 34),
                      ),
                    ),
                ],
                RichText(
                  text: _verses(part, f, height, look.ink, look.accent),
                  textAlign: _align,
                  textDirection: TextDirection.rtl,
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

Future<void> _showReadingSheet(BuildContext context, AppState state) => showCupertinoModalPopup<void>(
  context: context,
  barrierColor: const Color(0x66000000),
  builder: (_) => _ReadingSheet(state: state),
);

class _ReadingSheet extends StatelessWidget {
  const _ReadingSheet({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final look = context.look;
    Widget box(Widget child) => Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      constraints: const BoxConstraints(minHeight: 56),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: look.boxSoft, borderRadius: BorderRadius.circular(18)),
      child: child,
    );
    Widget toggle(String label, bool on, ValueChanged<bool> set) => box(
      MergeSemantics(
        child: Row(
          children: [
            Expanded(child: Text(label)),
            CupertinoSwitch(
              value: on,
              activeTrackColor: look.accent,
              inactiveTrackColor: look.inkFaint,
              onChanged: set,
            ),
          ],
        ),
      ),
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 640, maxHeight: MediaQuery.sizeOf(context).height * 0.88),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: ColoredBox(
            color: look.paper,
            child: DefaultTextStyle(
              style: TextStyle(fontFamily: kFont, color: look.ink, fontSize: 16, decoration: TextDecoration.none),
              child: ListenableBuilder(
                listenable: state,
                builder: (context, _) => SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24, 10, 24, 16 + MediaQuery.paddingOf(context).bottom),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(color: look.inkFaint, borderRadius: BorderRadius.circular(3)),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(s.reading, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                          ),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(
                              s.done,
                              style: TextStyle(color: look.accent, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      toggle(s.largeText, state.quranLarge, (on) => state.quranLarge = on),
                      if (state.quranLarge)
                        box(
                          Row(
                            children: [
                              ExcludeSemantics(child: Text(s.textSizeGlyph)),
                              Expanded(
                                child: Semantics(
                                  label: s.textSize,
                                  child: CupertinoSlider(
                                    value: state.quranSize,
                                    min: AppState.minQuranSize,
                                    max: AppState.maxQuranSize,
                                    divisions: 12,
                                    activeColor: look.accent,
                                    onChanged: (v) => state.quranSize = v,
                                  ),
                                ),
                              ),
                              ExcludeSemantics(
                                child: Text(
                                  s.textSizeGlyph,
                                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      toggle(s.keepAwake, state.quranAwake, (on) {
                        state.quranAwake = on;
                        Device.keepAwake(on);
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
