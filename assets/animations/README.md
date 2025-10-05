# 📁 โฟลเดอร์ Animations

โฟลเดอร์นี้สำหรับเก็บไฟล์ GIF และ animation ต่างๆ

## วิธีใช้งาน

### 1. ใส่ไฟล์ GIF ของคุณในโฟลเดอร์นี้
```
assets/animations/
├── background.gif       ← ไฟล์ GIF พื้นหลัง
├── loading.gif          ← ไฟล์ GIF loading
└── your_animation.gif   ← ไฟล์ GIF ของคุณ
```

### 2. ใช้งานในโค้ด

#### วิธีที่ 1: ใช้ AppBackgroundWithGif (พื้นหลังทั้งหน้า)
```dart
import 'package:apitest/widgets/app_background_with_gif.dart';

AppBackgroundWithGif(
  gifPath: 'assets/animations/background.gif',
  blurAmount: 5.0,
  child: YourWidget(),
)
```

#### วิธีที่ 2: ใช้ Image.asset โดยตรง
```dart
Image.asset(
  'assets/animations/your_animation.gif',
  width: 200,
  height: 200,
)
```

#### วิธีที่ 3: ใช้เป็น BoxDecoration
```dart
Container(
  decoration: BoxDecoration(
    image: DecorationImage(
      image: AssetImage('assets/animations/background.gif'),
      fit: BoxFit.cover,
    ),
  ),
  child: YourWidget(),
)
```

### 3. แทนที่ AppBackground ด้วย AppBackgroundWithGif

ในไฟล์ที่ใช้ `AppBackground`:
```dart
// เดิม
AppBackground(
  child: YourWidget(),
)

// ใหม่
AppBackgroundWithGif(
  gifPath: 'assets/animations/background.gif',
  child: YourWidget(),
)
```

## 💡 Tips

- ใช้ไฟล์ GIF ขนาดเล็กเพื่อประสิทธิภาพที่ดี
- ใช้ `blurAmount` เพื่อปรับความคมชัดของ GIF
- ใช้ overlay สีเข้มถ้า content อ่านยาก
- ลอง optimize GIF ด้วย https://ezgif.com/optimize

## 📝 ตัวอย่างชื่อไฟล์ที่แนะนำ

- `background.gif` - พื้นหลังหลัก
- `stars_animation.gif` - ดาวเคลื่อนไหว
- `night_sky.gif` - ท้องฟ้ายามค่ำคืน
- `loading.gif` - หน้า loading
- `splash.gif` - หน้า splash screen
