import 'package:flutter/material.dart';

class CustomBottomBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomBar({
    Key? key,
    this.currentIndex = 0,
    required this.onTap,
  }) : super(key: key);

  @override
  _CustomBottomBarState createState() => _CustomBottomBarState();
}

class _CustomBottomBarState extends State<CustomBottomBar> {
  final List<IconData> icons = [
    Icons.nights_stay,
    Icons.notifications_none,
    Icons.music_note,
    Icons.bar_chart,
  ];

  final Gradient selectedGradient = const LinearGradient(
    colors: [
      Color(0xFF7267EF),
      Color(0xFFEF67E6),
      Color(0xFF67D8EF),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(
          icons.length,
          (index) {
            final isSelected = widget.currentIndex == index;
            return GestureDetector(
              onTap: () => widget.onTap(index),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  // ถ้าเลือก ให้ใช้ gradient เป็นพื้นหลัง และเพิ่มเงาเล็กน้อย
                  gradient: isSelected ? selectedGradient : null,
                  color: isSelected ? null : Colors.transparent,
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                // แสดงไอคอนปกติ — ไม่ใช้ ShaderMask เพื่อให้ไอคอนเห็นชัด
                child: Icon(
                  icons[index],
                  size: 24,
                  color: isSelected ? Colors.white : Colors.grey[400],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}


extension on Rect {
  // Helper to create a solid color Shader for unselected icons
  Shader bgShader(Color color) {
    return LinearGradient(colors: [color, color]).createShader(this);
  }
}