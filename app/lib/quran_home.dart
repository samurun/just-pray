// The Quran tab: carry on reading, bookmarks, and the list of surahs.
import 'package:cupertino_ui/cupertino_ui.dart';

import 'app_state.dart';
import 'device.dart';
import 'l10n.dart';
import 'look.dart';
import 'quran.dart';
import 'quran_reader.dart';
import 'settings_sheet.dart';

class QuranHome extends StatefulWidget {
  const QuranHome({super.key, required this.state});
  final AppState state;

  @override
  State<QuranHome> createState() => _QuranHomeState();
}

class _QuranHomeState extends State<QuranHome> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    Quran.load(); // ready by the time a surah is opened
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(int page, {int? surah}) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        // a page turns with the same swipe that would go back, so this one closes by its button
        fullscreenDialog: true,
        builder: (_) => QuranReader(state: widget.state, page: page, surah: surah),
      ),
    );
  }

  static String _place(S s, int page) {
    final (first, last) = Quran.surahsOn(page);
    return first == last ? first.name(thai: s.th) : '${first.name(thai: s.th)} – ${last.name(thai: s.th)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final found = Surah.search(_search.text);
    final pad = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.only(top: pad.top + 8, left: pad.left, right: pad.right),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          s.quran,
                          style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: context.look.inkSoft),
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: s.settings,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => showSettingsSheet(context, widget.state),
                        child: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.centerRight,
                          child: Icon(CupertinoIcons.slider_horizontal_3, size: 22, color: context.look.ink),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: widget.state,
                  builder: (context, _) {
                    final page = widget.state.quranPage;
                    final marks = widget.state.quranMarks;
                    final top = [
                      if (page != null && _search.text.isEmpty) _continue(context, s, page),
                      if (marks.isNotEmpty && _search.text.isEmpty) _marks(context, s, marks),
                      _searchField(context, s),
                      if (found.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(s.noSurah, style: TextStyle(color: context.look.inkSoft)),
                        ),
                    ];
                    return ListView.builder(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      // clear of the buttons over the bottom of the list
                      padding: EdgeInsets.only(
                        top: 8,
                        bottom: 110 + pad.bottom + MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      itemCount: top.length + found.length + 1,
                      itemBuilder: (context, i) {
                        if (i < top.length) return top[i];
                        if (i - top.length < found.length) return _row(context, s, found[i - top.length]);
                        return _source(context, s);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _continue(BuildContext context, S s, int page) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: () => _open(page),
      child: Container(
        margin: const EdgeInsets.fromLTRB(24, 0, 24, 12),
        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
        decoration: BoxDecoration(color: context.look.accent, borderRadius: BorderRadius.circular(24)),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: context.look.onAccent),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.continueReading),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_place(s, page), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                    ),
                    Text(s.juzPage(Quran.juzOf(page), page)),
                  ],
                ),
              ),
              Icon(CupertinoIcons.chevron_forward, color: context.look.onAccent),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _marks(BuildContext context, S s, List<int> marks) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(24, 0, 16, 12),
    child: Row(
      children: [
        for (final page in marks)
          Semantics(
            button: true,
            label: '${s.bookmark}, ${_place(s, page)}, ${s.page(page)}',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => _open(page),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(color: context.look.box, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.bookmark_fill, size: 14, color: context.look.accent),
                    const SizedBox(width: 6),
                    Text(
                      '${_place(s, page)} · $page',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _searchField(BuildContext context, S s) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 6),
    child: CupertinoSearchTextField(
      key: const ValueKey('surahSearch'),
      controller: _search,
      placeholder: s.searchSurah,
      onChanged: (_) => setState(() {}),
      style: TextStyle(fontFamily: kFont, color: context.look.ink, fontSize: 16),
      placeholderStyle: TextStyle(fontFamily: kFont, color: context.look.inkSoft, fontSize: 16),
      itemColor: context.look.inkSoft,
      backgroundColor: context.look.boxSoft,
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
      prefixInsets: const EdgeInsetsDirectional.fromSTEB(14, 8, 2, 8),
      suffixInsets: const EdgeInsetsDirectional.fromSTEB(0, 8, 12, 8),
    ),
  );

  Widget _row(BuildContext context, S s, Surah surah) => Semantics(
    button: true,
    label: '${surah.number}, ${surah.name(thai: s.th)}, ${s.verses(surah.verses)}',
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _open(surah.page, surah: surah.number),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${surah.number}',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: context.look.accent,
                    fontFeatures: kTabular,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.name(thai: s.th),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  Text(s.verses(surah.verses), style: TextStyle(fontSize: 14, color: context.look.inkSoft)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              surah.ar,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: kQuranFont, fontSize: 23, height: 1.5),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _source(BuildContext context, S s) => CupertinoButton(
    onPressed: () => Device.open('https://tanzil.net'),
    child: Text(
      s.quranSource,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 13, color: context.look.inkSoft),
    ),
  );
}
