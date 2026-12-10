# ข้อมูลสำหรับ Google Play Console

คัดลอกแต่ละช่องไปวางใน Play Console ได้เลย ตัวเลขในวงเล็บคือจำนวนตัวอักษรสูงสุดที่ Google ให้ใส่

| | |
|---|---|
| Package | `com.samurun.timetopray` ← อัปโหลดครั้งแรกแล้วจะเปลี่ยนไม่ได้ |
| ไฟล์ที่อัปโหลด | `app/build/app/outputs/bundle/release/app-release.aab` (สร้างด้วย `flutter build appbundle --release`) |
| Upload key | `~/.android/justpray-release.jks` alias `justpray` เก็บไฟล์นี้และรหัสผ่านให้ดี ถ้าหายต้องขอ Google รีเซ็ต upload key |
| Play App Signing | เปิดไว้ (ค่าเริ่มต้น) ให้ Google ถือ key จริงที่ใช้เซ็นแอป |

---

## 1. สร้างแอป (Create app)

| ช่อง | ค่า |
|---|---|
| App name | `Time to Pray: Salah & Qibla` |
| Default language | English (United States) – en-US (แล้วเพิ่ม Thai – th ทีหลังในหน้า Store listing) |
| App or game | App |
| Free or paid | Free (เปลี่ยนเป็นแบบเสียเงินทีหลังไม่ได้) |

---

## 2. Store listing

### 🇬🇧 English (en-US)

**App name (30):**
```
Time to Pray: Salah & Qibla
```

**Short description (80):**
```
Prayer times, Qibla compass and alerts. No ads, no tracking, works offline.
```

**Full description (4000):**
```
A prayer app with no ads.
No banners, no full-screen pop-ups, no videos to sit through, no paying to remove ads. Open it and see your prayer times instantly.

Everything is calculated on your phone from your GPS location, so it works completely offline.

PRAYER TIMES
• Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha for wherever you are
• Next prayer with a live countdown
• Hijri date
• 6 calculation methods: Muslim World League, JAKIM (Singapore/Malaysia), Egyptian, Karachi, Umm al-Qura, ISNA
• Shafi'i or Hanafi Asr
• In Thailand, times for your province, found automatically or chosen by you
• Adjust any time to match your local mosque

QIBLA COMPASS
• Points to the Kaaba with bearing and distance
• Tells you which way to turn, and the screen turns green when you're aligned

HOME SCREEN WIDGET
• See the next prayer and countdown without opening the app

PRAYER ALERTS
• A notification at each prayer time, on or off per prayer
• Optional early reminder 5, 10 or 15 minutes before
• Works with the app closed and without internet

PRIVACY
• No accounts, no tracking, no data collected
• Your location never leaves your phone

Light and dark themes, Thai and English.

Note: times are astronomical calculations and may differ from your local mosque by 1–3 minutes.
```

### 🇹🇭 ภาษาไทย (th)

**ชื่อแอป (30):**
```
Time to Pray: ละหมาดและกิบลัต
```

**คำอธิบายแบบสั้น (80):**
```
เวลาละหมาด เข็มทิศกิบลัต และแจ้งเตือน ไม่มีโฆษณา ไม่ติดตาม ใช้ได้แม้ไม่มีเน็ต
```

**คำอธิบายแบบเต็ม (4000):**
```
แอปละหมาดที่ไม่มีโฆษณา
ไม่มีแบนเนอร์ ไม่มีโฆษณาเด้งเต็มจอ ไม่มีวิดีโอให้รอดู ไม่ต้องจ่ายเงินเพื่อปิดโฆษณา เปิดมาก็เห็นเวลาละหมาดทันที

คำนวณทุกอย่างในเครื่องจากตำแหน่ง GPS ของคุณ จึงใช้งานได้แม้ไม่มีอินเทอร์เน็ต

เวลาละหมาด
• แสดงเวลาซุบฮิ ชุรูก ซุฮ์ริ อัศริ มัฆริบ และอิชาอ์ ตามตำแหน่งที่คุณอยู่
• บอกละหมาดถัดไปพร้อมนับถอยหลัง
• แสดงวันที่ฮิจเราะห์
• เลือกวิธีคำนวณได้ 6 แบบ: Muslim World League, JAKIM (สิงคโปร์/มาเลเซีย), Egyptian, Karachi, Umm al-Qura และ ISNA
• เลือกเวลาอัศริแบบชาฟิอีหรือฮะนะฟีได้
• ในไทยแสดงเวลาตามจังหวัดที่คุณอยู่ หรือเลือกจังหวัดเองได้
• ปรับแต่ละเวลาให้ตรงกับมัสยิดใกล้บ้านได้

ทิศกิบลัต
• เข็มทิศชี้ไปยังกะอ์บะฮ์ บอกองศาและระยะทาง
• บอกว่าต้องหมุนไปทางซ้ายหรือขวา และจอเปลี่ยนเป็นสีเขียวเมื่อหันตรงทิศ

วิดเจ็ตหน้าจอโฮม
• ดูละหมาดถัดไปและนับถอยหลังได้โดยไม่ต้องเปิดแอป

การแจ้งเตือน
• แจ้งเตือนเมื่อถึงเวลาละหมาด เลือกเปิดหรือปิดได้ทีละเวลา
• เตือนล่วงหน้า 5, 10 หรือ 15 นาทีได้
• ทำงานได้แม้ปิดแอปและไม่มีอินเทอร์เน็ต

ความเป็นส่วนตัว
• ไม่ต้องสมัครสมาชิก ไม่มีระบบติดตาม ไม่เก็บข้อมูล
• ตำแหน่งของคุณอยู่ในเครื่องเท่านั้น ไม่ถูกส่งไปที่ไหน

มีธีมสว่างและมืด ใช้ได้ทั้งภาษาไทยและอังกฤษ

หมายเหตุ: เวลาที่แสดงเป็นการคำนวณทางดาราศาสตร์ อาจต่างจากประกาศของมัสยิดในพื้นที่ได้ 1–3 นาที
```

### รูปภาพ (Graphics)

ไฟล์อยู่ในโฟลเดอร์ `PlayStore/graphics/`

| ช่อง | ไฟล์ | หมายเหตุ |
|---|---|---|
| App icon (512 × 512) | `icon-512.png` | ใช้ได้ทั้งสองภาษา |
| Feature graphic (1024 × 500) | `feature-en.jpg` / `feature-th.jpg` | ใส่ตามภาษาของหน้า listing |
| Phone screenshots (1080 × 1920) | `en/1-times.jpg`, `en/2-qibla.jpg`, `en/3-settings.jpg`, `en/4-dark.jpg` และชุดเดียวกันใน `th/` | ภาพหน้าจอจากโค้ดของแอป พร้อมคำบรรยายด้านบน |

### Store settings

| ช่อง | ค่า |
|---|---|
| App category | Lifestyle |
| Tags | Religion, Prayer times (เลือกที่ใกล้ที่สุดที่ Console มีให้) |
| Email | อีเมลที่คุณใช้ติดต่อ (จะแสดงต่อสาธารณะ) |
| Website | `https://samurun.github.io/just-pray/` |

---

## 3. App content (หน้า "Policy and programs › App content")

| หัวข้อ | คำตอบ |
|---|---|
| Privacy policy | `https://samurun.github.io/just-pray/privacy.html` |
| Ads | **No, my app does not contain ads** |
| Advertising ID | **No** (the app doesn't use one) |
| Sign in details (ชื่อเดิม App access) | **No**: ไม่มีส่วนไหนถูกจำกัด ไม่ต้องล็อกอิน ไม่มีเนื้อหาที่ต้องจ่ายเงิน |
| Content rating | ประเภท **All Other App Types** (ยูทิลิตี้/อื่นๆ) ตอบ **No** ทุกข้อ → ได้เรต Everyone / 3+ |
| Target audience | **13–15, 16–17, 18+** (ไม่เลือกอายุต่ำกว่า 13 เพราะจะต้องผ่านนโยบาย Families เพิ่ม) |
| Appeal to children | No |
| News app | No |
| COVID-19 contact tracing | No |
| Government app | No |
| Trader status | **No, my trader status does not apply to this app** (แอปฟรี ไม่มีโฆษณาหรือการขายในแอป) Terms of Service ปล่อยว่าง |
| Financial features | My app doesn't provide any financial features |
| Health | ไม่มี (ไม่ได้เป็นแอปสุขภาพ) |

### Data safety

| คำถาม | คำตอบ |
|---|---|
| Does your app collect or share any of the required user data types? | **No** |
| (ถ้าถามต่อ) Is all of the user data collected by your app encrypted in transit? | ไม่ต้องตอบ เพราะไม่เก็บข้อมูล |

เหตุผล: Google นับเป็น "collect" เฉพาะข้อมูลที่ส่งออกจากเครื่อง แอปนี้ใช้ตำแหน่งคำนวณในเครื่องเท่านั้น ไม่มีการส่งข้อมูลผ่านเน็ต จึงตอบ No ได้ ตรงกับนโยบายความเป็นส่วนตัวบนเว็บ

### สิทธิ์ที่แอปขอ (ถ้า Console ถาม)

| สิทธิ์ | ใช้ทำอะไร |
|---|---|
| ตำแหน่ง (ขณะใช้แอปเท่านั้น) | คำนวณเวลาละหมาดและทิศกิบลัต ไม่ใช้ตำแหน่งเบื้องหลัง จึงไม่ต้องกรอกแบบฟอร์ม background location |
| POST_NOTIFICATIONS | แจ้งเตือนเมื่อถึงเวลาละหมาดที่ผู้ใช้เปิดไว้ |
| SCHEDULE_EXACT_ALARM | ให้แจ้งเตือนตรงนาทีของเวลาละหมาด ผู้ใช้อนุญาตเองในหน้า "Alarms & reminders" (ไม่ได้ใช้ USE_EXACT_ALARM ซึ่ง Play จำกัดไว้ให้แอปนาฬิกาปลุกและปฏิทิน) |
| RECEIVE_BOOT_COMPLETED | ตั้งแจ้งเตือนใหม่หลังรีสตาร์ทเครื่อง |

---

## 4. ทดสอบแบบปิด (Closed testing) ก่อนขึ้น Production

บัญชีนักพัฒนาส่วนตัวที่สมัครใหม่ ต้องให้คนทดสอบอย่างน้อย **12 คน** ติดตั้งแอปค้างไว้ **14 วันติดต่อกัน** ก่อนจะขอขึ้น Production ได้

1. Testing › Closed testing › Create track (หรือใช้ track "Alpha" ที่มีให้)
2. Testers: สร้าง email list ใส่ Gmail ของคนทดสอบอย่างน้อย 12 คน (เผื่อไว้ 15–20 คน เผื่อมีคนถอนตัว)
3. Create new release → อัปโหลด `app-release.aab` → ใส่ Release notes → Review → Start rollout
4. รอ Google รีวิว (ไม่กี่ชั่วโมงถึงไม่กี่วัน)
5. ส่งลิงก์ "Join on Android" ให้คนทดสอบ ทุกคนต้องกดเข้าร่วมแล้วติดตั้งจาก Play Store และ**ไม่ถอนการติดตั้ง**จนครบ 14 วัน
6. ระหว่างนี้ ถ้ามีเวอร์ชันใหม่ อัปโหลดเข้า closed track ได้เลย การนับ 14 วันไม่เริ่มใหม่
7. ครบ 14 วันแล้ว: Dashboard › Apply for production แล้วตอบคำถามเรื่องการทดสอบ

**Release notes (0.2.2):**
```
<en-US>
• A new look: the next prayer time in big numbers, light and dark
• A simpler Qibla page that turns green when you face the Kaaba
• A redesigned home screen widget and a new icon
• Adjust times to match your mosque, choose your province, and get a reminder before each prayer
</en-US>
<th>
• หน้าตาใหม่ ตัวเลขเวลาใหญ่อ่านง่าย มีทั้งโหมดสว่างและมืด
• หน้ากิบลัตดูง่ายขึ้น จอเป็นสีเขียวเมื่อหันตรงทิศ
• วิดเจ็ตและไอคอนแบบใหม่
• ปรับเวลาให้ตรงมัสยิด เลือกจังหวัดเอง และเตือนล่วงหน้าก่อนถึงเวลา
</th>
```

---

## เช็กลิสต์

- [ ] สร้างแอปใน Play Console ด้วยชื่อและภาษาตามข้อ 1
- [ ] กรอก Store listing ทั้งอังกฤษและไทย พร้อมไอคอน, feature graphic และภาพหน้าจอ
- [ ] กรอก App content ครบทุกหัวข้อ (Console จะขึ้นเครื่องหมายถูกเมื่อครบ)
- [ ] อัปโหลด AAB เข้า Closed testing และเชิญคนทดสอบ 12 คนขึ้นไป
- [ ] รอครบ 14 วัน แล้วขอขึ้น Production
