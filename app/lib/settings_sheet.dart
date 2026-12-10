// Settings slide up over the sky as a sheet.
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'l10n.dart';
import 'prayer_calc.dart';
import 'provinces.dart';
import 'sky.dart';

Future<void> showSettingsSheet(BuildContext context, AppState state, Sky sky) {
  return showCupertinoModalPopup<void>(
    context: context,
    barrierColor: const Color(0x66000000),
    builder: (_) => _SettingsSheet(state: state, sky: sky),
  );
}

/// Only the province list, for when there's no location yet; closes once one is picked.
Future<void> showProvinceSheet(BuildContext context, AppState state, Sky sky) {
  return showCupertinoModalPopup<void>(
    context: context,
    barrierColor: const Color(0x66000000),
    builder: (_) => _SettingsSheet(state: state, sky: sky, first: _Page.place),
  );
}

enum _Page { main, alerts, place, adjust, method, asr }

class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet({required this.state, required this.sky, this.first = _Page.main});
  final AppState state;
  final Sky sky;

  /// The page it opens on, and goes back to.
  final _Page first;

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late _Page _page = widget.first;
  final _search = TextEditingController();

  AppState get state => widget.state;
  Sky get sky => widget.sky;

  void _go(_Page p) {
    FocusManager.instance.primaryFocus?.unfocus();
    _search.clear();
    setState(() => _page = p);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final size = MediaQuery.sizeOf(context);
    final still = MediaQuery.disableAnimationsOf(context);
    // Android's back button goes back a page before it closes the sheet
    return PopScope(
      canPop: _page == widget.first,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _go(widget.first);
      },
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          // one height for every page, so the sheet doesn't jump between them
          height: size.height * 0.88,
          width: size.width > 640 ? 640 : size.width,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            child: ColoredBox(
              color: Color.lerp(sky.top, const Color(0xFF000000), 0.35)!,
              child: DefaultTextStyle(
                style: const TextStyle(fontFamily: kFont, color: kInk, fontSize: 16, decoration: TextDecoration.none),
                child: ListenableBuilder(
                  listenable: state,
                  builder: (context, _) => Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(color: kInkFaint, borderRadius: BorderRadius.circular(3)),
                      ),
                      _header(context, s),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: still ? Duration.zero : const Duration(milliseconds: 280),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          // the main page comes and goes on the left, the others on the right
                          transitionBuilder: (child, a) => SlideTransition(
                            position: Tween(
                              begin: Offset(child.key == const ValueKey(_Page.main) ? -1 : 1, 0),
                              end: Offset.zero,
                            ).animate(a),
                            child: FadeTransition(opacity: a, child: child),
                          ),
                          child: ListView(
                            key: ValueKey(_page),
                            padding: EdgeInsets.fromLTRB(
                              24,
                              4,
                              24,
                              24 + MediaQuery.paddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom,
                            ),
                            children: switch (_page) {
                              _Page.main => _main(s),
                              _Page.alerts => _alerts(context, s),
                              _Page.place => _place(context, s),
                              _Page.adjust => _adjust(context, s),
                              _Page.method => _method(s),
                              _Page.asr => _asr(s),
                            },
                          ),
                        ),
                      ),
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

  String _title(S s) => switch (_page) {
    _Page.main => s.settings,
    _Page.alerts => s.notifications,
    _Page.place => widget.first == _Page.place ? s.chooseProvince : s.location,
    _Page.adjust => s.adjustTimes,
    _Page.method => s.method,
    _Page.asr => s.asrTime,
  };

  Widget _header(BuildContext context, S s) => Padding(
    padding: EdgeInsets.fromLTRB(_page == widget.first ? 24 : 8, 14, 12, 6),
    child: Row(
      children: [
        if (_page != widget.first)
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => _go(widget.first),
            child: Icon(CupertinoIcons.chevron_back, color: sky.glow, semanticLabel: s.back),
          ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              _title(s),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: _page == _Page.main ? 28 : 22, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        CupertinoButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            s.done,
            style: TextStyle(color: sky.glow, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  List<Widget> _main(S s) {
    final on = AppState.alertPrayers.where(state.notifyFor).length;
    final adjusted = state.adjustments.where((m) => m != 0).length;
    return [
      const SizedBox(height: 10),
      _link(s.notifications, state.notify && on > 0 ? s.alertsOn(on) : s.off, _Page.alerts),
      _link(
        s.location,
        state.chosenProvince?.name(thai: s.th) ?? s.automaticIn(state.province?.name(thai: s.th)),
        _Page.place,
      ),
      _link(s.adjustTimes, adjusted == 0 ? s.notAdjusted : s.adjustedCount(adjusted), _Page.adjust),
      _link(s.method, s.methodTitle(state.method), _Page.method),
      _link(s.asrTime, s.madhabTitle(state.madhab), _Page.asr),
      _Heading(s.about),
      for (final line in s.aboutLines)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(CupertinoIcons.checkmark_seal, size: 18, color: sky.glow),
              const SizedBox(width: 12),
              Expanded(child: Text(line, style: const TextStyle(fontSize: 15))),
            ],
          ),
        ),
      _Note(s.disclaimer),
    ];
  }

  Widget _link(String label, String value, _Page page) => _Row(
    label: label,
    detail: value,
    onTap: () => _go(page),
    trailing: const Icon(CupertinoIcons.chevron_forward, size: 16, color: kInkSoft),
  );

  List<Widget> _alerts(BuildContext context, S s) => [
    const SizedBox(height: 10),
    _Row(
      label: s.prayerAlerts,
      trailing: _switch(state.notify, (on) async {
        if (!await state.setNotify(on) && context.mounted) _notificationsOff(context, s);
      }),
    ),
    if (state.notify) ...[
      for (final i in AppState.alertPrayers)
        _Row(
          label: s.prayerShort[i],
          dot: kPrayerColors[i],
          trailing: _switch(state.notifyFor(i), (on) => state.setNotifyFor(i, on)),
        ),
      _Heading(s.earlyReminder),
      Row(
        children: [
          for (final (n, m) in AppState.reminderChoices.indexed) ...[
            if (n > 0) const SizedBox(width: 8),
            Expanded(child: _choice(m == 0 ? s.off : s.minutes(m), m == state.reminder, () => state.reminder = m)),
          ],
        ],
      ),
      _Note(s.earlyReminderFooter),
      const SizedBox(height: 8),
    ],
    _Note(s.alertsFooter(state.alertDaysAhead)),
  ];

  List<Widget> _place(BuildContext context, S s) {
    final chosen = state.chosenProvince;
    final found = Province.search(_search.text, thai: s.th);
    void pick(Province? p) {
      state.chosenProvince = p;
      if (widget.first == _Page.place) Navigator.of(context).pop();
    }

    return [
      const SizedBox(height: 10),
      if (widget.first == _Page.main) ...[
        _option(s.automatic, chosen == null, () => pick(null), detail: s.automaticDetail),
        const SizedBox(height: 10),
      ],
      CupertinoSearchTextField(
        key: const ValueKey('search'),
        controller: _search,
        placeholder: s.searchProvince,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontFamily: kFont, color: kInk, fontSize: 16),
        placeholderStyle: const TextStyle(fontFamily: kFont, color: kInkSoft, fontSize: 16),
        itemColor: kInkSoft,
        backgroundColor: const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(16),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
        prefixInsets: const EdgeInsetsDirectional.fromSTEB(14, 8, 2, 8),
        suffixInsets: const EdgeInsetsDirectional.fromSTEB(0, 8, 12, 8),
      ),
      const SizedBox(height: 12),
      for (final p in found) _option(p.name(thai: s.th), p.id == chosen?.id, () => pick(p)),
      if (found.isEmpty) _Note(s.noProvince),
    ];
  }

  List<Widget> _adjust(BuildContext context, S s) {
    final times = state.timesOn(DateTime.now());
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    return [
      _Note(s.adjustFooter),
      const SizedBox(height: 16),
      for (final i in AppState.alertPrayers)
        _Row(
          label: s.prayerShort[i],
          detail: times == null ? null : s.time(times.list[i], use24h: use24h),
          dot: kPrayerColors[i],
          trailing: _stepper(s, i),
        ),
      if (state.adjustments.any((m) => m != 0))
        CupertinoButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            state.resetAdjust();
          },
          child: Text(
            s.resetAdjust,
            style: TextStyle(color: sky.glow, fontWeight: FontWeight.w700),
          ),
        ),
    ];
  }

  Widget _stepper(S s, int prayer) {
    final m = state.adjustFor(prayer);
    Widget button(IconData icon, String label, int step) {
      final enabled = (m + step).abs() <= AppState.maxAdjust;
      return CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        onPressed: enabled
            ? () {
                HapticFeedback.selectionClick();
                // from the value now, not the one drawn, so quick taps all count
                state.setAdjust(prayer, state.adjustFor(prayer) + step);
              }
            : null,
        child: Icon(icon, size: 28, color: enabled ? sky.glow : kInkFaint, semanticLabel: label),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(CupertinoIcons.minus_circle, s.earlier(prayer), -1),
        SizedBox(
          width: 72,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              s.signedMinutes(m),
              style: TextStyle(
                fontSize: 15,
                fontWeight: m == 0 ? FontWeight.w400 : FontWeight.w700,
                color: m == 0 ? kInkSoft : kInk,
              ),
            ),
          ),
        ),
        button(CupertinoIcons.plus_circle, s.later(prayer), 1),
      ],
    );
  }

  List<Widget> _method(S s) => [
    const SizedBox(height: 10),
    for (final m in CalcMethod.values) _option(s.methodTitle(m), m == state.method, () => state.method = m),
    _Note(s.methodFooter),
  ];

  List<Widget> _asr(S s) => [
    const SizedBox(height: 10),
    for (final m in AsrMadhab.values) _option(s.madhabTitle(m), m == state.madhab, () => state.madhab = m),
  ];

  Widget _option(String label, bool selected, VoidCallback onTap, {String? detail}) => _Row(
    label: label,
    detail: detail,
    selected: selected,
    onTap: () {
      HapticFeedback.selectionClick();
      onTap();
    },
    trailing: selected ? Icon(CupertinoIcons.checkmark_alt, color: sky.glow, size: 22) : null,
  );

  /// One of a row of equal choices.
  Widget _choice(String label, bool selected, VoidCallback onTap) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? kInk : const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: selected ? sky.top : kInkSoft),
          ),
        ),
      ),
    ),
  );

  /// The phone refused notifications (perhaps long ago, so with no prompt this time):
  /// say why the switch stayed off, and offer the Settings page that can allow them.
  void _notificationsOff(BuildContext context, S s) => showCupertinoDialog<void>(
    context: context,
    builder: (dialog) => CupertinoAlertDialog(
      title: Text(s.notificationsOffTitle),
      content: Text(s.notificationsOffBody),
      actions: [
        CupertinoDialogAction(onPressed: () => Navigator.of(dialog).pop(), child: Text(s.cancel)),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () {
            Navigator.of(dialog).pop();
            state.openAppSettings();
          },
          child: Text(s.openSettings),
        ),
      ],
    ),
  );

  Widget _switch(bool value, ValueChanged<bool> onChanged) => CupertinoSwitch(
    value: value,
    activeTrackColor: kAligned,
    inactiveTrackColor: const Color(0x33FFFFFF),
    onChanged: onChanged,
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInkSoft),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(text, style: const TextStyle(fontSize: 12, height: 1.4, color: kInkSoft)),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.label, this.detail, this.trailing, this.onTap, this.selected = false, this.dot});
  final String label;

  /// A second, quieter line under the label.
  final String? detail;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;
  final Color? dot;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: onTap != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          color: selected ? const Color(0x24FFFFFF) : const Color(0x0FFFFFFF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            if (dot != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 16, fontWeight: selected ? FontWeight.w700 : FontWeight.w400)),
                  if (detail != null) Text(detail!, style: const TextStyle(fontSize: 13, color: kInkSoft)),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    ),
  );
}
