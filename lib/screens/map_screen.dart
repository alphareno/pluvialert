// lib/screens/map_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../config/app_config.dart';
import '../models/risk_assessment.dart';
import '../config/theme.dart';
import '../models/flood_point.dart';
import '../models/risk_level.dart';
import '../providers/risk_provider.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});
  @override ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Circle> _circles = {};
  FloodPoint? _selectedPoint;
  bool _showGeofences = true;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riskProvider);
    _buildMapOverlays(state);

    return Scaffold(
      backgroundColor: AppTheme.primaryDeep,
      body: Stack(children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
              target: AppConfig.malangCenter, zoom: AppConfig.defaultZoom),
          onMapCreated: (c) => _mapController = c,
          markers: _markers,
          circles: _showGeofences ? _circles : {},
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          mapType: MapType.normal,
          compassEnabled: false,
          zoomControlsEnabled: false,
          style: _mapStyle,
          onTap: (_) => setState(() => _selectedPoint = null),
        ),

        // ── App Bar overlay ────────────────────────────────────────────────
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.dividerDark)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.map_rounded, size: 16, color: AppTheme.accentCyan),
                  SizedBox(width: 8),
                  Text('PETA RISIKO BANJIR', style: TextStyle(
                    fontFamily: 'IBMPlexMono', fontSize: 11,
                    color: AppTheme.textPrimary, fontWeight: FontWeight.w500)),
                ])),
              const Spacer(),
              // Geofence toggle
              GestureDetector(
                onTap: () => setState(() => _showGeofences = !_showGeofences),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _showGeofences
                        ? AppTheme.accentCyan.withOpacity(0.15)
                        : AppTheme.cardDark.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _showGeofences
                        ? AppTheme.accentCyan : AppTheme.dividerDark)),
                  child: Text('5km Zone',
                    style: TextStyle(fontFamily: 'IBMPlexMono', fontSize: 11,
                      color: _showGeofences
                          ? AppTheme.accentCyan : AppTheme.textMuted)))),
              const SizedBox(width: 8),
              // My location button
              GestureDetector(
                onTap: _goToMyLocation,
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.dividerDark)),
                  child: const Icon(Icons.my_location_rounded,
                      size: 18, color: AppTheme.accentCyan))),
            ]),
          ),
        ),

        // ── Legend ────────────────────────────────────────────────────────
        Positioned(
          left: 12, bottom: _selectedPoint != null ? 180 : 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.cardDark.withOpacity(0.95),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.dividerDark)),
            child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LegendRow(AppTheme.riskSafeLight, 'Aman'),
                const SizedBox(height: 4),
                _LegendRow(AppTheme.riskWarningLight, 'Waspada'),
                const SizedBox(height: 4),
                _LegendRow(AppTheme.riskDangerLight, 'Darurat'),
              ]),
          )),

        // ── Point detail bottom sheet ──────────────────────────────────────
        if (_selectedPoint != null) _PointDetailSheet(
          point: _selectedPoint!,
          assessment: ref.read(riskProvider).assessments[_selectedPoint!.id],
          onClose: () => setState(() => _selectedPoint = null),
        ),
      ]),
    );
  }

  void _buildMapOverlays(RiskState state) {
    _markers.clear();
    _circles.clear();

    for (final point in state.floodPoints) {
      final assessment = state.assessments[point.id];
      final riskStr = assessment?.riskLevel ?? point.currentRisk.name;
      final color = riskStr == 'danger' ? AppTheme.riskDangerLight
          : riskStr == 'warning' ? AppTheme.riskWarningLight
          : AppTheme.riskSafeLight;

      _markers.add(Marker(
        markerId: MarkerId(point.id),
        position: point.location,
        infoWindow: InfoWindow(title: point.name),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          riskStr == 'danger' ? BitmapDescriptor.hueRed
              : riskStr == 'warning' ? BitmapDescriptor.hueOrange
              : BitmapDescriptor.hueGreen),
        onTap: () => setState(() => _selectedPoint = point),
      ));

      // Geofence circle
      _circles.add(Circle(
        circleId: CircleId('geo_${point.id}'),
        center: point.location,
        radius: AppConfig.geofenceRadiusMeter,
        fillColor: color.withOpacity(0.06),
        strokeColor: color.withOpacity(0.25),
        strokeWidth: 1,
      ));
    }
  }

  void _goToMyLocation() {
    final state = ref.read(riskProvider);
    if (state.userPosition != null) {
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(
        LatLng(state.userPosition!.latitude, state.userPosition!.longitude),
        15));
    }
  }

  static const String? _mapStyle = null; // Custom dark map style JSON optional
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendRow(this.color, this.label);
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(
          shape: BoxShape.circle, color: color)),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontFamily: 'Poppins',
          fontSize: 11, color: AppTheme.textSecondary)),
    ]);
}

class _PointDetailSheet extends StatelessWidget {
  final FloodPoint point;
  final dynamic assessment;
  final VoidCallback onClose;
  const _PointDetailSheet({required this.point, this.assessment,
      required this.onClose});

  @override
  Widget build(BuildContext context) {
    final risk = assessment?.riskLevel ?? point.currentRisk.name;
    final color = risk == 'danger' ? AppTheme.riskDangerLight
        : risk == 'warning' ? AppTheme.riskWarningLight : AppTheme.riskSafeLight;

    return Positioned(
      left: 0, right: 0, bottom: 0,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: color.withOpacity(0.3)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4),
              blurRadius: 20, offset: const Offset(0, -5))]),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 12, height: 12, decoration: BoxDecoration(
                  shape: BoxShape.circle, color: color,
                  boxShadow: [BoxShadow(color: color.withOpacity(0.6), blurRadius: 8)])),
                const SizedBox(width: 10),
                Expanded(child: Text(point.name, style: const TextStyle(
                  fontFamily: 'Poppins', fontWeight: FontWeight.w600,
                  fontSize: 15, color: AppTheme.textPrimary))),
                IconButton(icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: onClose, color: AppTheme.textMuted,
                    padding: EdgeInsets.zero, constraints: const BoxConstraints()),
              ]),
              const SizedBox(height: 4),
              Text(point.description, style: const TextStyle(
                  fontSize: 12, color: AppTheme.textSecondary)),
              const SizedBox(height: 12),
              if (assessment?.llmMessage != null) Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withOpacity(0.2))),
                child: Text(assessment.llmMessage, style: const TextStyle(
                  fontFamily: 'Poppins', fontSize: 13,
                  color: AppTheme.textPrimary, height: 1.5))),
              const SizedBox(height: 12),
              Row(children: [
                _StatBox('Riwayat Banjir', '${point.historicalFloodCount}x', Icons.history_rounded),
                const SizedBox(width: 8),
                _StatBox('Max Genangan', '${point.maxWaterLevelCm.toInt()} cm', Icons.height_rounded),
                const SizedBox(width: 8),
                if (assessment != null)
                  _StatBox('Keyakinan AI', '${(assessment.confidence * 100).toInt()}%',
                      Icons.psychology_rounded, color: color),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatBox(this.label, this.value, this.icon,
      {this.color = AppTheme.textSecondary});
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.primaryDeep,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.dividerDark)),
      child: Column(children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontFamily: 'IBMPlexMono',
            fontSize: 12, color: color, fontWeight: FontWeight.w500)),
        Text(label, style: const TextStyle(fontFamily: 'Poppins',
            fontSize: 9, color: AppTheme.textMuted), textAlign: TextAlign.center),
      ])));
}
