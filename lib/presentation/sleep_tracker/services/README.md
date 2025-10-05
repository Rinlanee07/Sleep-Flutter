# 📚 Sleep Tracker Services - คู่มือการใช้งาน

## 📁 โครงสร้างไฟล์

```
services/
├── sleep_api_service.dart              # จัดการ Google Sleep API
├── auto_sleep_tracker_service.dart     # ติดตามการนอนอัตโนมัติ
├── sleep_tracker_manager.dart          # จัดการ Services ทั้งหมด
└── README.md                           # ไฟล์นี้
```

---

## 🎯 ภาพรวมการทำงาน

### 1️⃣ **SleepApiService** - ตัวเชื่อมต่อ Google Sleep API
- **หน้าที่**: เชื่อมต่อกับ Google Sleep API ผ่าน MethodChannel/EventChannel
- **การทำงาน**: 
  - รับข้อมูล real-time จาก API (confidence, motion, light)
  - เก็บข้อมูล 8 ชม.ล่าสุดสำหรับแสดงกราฟ
  - แชร์ข้อมูลผ่าน Stream ให้หน้าต่างๆ ใช้งาน
- **ใช้โดย**: AutoSleepTrackerService, SleepTrackerPage, SleepStatisticsPage

### 2️⃣ **AutoSleepTrackerService** - ติดตามอัตโนมัติ
- **หน้าที่**: ติดตามการนอนอัตโนมัติตามเวลาที่ตั้งไว้ในเป้าหมาย
- **การทำงาน**:
  1. ตรวจสอบเวลานอนจาก `sleep_goal_schedules` ทุก 1 นาที
  2. เมื่อถึงเวลานอน (±15 นาที) → เริ่มติดตามอัตโนมัติ
  3. ตรวจจับว่าผู้ใช้นอนหลับจริงหรือไม่ (confidence >= 70 ติดต่อกัน 3 ครั้ง)
  4. บันทึกข้อมูล sensor ลง Database เมื่อตรวจพบว่านอนหลับแล้ว
  5. สรุปและปิด session เมื่อหยุดติดตาม

### 3️⃣ **SleepTrackerManager** - ตัวจัดการหลัก
- **หน้าที่**: จัดการ Services ทั้งหมด
- **การทำงาน**:
  - Initialize services เมื่อ app เริ่มทำงาน
  - เปิด/ปิดการติดตามอัตโนมัติ
  - จัดการ Manual Tracking (เมื่อผู้ใช้กดปุ่มเอง)
  - แสดงสถานะการทำงาน

---

## 🚀 วิธีการใช้งาน

### ขั้นตอนที่ 1: Initialize ใน main.dart

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // เริ่มต้น Sleep Tracker Manager
  await SleepTrackerManager().initialize();
  
  runApp(const MyApp());
}
```

### ขั้นตอนที่ 2: ตั้งเวลานอนในเป้าหมาย

ผู้ใช้ต้องตั้งเวลานอนใน **Sleep Goals** ก่อน:
- เช่น: จันทร์-ศุกร์ นอน 22:00 น.
- ข้อมูลจะถูกบันทึกใน `sleep_goal_schedules`

### ขั้นตอนที่ 3: ระบบทำงานอัตโนมัติ

เมื่อถึงเวลานอน (เช่น 22:00 น.):
1. ✅ AutoSleepTrackerService ตรวจพบว่าถึงเวลานอน
2. ✅ เริ่มเรียก Google Sleep API อัตโนมัติ
3. ✅ รับข้อมูล sensor ทุก 30 วินาที - 1 นาที
4. ✅ ตรวจจับว่านอนหลับจริงหรือไม่
5. ✅ บันทึกข้อมูลลง Database

---

## 📊 การตรวจจับการนอนหลับ

### เงื่อนไขการตรวจจับ:
```
confidence >= 70 (ติดต่อกัน 3 ครั้ง) = นอนหลับแล้ว
```

### ตัวอย่าง:
```
เวลา 22:00 → confidence = 30 (ยังไม่นอน)
เวลา 22:01 → confidence = 50 (ยังไม่นอน)
เวลา 22:02 → confidence = 75 (1/3)
เวลา 22:03 → confidence = 80 (2/3)
เวลา 22:04 → confidence = 85 (3/3) ✅ ตรวจพบว่านอนหลับแล้ว!
```

---

## 💾 การบันทึกลง Database

### ตาราง `sleep_sessions`
```sql
INSERT INTO sleep_sessions (
  sleep_goal_id,
  start_time,        -- เวลาที่ตรวจพบว่านอนหลับ
  end_time,          -- เวลาที่หยุดติดตาม
  duration,          -- ระยะเวลาการนอน (นาที)
  sleep_score,       -- คะแนนการนอน (0-100)
  sleep_quality,     -- คุณภาพการนอน (1-5)
  date,              -- วันที่
  created_at
)
```

### ตาราง `sleep_sensor_data`
```sql
INSERT INTO sleep_sensor_data (
  sleep_session_id,
  start_time,           -- เวลาของข้อมูลนี้
  stage_confidence,     -- ความมั่นใจว่านอนหรือไม่ (0-1)
  movement_level,       -- ระดับการเคลื่อนไหว (0-1)
  light_level,          -- ระดับแสง (0-1)
  data_source,          -- 'google_sleep_api'
  created_at
)
```

---

## 🔧 การปรับแต่ง

### เปลี่ยนเกณฑ์การตรวจจับการนอน
ใน `auto_sleep_tracker_service.dart`:
```dart
static const int _sleepDetectionThreshold = 70;  // เปลี่ยนเป็น 60, 80, etc.
static const int _consecutiveSleepRequired = 3;  // เปลี่ยนเป็น 2, 4, 5, etc.
```

### เปลี่ยนความถี่ในการตรวจสอบเวลา
ใน `auto_sleep_tracker_service.dart`:
```dart
_scheduleCheckTimer = Timer.periodic(
  const Duration(minutes: 1),  // เปลี่ยนเป็น 5, 10, etc.
  (timer) => _checkSleepSchedule(),
);
```

### เปลี่ยนช่วงเวลาที่ถือว่า "ถึงเวลานอน"
ใน `auto_sleep_tracker_service.dart`:
```dart
if (timeDifference <= 15) {  // เปลี่ยนเป็น 10, 20, 30, etc.
  // เริ่มติดตาม
}
```

---

## 🎮 การควบคุม

### เปิด/ปิดการติดตามอัตโนมัติ
```dart
// เปิด
SleepTrackerManager().enableAutoTracking();

// ปิด
SleepTrackerManager().disableAutoTracking();

// ตรวจสอบสถานะ
bool isEnabled = SleepTrackerManager().isAutoTrackingEnabled();
```

### ติดตามแบบ Manual (กดปุ่มเอง)
```dart
// เริ่มติดตาม
await SleepTrackerManager().startManualTracking();

// หยุดติดตาม
await SleepTrackerManager().stopManualTracking();
```

### ดูสถานะปัจจุบัน
```dart
SleepTrackerManager().printStatus();
```

---

## 🐛 Debug & Troubleshooting

### ดู Log ใน Console
ทุก Service จะแสดง log ด้วย `debugPrint`:
```
[AutoSleepTracker] 🚀 เริ่มต้น Auto Sleep Tracker Service
[AutoSleepTracker] 🔍 ตรวจสอบเวลานอน: 22:00 (วัน 1)
[AutoSleepTracker] ⏰ ถึงเวลานอนแล้ว!
[AutoSleepTracker] 🌙 เริ่มติดตามการนอน...
[AutoSleepTracker] 📊 Confidence: 75
[AutoSleepTracker] 😴 ตรวจพบการนอนหลับ!
[AutoSleepTracker] 💾 บันทึก Sensor Data
```

### ปัญหาที่พบบ่อย

**1. ไม่เริ่มติดตามอัตโนมัติ**
- ✅ ตรวจสอบว่ามีตารางเวลานอนใน `sleep_goal_schedules` หรือไม่
- ✅ ตรวจสอบว่า `is_active = 1` ใน schedule
- ✅ ตรวจสอบว่าเปิด Auto Tracking หรือไม่

**2. ไม่บันทึกข้อมูลลง Database**
- ✅ ตรวจสอบว่า confidence >= 70 ติดต่อกัน 3 ครั้งหรือไม่
- ✅ ดู log ว่ามีข้อความ "ตรวจพบการนอนหลับ" หรือไม่

**3. กราฟไม่แสดงข้อมูล**
- ✅ ตรวจสอบว่า SleepApiService กำลังทำงานอยู่หรือไม่
- ✅ ตรวจสอบว่า Google Sleep API ส่งข้อมูลมาหรือไม่

---

## 📝 สรุป

### Auto Tracking Flow:
```
1. App เริ่มทำงาน
   ↓
2. Initialize SleepTrackerManager
   ↓
3. AutoSleepTrackerService เริ่มทำงาน
   ↓
4. ตรวจสอบเวลานอนทุก 1 นาที
   ↓
5. ถึงเวลานอน → เริ่มติดตามอัตโนมัติ
   ↓
6. รับข้อมูลจาก Google Sleep API
   ↓
7. ตรวจจับว่านอนหลับจริงหรือไม่
   ↓
8. บันทึกข้อมูลลง Database
   ↓
9. แสดงผลในกราฟและสถิติ
```

### Manual Tracking Flow:
```
1. ผู้ใช้เปิดหน้า Sleep Tracker
   ↓
2. กดปุ่ม "เริ่มติดตาม"
   ↓
3. SleepApiService เริ่มทำงาน
   ↓
4. แสดงข้อมูลแบบ real-time
   ↓
5. กดปุ่ม "หยุดติดตาม"
   ↓
6. หยุดการทำงาน
```

---

## 📞 ติดต่อ / ช่วยเหลือ

หากมีปัญหาหรือข้อสงสัย:
1. ดู log ใน Debug Console
2. ตรวจสอบ Database ว่ามีข้อมูลหรือไม่
3. เรียก `SleepTrackerManager().printStatus()` เพื่อดูสถานะ

---

**สร้างโดย**: Auto Sleep Tracker System  
**เวอร์ชัน**: 1.0.0  
**อัปเดตล่าสุด**: 2025-10-05
