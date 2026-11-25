// lib/widgets/risk_card.dart
import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/flood_point.dart';
import '../models/risk_assessment.dart';

class RiskCard extends StatelessWidget {
  final FloodPoint point;
  final RiskAssessment? assessment;
  final double? userLat;
  final double? userLon;
  const RiskCard({super.key, required this.point, this.assessment,
      this.userLat, this.userLon});

  @override
  Widget build(BuildContext context) {
    final risk = assessment?.riskLevel ?? point.currentRisk.name;
    final color = risk == 'danger' ? AppTheme.riskDangerLight
        : risk == 'warning' ? AppTheme.riskWarningLight : AppTheme.riskSafeLight;
    final bgColor = risk == 'danger' ? AppTheme.riskDanger.withOpacity(0.08)
        : risk == 'warning' ? AppTheme.riskWarning.withOpacity(0.08)
        : AppTheme.riskSafe.withOpacity(0.05);
    double? distanceM = (userLat != null && userLon != null)
        ? point.distanceTo(userLat!, userLon!) : null;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardDark, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25), width: 1)),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14))),
          child: Row(children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(
              shape: BoxShape.circle, color: color,
              boxShadow: [BoxShadow(color: color.withOpacity(0.7), blurRadius: 6)])),
            const SizedBox(width: 10),
            Expanded(child: Text(point.name, style: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13,
              color: AppTheme.textPrimary))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withOpacity(0.4))),
              child: Text(risk.toUpperCase(), style: TextStyle(
                fontFamily: 'IBMPlexMono', fontSize: 10,
                fontWeight: FontWeight.w500, color: color))),
          ])),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (assessment != null) ...[
              Text(assessment!.llmMessage, style: const TextStyle(
                fontFamily: 'Poppins', fontSize: 12,
                color: AppTheme.textSecondary, height: 1.5),
                maxLines: 3, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 10),
            ],
            Row(children: [
              _InfoChip(icon: Icons.history_rounded,
                  label: '${point.historicalFloodCount}x banjir'),
              const SizedBox(width: 8),
              if (assessment != null) _InfoChip(icon: Icons.psychology_rounded,
                  label: 'AI ${(assessment!.confidence * 100).toInt()}%', color: color),
              const Spacer(),
              if (distanceM != null) Row(children: [
                const Icon(Icons.near_me_rounded, size: 12, color: AppTheme.textMuted),
                const SizedBox(width: 3),
                Text(distanceM < 1000 ? '${distanceM.toInt()}m'
                    : '${(distanceM / 1000).toStringAsFixed(1)}km',
                  style: const TextStyle(fontFamily: 'IBMPlexMono',
                    fontSize: 11, color: AppTheme.textMuted)),
              ]),
            ]),
          ])),
      ]));
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon; final String label; final Color color;
  const _InfoChip({required this.icon, required this.label,
      this.color = AppTheme.textMuted});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: color), const SizedBox(width: 3),
      Text(label, style: TextStyle(fontFamily: 'IBMPlexMono', fontSize: 10, color: color)),
    ]);
}
