// lib/widgets/llm_message_card.dart
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../config/theme.dart';

class LlmMessageCard extends StatelessWidget {
  final String message;
  final String riskLevel;
  final bool isLoading;

  const LlmMessageCard({super.key, required this.message,
      required this.riskLevel, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    final color = riskLevel == 'danger' ? AppTheme.riskDangerLight
        : riskLevel == 'warning' ? AppTheme.riskWarningLight
        : AppTheme.riskSafeLight;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [color.withOpacity(0.12), AppTheme.cardDark]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        boxShadow: [BoxShadow(color: color.withOpacity(0.08), blurRadius: 20)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8)),
              child: Icon(Icons.smart_toy_rounded, size: 16, color: color)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ANALISIS AI PLUVIALERT', style: TextStyle(
                fontFamily: 'IBMPlexMono', fontSize: 10,
                color: color, fontWeight: FontWeight.w500, letterSpacing: 0.5)),
              const Text('Powered by Claude · BMKG Data', style: TextStyle(
                fontFamily: 'IBMPlexMono', fontSize: 9, color: AppTheme.textMuted)),
            ]),
          ]),
          const SizedBox(height: 12),
          const Divider(color: AppTheme.dividerDark, height: 1),
          const SizedBox(height: 12),
          if (isLoading)
            Shimmer.fromColors(
              baseColor: AppTheme.dividerDark,
              highlightColor: AppTheme.cardDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 14, width: double.infinity,
                      decoration: BoxDecoration(color: Colors.white,
                          borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 8),
                  Container(height: 14, width: 220,
                      decoration: BoxDecoration(color: Colors.white,
                          borderRadius: BorderRadius.circular(4))),
                ]))
          else
            Text(message, style: const TextStyle(
              fontFamily: 'Poppins', fontSize: 15, color: AppTheme.textPrimary,
              height: 1.6, fontWeight: FontWeight.w500)),
        ]),
      ),
    );
  }
}
