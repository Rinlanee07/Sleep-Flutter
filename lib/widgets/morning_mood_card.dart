import 'package:flutter/material.dart';

class MorningMoodCard extends StatelessWidget {
  final int? moodScore;
  final String? notes;

  const MorningMoodCard({super.key, this.moodScore, this.notes});

  String _getMoodText(int score) {
    switch (score) {
      case 1:
        return 'ตื่นมาง่วงมาก 😫';
      case 2:
        return 'ตื่นมาง่วง 😕';
      case 3:
        return 'ตื่นมาไม่สดชื่น 😐';
      case 4:
        return 'ตื่นมาสดชื่น 🙂';
      case 5:
        return 'ตื่นมาสดชื่นมากๆ 😄';
      default:
        return '–';
    }
  }

  Color _getMoodColor(int score) {
    switch (score) {
      case 1:
        return Colors.red[300]!;
      case 2:
        return Colors.orange[300]!;
      case 3:
        return Colors.yellow[600]!;
      case 4:
        return Colors.lightGreen[400]!;
      case 5:
        return Colors.green[400]!;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2E8C4).withOpacity(0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mood, size: 20, color: Colors.brown),
              ),
              const SizedBox(width: 12),
              const Text(
                'ความรู้สึกวันนี้',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.brown,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (moodScore != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getMoodText(moodScore!),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.brown,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: FractionallySizedBox(
                    widthFactor: moodScore! / 5,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _getMoodColor(moodScore!),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                if (notes != null && notes!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    '“$notes”',
                    style: const TextStyle(
                      fontSize: 15,
                      fontStyle: FontStyle.italic,
                      color: Color.fromARGB(255, 182, 175, 175),
                    ),
                  ),
                ],
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ยังไม่ได้บันทึกความรู้สึกวันนี้',
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(context, '/mood-score');
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('บันทึกความรู้สึก'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF2E8C4),
                    foregroundColor: Colors.brown,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
