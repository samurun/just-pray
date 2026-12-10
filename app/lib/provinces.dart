// Thailand's 77 provinces, located by the provincial seat (the city with the provincial hall).
import 'dart:math' as math;

class Province {
  const Province(this.th, this.en, this.lat, this.lng);
  final String th, en;
  final double lat, lng;

  /// Identifies the province in saved settings.
  String get id => en;

  static Province? byId(String? id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Every province whose Thai or English name contains [query], in the language's order.
  static List<Province> search(String query, {required bool thai}) {
    String plain(String s) => s.toLowerCase().replaceAll(' ', '');
    final q = plain(query);
    final found = [
      for (final p in all)
        if (plain(p.th).contains(q) || plain(p.en).contains(q)) p,
    ];
    // [all] is already in Thai order, after Bangkok
    if (!thai) found.sort((a, b) => a.en.compareTo(b.en));
    return found;
  }

  String name({required bool thai}) => thai ? th : en;

  /// Farthest a phone can be from a provincial seat and still count as in Thailand.
  /// Every point in Thailand is well within this of some seat; Kuala Lumpur, Vientiane's
  /// far side and the rest of the region are not.
  static const maxKm = 120.0;

  /// The province whose seat is nearest to the phone, or null outside Thailand.
  /// Near a provincial border this can pick the neighbour, since it compares seats, not borders.
  static Province? nearest(double lat, double lng) {
    Province? best;
    var bestKm = double.infinity;
    for (final p in all) {
      final d = distanceKm(lat, lng, p.lat, p.lng);
      if (d < bestKm) {
        bestKm = d;
        best = p;
      }
    }
    return bestKm <= maxKm ? best : null;
  }

  /// Great-circle distance in kilometres.
  static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
    final a =
        math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
    return 6371 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static const all = [
    Province('กรุงเทพมหานคร', 'Bangkok', 13.7563, 100.5018),
    Province('กระบี่', 'Krabi', 8.0863, 98.9063),
    Province('กาญจนบุรี', 'Kanchanaburi', 14.0228, 99.5328),
    Province('กาฬสินธุ์', 'Kalasin', 16.4322, 103.5061),
    Province('กำแพงเพชร', 'Kamphaeng Phet', 16.4828, 99.5227),
    Province('ขอนแก่น', 'Khon Kaen', 16.4419, 102.8360),
    Province('จันทบุรี', 'Chanthaburi', 12.6114, 102.1039),
    Province('ฉะเชิงเทรา', 'Chachoengsao', 13.6904, 101.0779),
    Province('ชลบุรี', 'Chon Buri', 13.3611, 100.9847),
    Province('ชัยนาท', 'Chai Nat', 15.1851, 100.1251),
    Province('ชัยภูมิ', 'Chaiyaphum', 15.8068, 102.0317),
    Province('ชุมพร', 'Chumphon', 10.4930, 99.1800),
    Province('เชียงราย', 'Chiang Rai', 19.9105, 99.8406),
    Province('เชียงใหม่', 'Chiang Mai', 18.7883, 98.9853),
    Province('ตรัง', 'Trang', 7.5563, 99.6114),
    Province('ตราด', 'Trat', 12.2428, 102.5175),
    Province('ตาก', 'Tak', 16.8840, 99.1259),
    Province('นครนายก', 'Nakhon Nayok', 14.2069, 101.2131),
    Province('นครปฐม', 'Nakhon Pathom', 13.8199, 100.0622),
    Province('นครพนม', 'Nakhon Phanom', 17.3920, 104.7695),
    Province('นครราชสีมา', 'Nakhon Ratchasima', 14.9799, 102.0978),
    Province('นครศรีธรรมราช', 'Nakhon Si Thammarat', 8.4304, 99.9631),
    Province('นครสวรรค์', 'Nakhon Sawan', 15.7047, 100.1372),
    Province('นนทบุรี', 'Nonthaburi', 13.8621, 100.5144),
    Province('นราธิวาส', 'Narathiwat', 6.4255, 101.8253),
    Province('น่าน', 'Nan', 18.7756, 100.7730),
    Province('บึงกาฬ', 'Bueng Kan', 18.3609, 103.6466),
    Province('บุรีรัมย์', 'Buri Ram', 14.9930, 103.1029),
    Province('ปทุมธานี', 'Pathum Thani', 14.0208, 100.5250),
    Province('ประจวบคีรีขันธ์', 'Prachuap Khiri Khan', 11.8124, 99.7973),
    Province('ปราจีนบุรี', 'Prachin Buri', 14.0509, 101.3717),
    Province('ปัตตานี', 'Pattani', 6.8696, 101.2501),
    Province('พระนครศรีอยุธยา', 'Phra Nakhon Si Ayutthaya', 14.3532, 100.5689),
    Province('พะเยา', 'Phayao', 19.1666, 99.9019),
    Province('พังงา', 'Phang Nga', 8.4511, 98.5256),
    Province('พัทลุง', 'Phatthalung', 7.6167, 100.0740),
    Province('พิจิตร', 'Phichit', 16.4429, 100.3487),
    Province('พิษณุโลก', 'Phitsanulok', 16.8211, 100.2659),
    Province('เพชรบุรี', 'Phetchaburi', 13.1112, 99.9396),
    Province('เพชรบูรณ์', 'Phetchabun', 16.4190, 101.1606),
    Province('แพร่', 'Phrae', 18.1445, 100.1403),
    Province('ภูเก็ต', 'Phuket', 7.8804, 98.3923),
    Province('มหาสารคาม', 'Maha Sarakham', 16.1851, 103.3026),
    Province('มุกดาหาร', 'Mukdahan', 16.5420, 104.7235),
    Province('แม่ฮ่องสอน', 'Mae Hong Son', 19.3020, 97.9654),
    Province('ยโสธร', 'Yasothon', 15.7944, 104.1453),
    Province('ยะลา', 'Yala', 6.5411, 101.2804),
    Province('ร้อยเอ็ด', 'Roi Et', 16.0538, 103.6520),
    Province('ระนอง', 'Ranong', 9.9658, 98.6348),
    Province('ระยอง', 'Rayong', 12.6814, 101.2816),
    Province('ราชบุรี', 'Ratchaburi', 13.5283, 99.8134),
    Province('ลพบุรี', 'Lop Buri', 14.7995, 100.6534),
    Province('ลำปาง', 'Lampang', 18.2888, 99.4909),
    Province('ลำพูน', 'Lamphun', 18.5745, 99.0087),
    Province('เลย', 'Loei', 17.4860, 101.7223),
    Province('ศรีสะเกษ', 'Si Sa Ket', 15.1186, 104.3220),
    Province('สกลนคร', 'Sakon Nakhon', 17.1664, 104.1486),
    Province('สงขลา', 'Songkhla', 7.1898, 100.5954),
    Province('สตูล', 'Satun', 6.6238, 100.0674),
    Province('สมุทรปราการ', 'Samut Prakan', 13.5991, 100.5998),
    Province('สมุทรสงคราม', 'Samut Songkhram', 13.4098, 100.0023),
    Province('สมุทรสาคร', 'Samut Sakhon', 13.5475, 100.2744),
    Province('สระแก้ว', 'Sa Kaeo', 13.8240, 102.0646),
    Province('สระบุรี', 'Saraburi', 14.5289, 100.9101),
    Province('สิงห์บุรี', 'Sing Buri', 14.8936, 100.3967),
    Province('สุโขทัย', 'Sukhothai', 17.0056, 99.8264),
    Province('สุพรรณบุรี', 'Suphan Buri', 14.4745, 100.1177),
    Province('สุราษฎร์ธานี', 'Surat Thani', 9.1382, 99.3217),
    Province('สุรินทร์', 'Surin', 14.8818, 103.4936),
    Province('หนองคาย', 'Nong Khai', 17.8783, 102.7413),
    Province('หนองบัวลำภู', 'Nong Bua Lam Phu', 17.2218, 102.4260),
    Province('อ่างทอง', 'Ang Thong', 14.5896, 100.4551),
    Province('อำนาจเจริญ', 'Amnat Charoen', 15.8657, 104.6258),
    Province('อุดรธานี', 'Udon Thani', 17.4138, 102.7870),
    Province('อุตรดิตถ์', 'Uttaradit', 17.6200, 100.0993),
    Province('อุทัยธานี', 'Uthai Thani', 15.3835, 100.0245),
    Province('อุบลราชธานี', 'Ubon Ratchathani', 15.2287, 104.8564),
  ];
}
