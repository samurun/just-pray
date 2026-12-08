// Settings slide up over the sky as a sheet.
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'l10n.dart';
import 'prayer_calc.dart';
import 'sky.dart';

Future<void> showSettingsSheet(BuildContext context, AppState state, Sky sky) {
  return showCupertinoModalPopup<void>(
    context: context,
    barrierColor: const Color(0x66000000),
    builder: (_) => _SettingsSheet(state: state, sky: sky),
  );
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.state, required this.sky});
  final AppState state;
  final Sky sky;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final h = MediaQuery.sizeOf(context).height;
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: h * 0.88, maxWidth: 640),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: ColoredBox(
            color: Color.lerp(sky.top, const Color(0xFF000000), 0.35)!,
            child: DefaultTextStyle(
              style: const TextStyle(fontFamily: kFont, color: kInk, fontSize: 16, decoration: TextDecoration.none),
              child: ListenableBuilder(
                listenable: state,
                builder: (context, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(color: kInkFaint, borderRadius: BorderRadius.circular(3)),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 14, 12, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(s.settings, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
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
                    ),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.fromLTRB(24, 4, 24, 24 + MediaQuery.paddingOf(context).bottom),
                        children: _content(context, s),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, S s) => [
    _Heading(s.notifications),
    _Row(
      label: s.prayerAlerts,
      trailing: _switch(state.notify, (on) async {
        if (!await state.setNotify(on) && context.mounted) _notificationsOff(context, s);
      }),
    ),
    if (state.notify)
      for (final i in AppState.alertPrayers)
        _Row(
          label: s.prayerShort[i],
          dot: kPrayerColors[i],
          trailing: _switch(state.notifyFor(i), (on) => state.setNotifyFor(i, on)),
        ),
    _Note(s.alertsFooter(AppState.alertDaysAhead)),
    _Heading(s.method),
    for (final m in CalcMethod.values)
      _Row(
        label: s.methodTitle(m),
        selected: m == state.method,
        onTap: () {
          HapticFeedback.selectionClick();
          state.method = m;
        },
        trailing: m == state.method ? Icon(CupertinoIcons.checkmark_alt, color: sky.glow, size: 22) : null,
      ),
    _Note(s.methodFooter),
    _Heading(s.asrTime),
    Row(
      children: [
        for (final m in AsrMadhab.values)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: m == AsrMadhab.shafii ? 8 : 0),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  state.madhab = m;
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: m == state.madhab ? kInk : const Color(0x14FFFFFF),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    s.madhabTitle(m),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: m == state.madhab ? sky.top : kInkSoft,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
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
  const _Row({required this.label, this.trailing, this.onTap, this.selected = false, this.dot});
  final String label;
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
              child: Text(
                label,
                style: TextStyle(fontSize: 16, fontWeight: selected ? FontWeight.w700 : FontWeight.w400),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    ),
  );
}
