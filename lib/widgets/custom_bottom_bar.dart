import 'package:flutter/material.dart';

class CustomBottomBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomBar({
    Key? key,
    required this.currentIndex,
    required this.onTap,
  }) : super(key: key);

  @override
  _CustomBottomBarState createState() => _CustomBottomBarState();
}

class _CustomBottomBarState extends State<CustomBottomBar> {
  // 5 ปุ่ม: Pets, Mood, Home, Sleep Goals, Sleep Tracking
  final List<IconData> icons = [
    Icons.pets,        // index 0 → Pets
    Icons.mood,        // index 1 → Mood
    Icons.home,        // index 2 → Home (ตรงกลาง)
    Icons.alarm,       // index 3 → Sleep Goals (ใช้ alarm แทน bed ก็ได้)
    Icons.timeline,    // index 4 → Sleep Tracking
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