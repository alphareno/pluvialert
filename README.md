# PLUVIALERT — Sistem Peringatan Dini Banjir Kota Malang
**PKM-KC 2026 · Universitas Brawijaya**

## Quick Setup (20 menit)

### 1. Prerequisites
```bash
# Install Flutter SDK 3.22+
# Download: https://flutter.dev/docs/get-started/install/linux

# Install Firebase CLI
npm install -g firebase-tools

# Install FlutterFire CLI
dart pub global activate flutterfire_cli
```

### 2. Clone & Setup
```bash
cd pluvialert/
flutter pub get
```

### 3. Isi .env (WAJIB sebelum run)
```
CLAUDE_API_KEY=sk-ant-xxxxx          # dari console.anthropic.com
BMKG_API_KEY=xxxxx                   # dari BMKG Open Data
GOOGLE_MAPS_API_KEY=AIzaxxxxx        # dari Google Cloud Console
```

### 4. Setup Firebase
```bash
# Login Firebase
firebase login

# Init project (pilih Firestore + Functions + Storage + FCM)
firebase init

# Konfigurasi FlutterFire (generate google-services.json otomatis)
flutterfire configure --project=YOUR_FIREBASE_PROJECT_ID
```

### 5. Deploy Cloud Functions (Backend LLM)
```bash
cd functions/
npm install
cd ..

# Set API key sebagai Firebase secret
firebase functions:secrets:set CLAUDE_API_KEY

# Deploy
firebase deploy --only functions
```

### 6. Jalankan App
```bash
# Dev mode (emulator/device)
flutter run

# Build APK release
flutter build apk --release --split-per-abi
# Output: build/app/outputs/apk/release/
```

---

## Arsitektur

```
PLUVIALERT
├── Flutter App (Android 10+)
│   ├── Screens: Beranda, Peta Risiko, Lapor Genangan
│   ├── Geofencing: 9 titik rawan × 5km radius
│   ├── Offline: Cache 24 jam + static data
│   └── TFLite: Fallback ML offline
│
├── Firebase Cloud Functions (Node.js 20)
│   ├── assessRisk: ML Random Forest + Claude LLM
│   ├── scheduledRiskUpdate: Tiap 15 menit → FCM push
│   └── verifyUserReport: Auto-moderasi laporan warga
│
├── BMKG API
│   ├── GET /cuaca/{lat},{lon} — curah hujan real-time
│   └── GET /peringatan — status darurat
│
└── Claude API (claude-sonnet-4-20250514)
    └── Plain Language Engine: data teknis → pesan sederhana
```

## 9 Titik Rawan Banjir Malang

| ID | Lokasi | Koordinat | Riwayat Banjir |
|----|--------|-----------|---------------|
| fp_001 | Jl. Sulfat | -7.9645, 112.6421 | 12x |
| fp_002 | Jl. Tlogomas | -7.9382, 112.5986 | 9x |
| fp_003 | Jl. Raya Sawojajar | -7.9912, 112.6589 | 15x |
| fp_004 | Jl. Soekarno Hatta | -7.9532, 112.6124 | 8x |
| fp_005 | Jl. Ijen - Oro-oro Dowo | -7.9754, 112.6201 | 6x |
| fp_006 | Jl. Ciliwung | -7.9687, 112.6058 | 11x |
| fp_007 | Jl. Muharto - Ciptomulyo | -8.0021, 112.6378 | 14x |
| fp_008 | Jl. Raya Blimbing | -7.9489, 112.6412 | 10x |
| fp_009 | Jl. Letjen Sutoyo | -8.0098, 112.6521 | 7x |

## LLM Plain Language Engine — Cara Kerja

```
BMKG Data (teknis) 
    → ML Random Forest (klasifikasi: aman/waspada/darurat)
    → Claude claude-sonnet-4-20250514 (terjemahan plain language)
    → Output: "Hujan deras 2 jam lagi di Jl. Sulfat. 
               Naikan kendaraan ke tempat tinggi sekarang."
```

**Contoh output LLM:**
- AMAN: "Cuaca di Jl. Tlogomas aman saat ini. Tetap pantau aplikasi jika hujan mulai deras."
- WASPADA: "Hujan sedang terus turun di Sawojajar. Hindari parkir di jalan rendah dan siapkan tas darurat."
- DARURAT: "Air kiriman sudah mengancam Jl. Muharto! Segera naikan barang ke lantai atas dan hubungi BPBD di 0341-325985."

## Kontak BPBD Kota Malang

- **BPBD Kota Malang:** 0341-325985
- **Posko Evakuasi Sukun:** 0341-801234
- **Posko Evakuasi Blimbing:** 0341-478901
- **Emergency:** 112
