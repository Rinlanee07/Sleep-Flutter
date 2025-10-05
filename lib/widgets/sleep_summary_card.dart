import 'package:flutter/material.dart';

class SleepSummaryCard extends StatelessWidget {
  final double? avgScore;
  final double? avgEfficiency;
  final int? totalSessions;

  const SleepSummaryCard({
    super.key,
    this.avgScore,
    this.avgEfficiency,
    this.totalSessions,
  });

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
                child: const Icon(
                  Icons.analytics,
                  size: 20,
                  color: Colors.brown,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                '7 วันล่าสุด',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.brown,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildStatItem(
            'คะแนนการนอนเฉลี่ย',
            '${_formatNumber(avgScore)}/100',
            Icons.star,
          ),
          const SizedBox(height: 12),
          _buildStatItem(
            'ประสิทธิภาพการนอน',
            '${_formatNumber(avgEfficiency)}%',
            Icons.bolt,
          ),
          const SizedBox(height: 12),
          _buildStatItem(
            'จำนวนคืนที่ติดตาม',
            '$totalSessions คืน',
            Icons.nights_stay,
          ),
        ],
      ),
    );
  }

  String _formatNumber(double? value) {
    if (value == null) return '–';
    return value.isNaN ? '–' : value.toStringAsFixed(1);
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.brown,
          ),
        ),
      ],
    );
  }
}
