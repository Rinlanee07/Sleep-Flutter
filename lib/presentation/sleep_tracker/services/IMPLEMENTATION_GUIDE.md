# 🛠️ คู่มือการติดตั้งและใช้งาน Auto Sleep Tracker

## 📋 สารบัญ
1. [การติดตั้ง](#การติดตั้ง)
2. [การตั้งค่าเบื้องต้น](#การตั้งค่าเบื้องต้น)
3. [การใช้งาน](#การใช้งาน)
4. [การทดสอบ](#การทดสอบ)
5. [ตัวอย่างโค้ด](#ตัวอย่างโค้ด)

---

## 📦 การติดตั้ง

### ✅ ไฟล์ที่ต้องมี

ตรวจสอบว่ามีไฟล์ทั้งหมดนี้:
```
lib/presentation/sleep_tracker/services/
├── sleep_api_service.dart              ✅
├── auto_sleep_tracker_service.dart     ✅
├── sleep_tracker_manager.dart          ✅
├── README.md                           ✅
└── IMPLEMENTATION_GUIDE.md             ✅ (ไฟล์นี้)
```

### ✅ แก้ไข main.dart

ไฟล์: `lib/main.dart`

```dart
import 'presentation/sleep_tracker/services/sleep_tracker_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // เริ่มต้น Sleep Tracker Manager
  await SleepTrackerManager().initialize();
  
  runApp(const MyApp());
}
```

### ✅ ตรวจสอบ Database Schema

ตรวจสอบว่าตาราง `sleep_goal_schedules` มีคอลัมน์เหล่านี้:
- `weekday` (INTEGER): 1=Monday, 7=Sunday
- `bedtime_minutes` (INTEGER): เวลานอนในรูปแบบนาที (เช่น 1320 = 22:00)
- `is_active` (BOOLEAN): เปิดใช้งานหรือไม่

---

## ⚙️ การตั้งค่าเบื้องต้น

### 1. ตั้งเวลานอนในเป้าหมาย

ผู้ใช้ต้องตั้งเวลานอนผ่านหน้า **Sleep Goals**:

```dart
// ตัวอย่างการบันทึกตารางเวลานอน
await db.insert('sleep_goal_schedules', {
  'sleep_goal_id': 1,
  'weekday': 1,              // จันทร์
  'bedtime_minutes': 1320,   // 22:00 น. (22*60 = 1320)
  'is_active': 1,
});
```

### 2. ตรวจสอบ Permission

ตรวจสอบว่าแอพมี permission สำหรับ Google Sleep API:
- `ACTIVITY_RECOGNITION`
- `BODY_SENSORS` (ถ้าใช้)

---

## 🎮 การใช้งาน

### การเปิด/ปิด Auto Tracking

#### เปิดการติดตามอัตโนมัติ
```dart
SleepTrackerManager().enableAutoTracking();
```

#### ปิดการติดตามอัตโนมัติ
```dart
SleepTrackerManager().disableAutoTracking();
```

#### ตรวจสอบสถานะ
```dart
bool isEnabled = SleepTrackerManager().isAutoTrackingEnabled();
print('Auto Tracking: ${isEnabled ? "เปิด" : "ปิด"}');
```

### การดูสถานะปัจจุบัน

```dart
// แสดงสถานะแบบละเอียด
SleepTrackerManager().printStatus();

// หรือดึงข้อมูลเป็น Map
Map<String, dynamic> status = SleepTrackerManager().getCurrentStatus();
print('กำลังติดตามอยู่: ${status['isCurrentlyTracking']}');
print('ตรวจพบการนอน: ${status['hasDetectedSleep']}');
```

### การติดตามแบบ Manual

```dart
// เริ่มติดตามแบบ Manual (กดปุ่มเอง)
bool success = await SleepTrackerManager().startManualTracking();
if (success) {
  print('เริ่มติดตามแล้ว');
}

// หยุดติดตาม
await SleepTrackerManager().stopManualTracking();
```

---

## 🧪 การทดสอบ

### ทดสอบ Auto Tracking

#### วิธีที่ 1: ทดสอบด้วยเวลาจริง
1. ตั้งเวลานอนเป็นเวลาปัจจุบัน + 2 นาที
2. รอให้ถึงเวลา
3. ดู log ใน Debug Console

```dart
// ตัวอย่าง: ถ้าตอนนี้เวลา 14:30 ให้ตั้งเป็น 14:32
final now = DateTime.now();
final bedtimeMinutes = (now.hour * 60) + now.minute + 2;

await db.insert('sleep_goal_schedules', {
  'sleep_goal_id': 1,
  'weekday': now.weekday,
  'bedtime_minutes': bedtimeMinutes,
  'is_active': 1,
});
```

#### วิธีที่ 2: ทดสอบด้วยการเรียกตรง
```dart
// สำหรับ Debug เท่านั้น - เรียก private method
// (ต้องแก้ไข access modifier เป็น public ก่อน)
await AutoSleepTrackerService()._checkSleepSchedule();
```

### ทดสอบการตรวจจับการนอน

สร้างข้อมูลจำลอง:
```dart
// ส่งข้อมูล confidence สูงๆ เข้าไป 3 ครั้งติดต่อกัน
// จะทำให้ระบบตรวจจับว่านอนหลับแล้ว
```

### ตรวจสอบ Database

```dart
// ดูข้อมูล sleep sessions
final sessions = await db.query('sleep_sessions', orderBy: 'start_time DESC');
print('จำนวน sessions: ${sessions.length}');

// ดูข้อมูล sensor data
final sensorData = await db.query('sleep_sensor_data', 
  where: 'sleep_session_id = ?', 
  whereArgs: [sessionId]
);
print('จำนวน sensor data: ${sensorData.length}');
```

---

## 💡 ตัวอย่างโค้ด

### ตัวอย่าง 1: สร้างหน้าตั้งค่า Auto Tracking

```dart
class AutoTrackingSettingsPage extends StatefulWidget {
  @override
  _AutoTrackingSettingsPageState createState() => _AutoTrackingSettingsPageState();
}

class _AutoTrackingSettingsPageState extends State<AutoTrackingSettingsPage> {
  bool _isEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    setState(() {
      _isEnabled = SleepTrackerManager().isAutoTrackingEnabled();
    });
  }

  void _toggleAutoTracking(bool value) {
    if (value) {
      SleepTrackerManager().enableAutoTracking();
    } else {
      SleepTrackerManager().disableAutoTracking();
    }
    setState(() {
      _isEnabled = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('ตั้งค่าการติดตามอัตโนมัติ')),
      body: ListView(
        children: [
          SwitchListTile(
            title: Text('เปิดการติดตามอัตโนมัติ'),
            subtitle: Text('ติดตามการนอนตามเวลาที่ตั้งไว้'),
            value: _isEnabled,
            onChanged: _toggleAutoTracking,
          ),
        ],
      ),
    );
  }
}
```

### ตัวอย่าง 2: แสดงสถานะการติดตาม

```dart
class TrackingStatusWidget extends StatefulWidget {
  @override
  _TrackingStatusWidgetState createState() => _TrackingStatusWidgetState();
}

class _TrackingStatusWidgetState extends State<TrackingStatusWidget> {
  Timer? _timer;
  Map<String, dynamic> _status = {};

  @override
  void initState() {
    super.initState();
    _updateStatus();
    // อัปเดตสถานะทุก 5 วินาที
    _timer = Timer.periodic(Duration(seconds: 5), (_) => _updateStatus());
  }

  void _updateStatus() {
    setState(() {
      _status = SleepTrackerManager().getCurrentStatus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('สถานะการติดตาม', 
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
            ),
            SizedBox(height: 12),
            _buildStatusRow('Auto Tracking', 
              _status['isAutoTrackingEnabled'] == true ? 'เปิด' : 'ปิด'
            ),
            _buildStatusRow('กำลังติดตามอยู่', 
              _status['isCurrentlyTracking'] == true ? 'ใช่' : 'ไม่'
            ),
            _buildStatusRow('ตรวจพบการนอน', 
              _status['hasDetectedSleep'] == true ? 'ใช่' : 'ไม่'
            ),
            if (_status['trackingStartTime'] != null)
              _buildStatusRow('เริ่มติดตามเมื่อ', 
                _formatTime(_status['trackingStartTime'])
              ),
            if (_status['sleepDetectedTime'] != null)
              _buildStatusRow('ตรวจพบการนอนเมื่อ', 
                _formatTime(_status['sleepDetectedTime'])
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
  }
}
```

### ตัวอย่าง 3: ดึงข้อมูลการนอนล่าสุด

```dart
Future<void> loadLatestSleepSession() async {
  final db = DatabaseHelper();
  
  // ดึง session ล่าสุด
  final sessions = await db.getSleepSessions();
  if (sessions.isEmpty) {
    print('ยังไม่มีข้อมูลการนอน');
    return;
  }

  final latestSession = sessions.first;
  print('Session ล่าสุด:');
  print('  - เริ่ม: ${latestSession['start_time']}');
  print('  - จบ: ${latestSession['end_time']}');
  print('  - ระยะเวลา: ${latestSession['duration']} นาที');
  print('  - คะแนน: ${latestSession['sleep_score']}');
  print('  - คุณภาพ: ${latestSession['sleep_quality']}');

  // ดึง sensor data
  final sessionId = latestSession['id'];
  final database = await db.database;
  final sensorData = await database.query(
    'sleep_sensor_data',
    where: 'sleep_session_id = ?',
    whereArgs: [sessionId],
    orderBy: 'start_time ASC',
  );

  print('  - จำนวนข้อมูล sensor: ${sensorData.length} จุด');
}
```

### ตัวอย่าง 4: สร้างปุ่มควบคุมการติดตาม

```dart
class SleepTrackingControlButton extends StatefulWidget {
  @override
  _SleepTrackingControlButtonState createState() => 
    _SleepTrackingControlButtonState();
}

class _SleepTrackingControlButtonState 
    extends State<SleepTrackingControlButton> {
  bool _isTracking = false;

  @override
  void initState() {
    super.initState();
    _checkTrackingStatus();
  }

  void _checkTrackingStatus() {
    final status = SleepTrackerManager().getCurrentStatus();
    setState(() {
      _isTracking = status['isCurrentlyTracking'] == true;
    });
  }

  Future<void> _toggleTracking() async {
    if (_isTracking) {
      // หยุดติดตาม
      await SleepTrackerManager().stopManualTracking();
      setState(() {
        _isTracking = false;
      });
    } else {
      // เริ่มติดตาม
      final success = await SleepTrackerManager().startManualTracking();
      if (success) {
        setState(() {
          _isTracking = true;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ไม่สามารถเริ่มติดตามได้'))
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: _toggleTracking,
      icon: Icon(_isTracking ? Icons.stop : Icons.bedtime),
      label: Text(_isTracking ? 'หยุดติดตาม' : 'เริ่มติดตาม'),
      style: ElevatedButton.styleFrom(
        backgroundColor: _isTracking ? Colors.red : Colors.blue,
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
    );
  }
}
```

---

## 🔍 การ Debug

### เปิด Debug Mode

เพิ่มโค้ดนี้ใน `auto_sleep_tracker_service.dart`:

```dart
// เพิ่มตัวแปรนี้
static const bool _debugMode = true;

// แทนที่ debugPrint ด้วย
void _log(String message) {
  if (_debugMode) {
    debugPrint('[AutoSleepTracker] $message');
  }
}
```

### ดู Log แบบละเอียด

```dart
// ใน auto_sleep_tracker_service.dart
void _checkSleepDetection(SleepTrackingData data) {
  // เพิ่ม log
  debugPrint('[AutoSleepTracker] 📊 Confidence: ${data.currentConfidence}');
  debugPrint('[AutoSleepTracker] 📊 Recent scores: $_recentConfidenceScores');
  debugPrint('[AutoSleepTracker] 📊 Has detected: $_hasDetectedSleep');
  
  // ... โค้ดเดิม
}
```

### ทดสอบด้วย Mock Data

```dart
// สร้างไฟล์ test_helper.dart
class SleepTrackerTestHelper {
  static Future<void> createMockSchedule() async {
    final db = DatabaseHelper();
    final now = DateTime.now();
    
    await db.insertSchedule({
      'sleep_goal_id': 1,
      'weekday': now.weekday,
      'bedtime_minutes': (now.hour * 60) + now.minute + 1,
      'is_active': 1,
    });
    
    print('✅ สร้าง mock schedule แล้ว (จะเริ่มใน 1 นาที)');
  }
  
  static Future<void> clearAllData() async {
    final db = DatabaseHelper();
    final database = await db.database;
    
    await database.delete('sleep_sensor_data');
    await database.delete('sleep_sessions');
    
    print('✅ ลบข้อมูลทั้งหมดแล้ว');
  }
}
```

---

## 📱 การใช้งานในแอพจริง

### Flow การใช้งานของผู้ใช้:

1. **ตั้งเป้าหมายการนอน**
   - เข้าหน้า Sleep Goals
   - ตั้งเวลานอนแต่ละวัน (เช่น จันทร์-ศุกร์ 22:00)

2. **เปิดการติดตามอัตโนมัติ**
   - เข้าหน้าตั้งค่า
   - เปิด Auto Tracking

3. **ใช้งานตามปกติ**
   - ระบบจะติดตามอัตโนมัติเมื่อถึงเวลา
   - ไม่ต้องกดปุ่มอะไร

4. **ดูผลการนอน**
   - เข้าหน้า Sleep Statistics
   - ดูกราฟและสถิติการนอน

---

## ⚠️ ข้อควรระวัง

1. **Battery Usage**: การติดตามอัตโนมัติจะใช้แบตเตอรี่
2. **Permission**: ต้องได้รับ permission ก่อนใช้งาน
3. **Background Service**: บางเครื่องอาจปิด background service อัตโนมัติ
4. **Data Storage**: ข้อมูล sensor จะเก็บไว้ในฐานข้อมูล ต้องจัดการพื้นที่

---

## 🎯 Checklist ก่อนใช้งาน

- [ ] ติดตั้งไฟล์ทั้งหมดแล้ว
- [ ] แก้ไข main.dart แล้ว
- [ ] ตรวจสอบ Database schema แล้ว
- [ ] ทดสอบการตั้งเวลานอนแล้ว
- [ ] ทดสอบ Auto Tracking แล้ว
- [ ] ตรวจสอบ Permission แล้ว
- [ ] ทดสอบการบันทึกข้อมูลแล้ว
- [ ] ทดสอบการแสดงผลในกราฟแล้ว

---

**หมายเหตุ**: ถ้ามีปัญหาหรือข้อสงสัย ให้ดู log ใน Debug Console และตรวจสอบ Database ก่อน

**เวอร์ชัน**: 1.0.0  
**อัปเดตล่าสุด**: 2025-10-05
