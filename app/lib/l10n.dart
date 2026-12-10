// Thai and English text, taken from the Swift app's String Catalog.
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'prayer_calc.dart';

class S {
  const S._(this.th);

  /// Thai when the device language is Thai, English otherwise (same rule as the Swift app).
  final bool th;

  static S of(BuildContext context) => S._(Localizations.localeOf(context).languageCode == 'th');

  /// For text made outside the widget tree, such as alerts: Thai for 'th', English otherwise.
  static S forLanguage(String code) => S._(code == 'th');

  String get locale => th ? 'th' : 'en';
  String _(String thai, String en) => th ? thai : en;

  // tabs and titles
  String get prayerTimes => _('เวลาละหมาด', 'Prayer Times');
  String get qibla => _('กิบลัต', 'Qibla');
  String get settings => _('ตั้งค่า', 'Settings');
  String get times => _('เวลา', 'Times');
  String get done => _('เสร็จ', 'Done');
  String get today => _('วันนี้', 'Today');

  // times
  String get next => _('ถัดไป', 'Next');
  String get findingLocation => _('กำลังหาตำแหน่ง', 'Finding your location');
  String get noLocation => _('ยังไม่ทราบตำแหน่ง', 'No location yet');
  String get gpsNoInternet =>
      _('แอปใช้ GPS ในเครื่อง ไม่ต้องใช้อินเทอร์เน็ต', "Uses your phone's GPS. No internet needed.");
  String get locationDenied => _(
    'เปิดสิทธิ์ตำแหน่งในการตั้งค่า หรือเลือกจังหวัดเอง เพื่อดูเวลาละหมาด',
    'Allow location access in Settings, or choose a province, to see prayer times.',
  );
  String get locationOff => _(
    'บริการตำแหน่งปิดอยู่ เปิดบริการตำแหน่ง หรือเลือกจังหวัดเอง เพื่อดูเวลาละหมาด',
    'Location services are off. Turn them on, or choose a province, to see prayer times.',
  );
  String get openSettings => _('เปิดการตั้งค่า', 'Open Settings');
  String get coordinates => _('พิกัด', 'Coordinates');
  String timesFor(String province) => _('เวลาละหมาดของ$province', 'Prayer times for $province');
  String get method => _('วิธีคำนวณ', 'Calculation Method');
  String get worksOffline => _('ทำงานแบบออฟไลน์', 'Works offline');
  String countdown(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    final h = s ~/ 3600, m = s % 3600 ~/ 60;
    if (h > 0) return _('อีก $h ชม. $m นาที', 'in $h hr $m min');
    return _('อีก $m นาที ${s % 60} วินาที', 'in $m min ${s % 60} sec');
  }

  /// Names as listed on the times screen.
  List<String> get prayerNames => th
      ? const ['ซุบฮิ (ฟัจร์)', 'ชุรูก (ตะวันขึ้น)', 'ซุฮ์ริ', 'อัศริ', 'มัฆริบ', 'อิชาอ์']
      : const ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

  /// Short names, for settings.
  List<String> get prayerShort => th
      ? const ['ซุบฮิ', 'ชุรูก', 'ซุฮ์ริ', 'อัศริ', 'มัฆริบ', 'อิชาอ์']
      : const ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

  // qibla
  String get facingQibla => _('หันตรงกิบลัตแล้ว', 'Facing the Qibla');
  String turnRight(int d) => _('หมุนไปทางขวา $d°', 'Turn right $d°');
  String turnLeft(int d) => _('หมุนไปทางซ้าย $d°', 'Turn left $d°');
  String get distance => _('ระยะทาง', 'Distance');
  String km(int v) => _('${NumberFormat('#,##0').format(v)} กม.', '${NumberFormat('#,##0').format(v)} km');
  String get calibrate =>
      _('ปรับเทียบเข็มทิศโดยโบกเครื่องเป็นรูปเลข 8', 'Calibrate the compass by moving your phone in a figure 8');
  String noCompass(int bearing) => _(
    'เครื่องนี้ไม่มีเข็มทิศ กิบลัตอยู่ที่ $bearing° จากทิศเหนือ',
    'No compass on this phone. The Qibla is $bearing° from north.',
  );
  String get waitingCompass => _('กำลังอ่านเข็มทิศ…', 'Reading the compass…');
  String get qiblaCompass => _('เข็มทิศกิบลัต', 'Qibla compass');

  // Quran
  String get quran => _('อัลกุรอาน', 'Quran');
  String get continueReading => _('อ่านต่อ', 'Continue');
  String juzPage(int juz, int page) => _('ญุซอ์ $juz · หน้า $page', 'Juz $juz · Page $page');
  String page(int page) => _('หน้า $page', 'Page $page');
  String verses(int n) => _('$n อายะฮ์', '$n verses');
  String get searchSurah => _('ค้นหาชื่อหรือเลขซูเราะฮ์', 'Search by name or number');
  String get noSurah => _('ไม่พบซูเราะฮ์นี้', 'No surah found');
  String get bookmark => _('คั่นหน้า', 'Bookmark');
  String get bookmarked => _('คั่นไว้แล้ว', 'Bookmarked');
  String get reading => _('การอ่าน', 'Reading');
  String get textSizeGlyph => _('ก', 'A');
  String get textSize => _('ขนาดตัวอักษร', 'Text Size');
  String get largeText => _('ตัวใหญ่ เลื่อนอ่าน', 'Larger Text, Scrolling');
  String get keepAwake => _('ไม่ดับจอขณะอ่าน', 'Keep Screen On');
  String get quranSource => _('ตัวบทจาก Tanzil Project · tanzil.net', 'Text from the Tanzil Project · tanzil.net');

  // settings
  String get notifications => _('การแจ้งเตือน', 'Notifications');
  String get prayerAlerts => _('แจ้งเตือนเมื่อถึงเวลา', 'Prayer Alerts');
  String alertsFooter(int days) => _(
    'แจ้งเตือนทำงานแม้ปิดแอปและไม่มีเน็ต ตั้งไว้ล่วงหน้า $days วัน และต่ออายุทุกครั้งที่เปิดแอป',
    "Alerts work even when the app is closed and offline. They're scheduled $days days ahead and renewed each time you open the app.",
  );
  String get notificationsOffTitle => _('การแจ้งเตือนถูกปิดอยู่', 'Notifications Are Off');
  String get notificationsOffBody => _(
    'อนุญาตการแจ้งเตือนของ Time to Pray ในการตั้งค่า เพื่อรับการแจ้งเตือนเวลาละหมาด',
    'Allow notifications for Time to Pray in Settings to get prayer alerts.',
  );
  String get cancel => _('ยกเลิก', 'Cancel');

  // alert text, as the Swift app's
  String alertTitle(int prayer) => _('ถึงเวลาละหมาด${prayerShort[prayer]}', 'Time for ${prayerShort[prayer]}');
  String alertBody(DateTime at, {bool use24h = false}) =>
      _('เวลา ${time(at, use24h: use24h)} น.', 'At ${time(at, use24h: use24h)}');
  String reminderTitle(int prayer, int minutes) =>
      _('อีก $minutes นาที ถึงเวลา${prayerShort[prayer]}', '${prayerShort[prayer]} in $minutes minutes');

  // settings sub-pages
  String get back => _('ย้อนกลับ', 'Back');
  String get off => _('ปิด', 'Off');
  String minutes(int m) => _('$m นาที', '$m min');
  String alertsOn(int prayers) => _('เปิด · $prayers เวลา', prayers == 1 ? 'On · 1 prayer' : 'On · $prayers prayers');
  String get earlyReminder => _('เตือนล่วงหน้า', 'Early Reminder');
  String get earlyReminderFooter => _(
    'เตือนเพิ่มอีกครั้งก่อนถึงเวลาละหมาด ให้มีเวลาเตรียมตัว',
    'An extra alert before each prayer, so you have time to get ready.',
  );
  String get location => _('ตำแหน่ง', 'Location');
  String get chooseProvince => _('เลือกจังหวัดเอง', 'Choose a Province');
  String get automatic => _('อัตโนมัติ', 'Automatic');
  String get automaticDetail => _('ตามตำแหน่งของเครื่อง', "Follows your phone's location");
  String automaticIn(String? place) => place == null ? automatic : '$automatic · $place';
  String get searchProvince => _('ค้นหาจังหวัด', 'Search provinces');
  String get noProvince => _('ไม่พบจังหวัดนี้', 'No province found');
  String get adjustTimes => _('ปรับเวลา', 'Adjust Times');
  String get adjustFooter => _(
    'เลื่อนเวลาให้ตรงกับมัสยิดใกล้บ้าน มีผลกับหน้าหลัก วิดเจ็ต และการแจ้งเตือน',
    'Move times to match your local mosque. This changes the home screen, widget and alerts.',
  );
  String get notAdjusted => _('ไม่ได้ปรับ', 'Not adjusted');
  String adjustedCount(int n) => _('ปรับ $n เวลา', '$n adjusted');

  /// A time adjustment, e.g. "+2 min"; a real minus sign keeps the width steady.
  String signedMinutes(int m) => m == 0 ? minutes(0) : '${m > 0 ? '+' : '−'}${minutes(m.abs())}';
  String earlier(int prayer) => _('${prayerShort[prayer]} เร็วขึ้น 1 นาที', '${prayerShort[prayer]} 1 minute earlier');
  String later(int prayer) => _('${prayerShort[prayer]} ช้าลง 1 นาที', '${prayerShort[prayer]} 1 minute later');
  String get resetAdjust => _('คืนค่าเวลาทั้งหมด', 'Reset All');

  String get methodFooter =>
      _('เลือกให้ตรงกับตารางเวลาของมัสยิดในพื้นที่', 'Choose the method your local mosque uses.');
  String get asrTime => _('เวลาอัศริ', 'Asr Time');
  String get about => _('เกี่ยวกับ', 'About');
  List<String> get aboutLines => [
    _('ไม่มีโฆษณา ตลอดไป', 'No ads, ever'),
    _('ไม่ใช้อินเทอร์เน็ต', 'No internet needed'),
    _('คำนวณด้วยสูตรดาราศาสตร์ในเครื่อง', 'Calculated on-device with astronomical formulas'),
    _('ใช้ GPS และเข็มทิศของเครื่อง', "Uses your phone's GPS and compass"),
    _('ไม่เก็บหรือส่งข้อมูลใดๆ ออกจากเครื่อง', 'No data is collected or leaves your device'),
  ];
  String get disclaimer => _(
    'ในประเทศไทย เวลาคำนวณจากตัวเมืองของจังหวัดที่คุณอยู่ คนในจังหวัดเดียวกันจึงเห็นเวลาเดียวกัน เวลาที่แสดงเป็นการคำนวณทางดาราศาสตร์ อาจต่างจากประกาศของมัสยิดหรือหน่วยงานในพื้นที่ได้ 1–3 นาที กรุณายึดตามประกาศในพื้นที่เป็นหลัก ทิศกิบลัตขึ้นกับความแม่นยำของเข็มทิศในเครื่อง ควรอยู่ห่างโลหะและแม่เหล็ก',
    "In Thailand, times are worked out for the seat of the province you're in, so everyone in a province sees the same times. Times are astronomical calculations and may differ from your local mosque or authority by 1–3 minutes. Please follow local announcements. Qibla accuracy depends on your phone's compass; keep away from metal and magnets.",
  );

  String methodTitle(CalcMethod m) => switch (m) {
    CalcMethod.mwl => 'Muslim World League',
    CalcMethod.singapore => _('สิงคโปร์/มาเลเซีย (JAKIM)', 'Singapore/Malaysia (JAKIM)'),
    CalcMethod.egypt => 'Egyptian',
    CalcMethod.karachi => 'Karachi',
    CalcMethod.ummAlQura => _('Umm al-Qura (มักกะฮ์)', 'Umm al-Qura (Makkah)'),
    CalcMethod.isna => _('ISNA (อเมริกาเหนือ)', 'ISNA (North America)'),
  };

  String madhabTitle(AsrMadhab m) => switch (m) {
    AsrMadhab.shafii => _('ชาฟิอี (มาตรฐาน)', "Shafi'i (Standard)"),
    AsrMadhab.hanafi => _('ฮะนะฟี', 'Hanafi'),
  };

  // formatting, matching what iOS prints for each language
  String time(DateTime d, {bool use24h = false}) =>
      (th || use24h ? DateFormat('H:mm', locale) : DateFormat.jm(locale)).format(d.toLocal());

  /// Short date for the top of the home screen, e.g. "อังคาร 8 ธ.ค." / "Tue, Dec 8".
  String shortDate(DateTime d) => DateFormat(th ? 'EEEE d MMM' : 'EEE, MMM d', locale).format(d);

  /// The clock time and, for 12-hour English, the AM/PM marker on its own,
  /// so it can be set smaller than the digits.
  ({String clock, String? period}) timeParts(DateTime d, {bool use24h = false}) {
    if (th || use24h) return (clock: DateFormat('H:mm', locale).format(d.toLocal()), period: null);
    return (clock: DateFormat('h:mm', locale).format(d.toLocal()), period: DateFormat('a', locale).format(d.toLocal()));
  }

  String dayHeader(DateTime d) => DateFormat(th ? 'EEEEที่ d MMMM' : 'EEEE, MMMM d', locale).format(d);

  static const _hijriTh = [
    'มุฮะร์รอม',
    'ซอฟาร์',
    'รอบี I',
    'รอบี II',
    'จุมาดา I',
    'จุมาดา II',
    'รอจับ',
    'ชะอ์บาน',
    'รอมะดอน',
    'เชาวัล',
    'ซุลกิอ์ดะฮ์',
    'ซุลหิจญะฮ์',
  ];
  static const _hijriEn = [
    'Muharram',
    'Safar',
    'Rabiʻ I',
    'Rabiʻ II',
    'Jumada I',
    'Jumada II',
    'Rajab',
    'Shaʻban',
    'Ramadan',
    'Shawwal',
    'Dhuʻl-Qiʻdah',
    'Dhuʻl-Hijjah',
  ];

  String hijri(int day, int month, int year) =>
      th ? '$day ${_hijriTh[month - 1]} ฮ.ศ. $year' : '${_hijriEn[month - 1]} $day, $year AH';
}
