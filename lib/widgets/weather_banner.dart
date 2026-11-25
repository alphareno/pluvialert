// lib/widgets/weather_banner.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/weather_data.dart';

class WeatherBanner extends StatelessWidget {
  final WeatherData weather;
  const WeatherBanner({super.key, required this.weather});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.dividerDark)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.cloud_rounded, size: 14, color: AppTheme.accentCyan),
          const SizedBox(width: 6),
          const Text('DATA BMKG REAL-TIME', style: TextStyle(
            fontFamily: 'IBMPlexMono', fontSize: 10,
            color: AppTheme.accentCyan, letterSpacing: 0.5)),
          const Spacer(),
          if (weather.isFromCache) Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.riskWarning.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.riskWarning.withOpacity(0.3))),
            child: const Text('CACHE', style: TextStyle(
              fontFamily: 'IBMPlexMono', fontSize: 9,
              color: AppTheme.riskWarningLight))),
          const SizedBox(width: 4),
          Text(DateFormat('HH:mm').format(weather.timestamp),
            style: const TextStyle(fontFamily: 'IBMPlexMono',
                fontSize: 10, color: AppTheme.textMuted)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _WeatherStat(
            label: 'Curah Hujan', value: '${weather.rainfallMmPerHour.toStringAsFixed(1)} mm/j',
            icon: Icons.water_drop_rounded,
            color: weather.isHeavyRain ? AppTheme.riskWarningLight : AppTheme.textSecondary)),
          Expanded(child: _WeatherStat(
            label: 'Prakiraan 2j', value: '${weather.rainfallMmNext2Hours.toStringAsFixed(1)} mm',
            icon: Icons.schedule_rounded,
            color: weather.rainfallMmNext2Hours > 15
                ? AppTheme.riskDangerLight : AppTheme.textSecondary)),
          Expanded(child: _WeatherStat(
            label: 'Kelembaban', value: '${weather.humidity.toInt()}%',
            icon: Icons.water_outlined,
            color: AppTheme.textSecondary)),
        ]),
        if (weather.hasBmkgAlert && weather.bmkgAlertMessage != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.riskDanger.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.riskDangerLight.withOpacity(0.3))),
            child: Row(children: [
              const Icon(Icons.warning_rounded, size: 14,
                  color: AppTheme.riskDangerLight),
              const SizedBox(width: 6),
              Expanded(child: Text(weather.bmkgAlertMessage!,
                style: const TextStyle(fontFamily: 'Poppins', fontSize: 11,
                    color: AppTheme.riskDangerLight, height: 1.4),
                maxLines: 2, overflow: TextOverflow.ellipsis)),
            ])),
        ],
      ]),
    );
  }
}

class _WeatherStat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;

  const _WeatherStat({required this.label, required this.value,
      required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(fontFamily: 'IBMPlexMono',
          fontSize: 12, fontWeight: FontWeight.w500, color: color)),
      Text(label, style: const TextStyle(fontFamily: 'Poppins',
          fontSize: 9, color: AppTheme.textMuted),
        textAlign: TextAlign.center),
    ]);
}
