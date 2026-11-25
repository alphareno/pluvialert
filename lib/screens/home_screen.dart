// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../providers/risk_provider.dart';
import '../widgets/risk_card.dart';
import '../widgets/llm_message_card.dart';
import '../widgets/weather_banner.dart';
import 'map_screen.dart';
import 'report_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riskProvider);
    return Scaffold(
      backgroundColor: AppTheme.primaryDeep,
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _HomeTab(
            state: state,
            onRefresh: () => ref.read(riskProvider.notifier).refresh(),
          ),
          const MapScreen(),
          const ReportScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppTheme.cardDark,
          border: Border(top: BorderSide(color: AppTheme.dividerDark, width: 1))),
        child: SafeArea(
          child: BottomNavigationBar(
            currentIndex: _tabIndex,
            onTap: (i) => setState(() => _tabIndex = i),
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedItemColor: AppTheme.accentCyan,
            unselectedItemColor: AppTheme.textMuted,
            items: const [
              BottomNavigationBarItem(
                  icon: Icon(Icons.home_rounded), label: 'Beranda'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.map_rounded), label: 'Peta Risiko'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.report_problem_rounded), label: 'Lapor'),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final RiskState state;
  final VoidCallback onRefresh;
  const _HomeTab({required this.state, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true, snap: true, pinned: false,
          backgroundColor: AppTheme.primaryDeep,
          title: Row(children: [
            const Icon(Icons.water_drop_rounded,
                color: AppTheme.accentCyan, size: 22),
            const SizedBox(width: 8),
            const Text('PLUVIALERT',
              style: TextStyle(fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700, fontSize: 18)),
            const Spacer(),
            if (state.isOffline)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.riskWarning.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.riskWarning, width: 0.5)),
                child: const Text('OFFLINE', style: TextStyle(
                  fontFamily: 'IBMPlexMono', fontSize: 9,
                  color: AppTheme.riskWarningLight))),
            IconButton(
              icon: state.isLoading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppTheme.accentCyan))
                  : const Icon(Icons.refresh_rounded),
              onPressed: state.isLoading ? null : onRefresh),
          ]),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _StatusHeader(state: state),
              const SizedBox(height: 14),

              // ── LLM Core Feature ──────────────────────────────────────────
              LlmMessageCard(
                message: state.isLoading
                    ? 'Menganalisis data cuaca dan risiko banjir...'
                    : state.overallLlmMessage,
                riskLevel: state.overallRiskLevel,
                isLoading: state.isLoading),
              const SizedBox(height: 14),

              // ── Weather ───────────────────────────────────────────────────
              if (state.weather != null) ...[
                WeatherBanner(weather: state.weather!),
                const SizedBox(height: 20),
              ],

              // ── Titik Rawan ───────────────────────────────────────────────
              Row(children: [
                const Text('9 Titik Rawan Malang',
                  style: TextStyle(fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600, fontSize: 15,
                      color: AppTheme.textPrimary)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.accentCyan.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20)),
                  child: const Text('Real-time', style: TextStyle(
                    fontFamily: 'IBMPlexMono', fontSize: 10,
                    color: AppTheme.accentCyan))),
              ]),
              const SizedBox(height: 4),
              const Text('Pembaruan otomatis setiap 15 menit dari BMKG',
                style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
              const SizedBox(height: 12),

              ...state.floodPoints.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: RiskCard(
                  point: p,
                  assessment: state.assessments[p.id],
                  userLat: state.userPosition?.latitude,
                  userLon: state.userPosition?.longitude,
                ),
              )),

              // ── BPBD Info ─────────────────────────────────────────────────
              _BpbdCard(),
              const SizedBox(height: 20),
            ]),
          ),
        ),
      ],
    );
  }
}

class _StatusHeader extends StatelessWidget {
  final RiskState state;
  const _StatusHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    final risk = state.overallRiskLevel;
    final color = risk == 'danger' ? AppTheme.riskDangerLight
        : risk == 'warning' ? AppTheme.riskWarningLight : AppTheme.riskSafeLight;
    final label = risk == 'danger' ? '🚨 STATUS DARURAT'
        : risk == 'warning' ? '⚠️ STATUS WASPADA' : '✅ STATUS AMAN';
    final now = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(DateTime.now());

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.4), width: 1.5),
        boxShadow: [BoxShadow(color: color.withOpacity(0.12), blurRadius: 20)]),
      child: Row(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontFamily: 'IBMPlexMono',
            fontSize: 13, fontWeight: FontWeight.w600, color: color)),
          const SizedBox(height: 2),
          Text(now, style: const TextStyle(fontFamily: 'IBMPlexMono',
              fontSize: 10, color: AppTheme.textMuted)),
        ]),
        const Spacer(),
        if (state.userPosition != null)
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const Text('Lokasi terdeteksi', style: TextStyle(
                fontSize: 10, color: AppTheme.textMuted)),
            Row(children: [
              const Icon(Icons.location_on_rounded, size: 11,
                  color: AppTheme.accentCyan),
              const SizedBox(width: 2),
              Text(
                '${state.userPosition!.latitude.toStringAsFixed(4)}, '
                '${state.userPosition!.longitude.toStringAsFixed(4)}',
                style: const TextStyle(fontFamily: 'IBMPlexMono',
                    fontSize: 10, color: AppTheme.accentCyan)),
            ]),
          ]),
      ]),
    );
  }
}

class _BpbdCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.dividerDark)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.local_police_rounded, size: 16, color: AppTheme.accentCyan),
          SizedBox(width: 8),
          Text('POSKO BPBD TERDEKAT', style: TextStyle(
            fontFamily: 'IBMPlexMono', fontSize: 10,
            color: AppTheme.accentCyan, letterSpacing: 0.5)),
        ]),
        const SizedBox(height: 12),
        _BpbdRow('BPBD Kota Malang (Pusat)', 'Jl. Raden Intan No. 1', '0341-325985'),
        const Divider(color: AppTheme.dividerDark, height: 16),
        _BpbdRow('Posko Evakuasi Sukun', 'Kantor Kecamatan Sukun', '0341-801234'),
        const Divider(color: AppTheme.dividerDark, height: 16),
        _BpbdRow('Posko Evakuasi Blimbing', 'GOR Blimbing Malang', '0341-478901'),
      ]),
    );
  }
}

class _BpbdRow extends StatelessWidget {
  final String name, address, phone;
  const _BpbdRow(this.name, this.address, this.phone);

  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: const TextStyle(fontFamily: 'Poppins',
            fontWeight: FontWeight.w500, fontSize: 12,
            color: AppTheme.textPrimary)),
        Text(address, style: const TextStyle(fontSize: 11,
            color: AppTheme.textMuted)),
      ])),
    TextButton.icon(
      onPressed: () {},
      icon: const Icon(Icons.call_rounded, size: 14),
      label: Text(phone, style: const TextStyle(
          fontFamily: 'IBMPlexMono', fontSize: 11)),
      style: TextButton.styleFrom(
        foregroundColor: AppTheme.accentCyan,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero),
    ),
  ]);
}
