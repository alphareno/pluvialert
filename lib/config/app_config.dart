// lib/config/app_config.dart
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/flood_point.dart';

class AppConfig {
  AppConfig._();

  // ─── API Keys ───────────────────────────────────────────────────────────────
  static String get claudeApiKey => dotenv.env['CLAUDE_API_KEY'] ?? '';
  static String get bmkgApiKey => dotenv.env['BMKG_API_KEY'] ?? '';
  static String get bmkgBaseUrl =>
      dotenv.env['BMKG_BASE_URL'] ?? 'https://api.bmkg.go.id/publik';
  static String get googleMapsApiKey => dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  // ─── Konfigurasi ───────────────────────────────────────────────────────────
  static const double geofenceRadiusMeter = 5000;
  static const int riskUpdateIntervalMinutes = 15;
  static const int cacheDurationHours = 24;

  // ─── LLM Config ────────────────────────────────────────────────────────────
  static const String claudeModel = 'claude-sonnet-4-20250514';
  static const int claudeMaxTokens = 300;

  // ─── Default Map Center (Malang Kota) ──────────────────────────────────────
  static const LatLng malangCenter = LatLng(-7.9797, 112.6304);
  static const double defaultZoom = 13.0;

  // ─── 9 Titik Rawan Banjir Kota Malang ──────────────────────────────────────
  // Koordinat berdasarkan data historis BPBD Malang
  static final List<FloodPoint> malangFloodHotspots = [
    FloodPoint(
      id: 'fp_001',
      name: 'Jl. Sulfat',
      description: 'Area rawan banjir kiriman dari Sungai Brantas',
      location: const LatLng(-7.9645, 112.6421),
      historicalFloodCount: 12,
      maxWaterLevelCm: 85,
      drainageCapacityM3s: 1.2,
    ),
    FloodPoint(
      id: 'fp_002',
      name: 'Jl. Tlogomas',
      description: 'Pertemuan aliran dari perbukitan Batu',
      location: const LatLng(-7.9382, 112.5986),
      historicalFloodCount: 9,
      maxWaterLevelCm: 65,
      drainageCapacityM3s: 0.9,
    ),
    FloodPoint(
      id: 'fp_003',
      name: 'Jl. Raya Sawojajar',
      description: 'Saluran drainase kapasitas rendah',
      location: const LatLng(-7.9912, 112.6589),
      historicalFloodCount: 15,
      maxWaterLevelCm: 90,
      drainageCapacityM3s: 0.8,
    ),
    FloodPoint(
      id: 'fp_004',
      name: 'Jl. Soekarno Hatta - Dinoyo',
      description: 'Persilangan sungai dan jalan utama',
      location: const LatLng(-7.9532, 112.6124),
      historicalFloodCount: 8,
      maxWaterLevelCm: 55,
      drainageCapacityM3s: 1.5,
    ),
    FloodPoint(
      id: 'fp_005',
      name: 'Jl. Ijen - Oro-oro Dowo',
      description: 'Area cekungan dekat pusat kota',
      location: const LatLng(-7.9754, 112.6201),
      historicalFloodCount: 6,
      maxWaterLevelCm: 40,
      drainageCapacityM3s: 1.1,
    ),
    FloodPoint(
      id: 'fp_006',
      name: 'Jl. Ciliwung - Pisang Candi',
      description: 'Luapan Sungai Metro musim hujan',
      location: const LatLng(-7.9687, 112.6058),
      historicalFloodCount: 11,
      maxWaterLevelCm: 75,
      drainageCapacityM3s: 1.0,
    ),
    FloodPoint(
      id: 'fp_007',
      name: 'Jl. Muharto - Ciptomulyo',
      description: 'Area dataran rendah dekat Sungai Brantas',
      location: const LatLng(-8.0021, 112.6378),
      historicalFloodCount: 14,
      maxWaterLevelCm: 100,
      drainageCapacityM3s: 0.7,
    ),
    FloodPoint(
      id: 'fp_008',
      name: 'Jl. Raya Blimbing',
      description: 'Pintu air Ngaglik sering meluap',
      location: const LatLng(-7.9489, 112.6412),
      historicalFloodCount: 10,
      maxWaterLevelCm: 70,
      drainageCapacityM3s: 1.3,
    ),
    FloodPoint(
      id: 'fp_009',
      name: 'Jl. Letjen Sutoyo - Mergosono',
      description: 'Pengaruh backwater Sungai Bango',
      location: const LatLng(-8.0098, 112.6521),
      historicalFloodCount: 7,
      maxWaterLevelCm: 50,
      drainageCapacityM3s: 1.4,
    ),
  ];

  // ─── Posko BPBD Kota Malang ─────────────────────────────────────────────────
  static final List<Map<String, dynamic>> bpbdPosts = [
    {
      'id': 'bpbd_001',
      'name': 'Posko BPBD Kota Malang (Pusat)',
      'address': 'Jl. Raden Intan No. 1, Malang',
      'phone': '(0341) 325-985',
      'lat': -7.9757,
      'lon': 112.6321,
      'capacity': 200,
    },
    {
      'id': 'bpbd_002',
      'name': 'Posko Evakuasi Sukun',
      'address': 'Kantor Kecamatan Sukun, Malang',
      'phone': '(0341) 801-234',
      'lat': -8.0087,
      'lon': 112.6198,
      'capacity': 150,
    },
    {
      'id': 'bpbd_003',
      'name': 'Posko Evakuasi Blimbing',
      'address': 'GOR Blimbing, Malang',
      'phone': '(0341) 478-901',
      'lat': -7.9432,
      'lon': 112.6398,
      'capacity': 180,
    },
  ];
}
