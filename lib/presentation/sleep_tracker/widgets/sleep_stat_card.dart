// lib/presentation/sleep_tracker/widgets/sleep_stat_card.dart
import 'package:flutter/material.dart';

/// Widget การ์ดแสดงสถิติการนอน
/// Props:
/// - title: หัวข้อ
/// - value: ค่าที่แสดง
/// - icon: ไอคอน
/// - color: สีของการ์ด
class SleepStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const SleepStatCard({
    Key? key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      constraints: const BoxConstraints(minHeight: 140),
      decoration: BoxDecoration(
        // พื้นหลังกึ่งโปร่งใส — สีขาว/ดำ 10-15% opacity ขึ้นกับธีม
        color: Colors.white, // สำหรับธีมมืด → ใช้ขาวจาง
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white, // ขอบบางๆ สีขาวจาง
          width: 1,
        ),
        boxShadow: [
          BoxShadow(color: color, blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ไอคอน
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color, // ลดความเข้มของพื้นหลังไอคอน
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),

          // หัวข้อ
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70, // ชัดกว่าการใช้ opacity แบบ manual
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),

          // ค่าที่แสดง — ให้ชัดที่สุด!
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: TextStyle(
                color: Colors.white, // ✅ ใช้สีขาวเต็ม — ชัดเจน!
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
