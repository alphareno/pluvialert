// lib/screens/report_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../config/theme.dart';
import '../models/user_report.dart';
import '../providers/risk_provider.dart';
import '../services/firebase_service.dart';
import '../services/cache_service.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});
  @override ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  final _descCtrl = TextEditingController();
  final _picker = ImagePicker();
  File? _selectedImage;
  double _waterLevel = 20.0;
  bool _isSubmitting = false;
  bool _submitted = false;
  List<UserReport> _localReports = [];

  @override
  void initState() {
    super.initState();
    _loadLocalReports();
  }

  Future<void> _loadLocalReports() async {
    final reports = await CacheService().loadLocalReports();
    setState(() => _localReports = reports);
  }

  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_rounded, color: AppTheme.accentCyan),
            title: const Text('Foto Kamera', style: TextStyle(color: AppTheme.textPrimary)),
            onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded, color: AppTheme.accentCyan),
            title: const Text('Galeri Foto', style: TextStyle(color: AppTheme.textPrimary)),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ])));
    if (source == null) return;
    final xFile = await _picker.pickImage(
        source: source, maxWidth: 1080, imageQuality: 75);
    if (xFile != null) setState(() => _selectedImage = File(xFile.path));
  }

  Future<void> _submit() async {
    final state = ref.read(riskProvider);
    if (state.userPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('GPS tidak terdeteksi. Aktifkan lokasi terlebih dahulu.'),
          backgroundColor: AppTheme.riskDanger));
      return;
    }
    if (_descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Isi keterangan genangan terlebih dahulu.'),
          backgroundColor: AppTheme.riskWarning));
      return;
    }

    setState(() => _isSubmitting = true);

    final report = UserReport(
      id: const Uuid().v4(),
      lat: state.userPosition!.latitude,
      lon: state.userPosition!.longitude,
      locationName: 'Lokasi Saya (${state.userPosition!.latitude.toStringAsFixed(4)}, '
          '${state.userPosition!.longitude.toStringAsFixed(4)})',
      description: _descCtrl.text.trim(),
      waterLevelEstimateCm: _waterLevel,
      createdAt: DateTime.now(),
      userId: 'anon',
    );

    final success = await FirebaseService().uploadUserReport(report);
    setState(() { _isSubmitting = false; _submitted = true; });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(success
            ? '✅ Laporan terkirim! Terima kasih atas kontribusi Anda.'
            : '📱 Laporan tersimpan lokal. Akan dikirim saat online.'),
        backgroundColor: success ? AppTheme.riskSafe : AppTheme.riskWarning));
    }

    await _loadLocalReports();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() { _submitted = false; _descCtrl.clear();
          _selectedImage = null; _waterLevel = 20; });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryDeep,
      appBar: AppBar(
        title: const Text('Lapor Genangan'),
        backgroundColor: AppTheme.primaryDeep,
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.dividerDark))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Info banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.accentCyan.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.accentCyan.withOpacity(0.2))),
            child: const Row(children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.accentCyan),
              SizedBox(width: 10),
              Expanded(child: Text(
                'Laporan Anda membantu AI PLUVIALERT lebih akurat mendeteksi banjir '
                'dan melindungi warga Malang.',
                style: TextStyle(fontFamily: 'Poppins', fontSize: 12,
                    color: AppTheme.textSecondary, height: 1.4))),
            ])),
          const SizedBox(height: 20),

          // Form
          const Text('Keterangan Genangan *', style: TextStyle(
            fontFamily: 'Poppins', fontWeight: FontWeight.w600,
            fontSize: 13, color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
            decoration: const InputDecoration(
              hintText: 'Contoh: Air menggenang setinggi lutut di depan Indomaret...',
              hintStyle: TextStyle(fontSize: 13)),
          ),
          const SizedBox(height: 20),

          // Water level slider
          Row(children: [
            const Text('Estimasi Tinggi Genangan', style: TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w600,
              fontSize: 13, color: AppTheme.textPrimary)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.accentCyan.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20)),
              child: Text('${_waterLevel.toInt()} cm', style: const TextStyle(
                fontFamily: 'IBMPlexMono', fontSize: 13,
                color: AppTheme.accentCyan, fontWeight: FontWeight.w500))),
          ]),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: AppTheme.accentCyan,
              inactiveTrackColor: AppTheme.dividerDark,
              thumbColor: AppTheme.accentCyan,
              overlayColor: AppTheme.accentCyan.withOpacity(0.2)),
            child: Slider(
              value: _waterLevel, min: 5, max: 200, divisions: 39,
              onChanged: (v) => setState(() => _waterLevel = v))),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: const [
            Text('Basah', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
            Text('Mata kaki', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
            Text('Lutut', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
            Text('Pinggang+', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
          ]),
          const SizedBox(height: 20),

          // Photo
          const Text('Foto Genangan (Opsional)', style: TextStyle(
            fontFamily: 'Poppins', fontWeight: FontWeight.w600,
            fontSize: 13, color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              height: 140,
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _selectedImage != null
                      ? AppTheme.accentCyan : AppTheme.dividerDark,
                  style: BorderStyle.solid)),
              child: _selectedImage != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(_selectedImage!, fit: BoxFit.cover,
                          width: double.infinity))
                  : const Column(mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_rounded, size: 36,
                            color: AppTheme.textMuted),
                        SizedBox(height: 8),
                        Text('Tap untuk menambah foto', style: TextStyle(
                            fontFamily: 'Poppins', fontSize: 12,
                            color: AppTheme.textMuted)),
                      ]))),
          const SizedBox(height: 28),

          // Submit button
          SizedBox(
            width: double.infinity, height: 50,
            child: ElevatedButton(
              onPressed: (_isSubmitting || _submitted) ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: _submitted
                    ? AppTheme.riskSafe : AppTheme.primaryBlue,
                disabledBackgroundColor: _submitted
                    ? AppTheme.riskSafe : AppTheme.dividerDark),
              child: _isSubmitting
                  ? const SizedBox(width: 22, height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(_submitted ? '✅ Laporan Terkirim!'
                      : '📍 Kirim Laporan Genangan',
                      style: const TextStyle(fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600, fontSize: 15)))),
          const SizedBox(height: 28),

          // Local reports
          if (_localReports.isNotEmpty) ...[
            const Text('Laporan Tersimpan Lokal', style: TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w600,
              fontSize: 13, color: AppTheme.textPrimary)),
            const SizedBox(height: 8),
            ..._localReports.take(5).map((r) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cardDark, borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.dividerDark)),
              child: Row(children: [
                const Icon(Icons.water_rounded, size: 16,
                    color: AppTheme.accentCyan),
                const SizedBox(width: 10),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.description, maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12,
                        color: AppTheme.textSecondary)),
                  Text('${r.waterLevelEstimateCm.toInt()} cm  •  '
                    '${r.createdAt.day}/${r.createdAt.month}',
                    style: const TextStyle(fontFamily: 'IBMPlexMono',
                        fontSize: 10, color: AppTheme.textMuted)),
                ])),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: r.isVerified
                        ? AppTheme.riskSafe.withOpacity(0.2)
                        : AppTheme.riskWarning.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6)),
                  child: Text(r.isVerified ? 'Terverif.' : 'Lokal',
                    style: TextStyle(fontFamily: 'IBMPlexMono', fontSize: 9,
                      color: r.isVerified
                          ? AppTheme.riskSafeLight : AppTheme.riskWarningLight))),
              ]))),
          ],
          const SizedBox(height: 80),
        ]),
      ),
    );
  }

  @override
  void dispose() { _descCtrl.dispose(); super.dispose(); }
}
