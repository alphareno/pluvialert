# PLUVIALERT — Testing & Demo Guide
**Untuk PKM-KC 2026 Presentasi & Pengujian**

---

## 🚀 Quick Start Tanpa API Key (Dev Mode)

```bash
# Clone project
cd pluvialert/

# Install Flutter deps
flutter pub get

# Download fonts
python3 download_assets.py

# Jalankan dalam DEV MODE (mock data, tanpa internet/API key)
flutter run --dart-define=DEV_MODE=true
```

> **Dev Mode** menggunakan data simulasi sehingga app bisa berjalan penuh
> tanpa BMKG API key, Claude API key, atau koneksi Firebase.

---

## 🧪 Skenario Testing

### Cara switch skenario mock:
Edit `lib/config/dev_config.dart`:
```dart
static const String mockScenario = 'flood'; // GANTI INI
```

| Skenario | Curah Hujan | Risiko Output | LLM Message |
|----------|-------------|---------------|-------------|
| `normal` | 0–3 mm/jam | ✅ AMAN | Santai, informatif |
| `heavyRain` | 12–20 mm/jam | ⚠️ WASPADA | Siaga, hindari jalan |
| `flood` | 28–40 mm/jam | 🚨 DARURAT | Evakuasi segera |
| `bmkgAlert` | 18–23 mm/jam | ⚠️ WASPADA + Alert | BMKG banner aktif |
| `offline` | Cache 24j | Apapun terakhir | Badge OFFLINE |

---

## 📱 Checklist Fitur MVP (untuk reviewer PKM)

### 1. Input BMKG API
- [ ] App menampilkan data curah hujan real-time di WeatherBanner
- [ ] Badge OFFLINE muncul jika tidak ada internet
- [ ] BMKG alert banner muncul saat status darurat aktif

### 2. ML Klasifikasi Risiko
- [ ] Setiap dari 9 titik rawan menampilkan badge AMAN/WASPADA/DARURAT
- [ ] Warna marker peta berubah sesuai risiko (hijau/kuning/merah)
- [ ] Confidence score AI tampil di tiap risk card (contoh: "AI 80%")

### 3. LLM Plain Language Engine ⭐ (USP Utama)
- [ ] LlmMessageCard di atas home screen menampilkan pesan bahasa Indonesia sederhana
- [ ] Pesan TIDAK mengandung istilah teknis (mm/jam, threshold, probabilitas)
- [ ] Pesan berubah sesuai skenario: lebih urgen saat DARURAT
- [ ] Fallback message muncul jika Claude API timeout

### 4. Geofencing
- [ ] Circle 5km tampil di peta (toggle "5km Zone")
- [ ] Notifikasi muncul saat simulator masuk area titik rawan
- [ ] (Fisik) Test dengan GPS device di sekitar Jl. Sulfat area

### 5. Push Notification FCM
- [ ] Notifikasi background diterima saat app ditutup
- [ ] Notifikasi memuat pesan dari LLM (bukan template generic)
- [ ] Channel ID `pluvialert_flood_warning` terdaftar di Android

### 6. Peta Risiko
- [ ] 9 marker tampil di peta Malang
- [ ] Marker warna merah = darurat, kuning = waspada, hijau = aman
- [ ] Tap marker → bottom sheet detail + LLM message
- [ ] Tombol "Lokasi Saya" berfungsi

### 7. Offline Mode
- [ ] Matikan internet → app masih tampil data (badge OFFLINE)
- [ ] Data tersedia minimal 24 jam setelah terakhir online
- [ ] Titik rawan statis tetap tampil di peta offline

### 8. User Report
- [ ] Form laporan terbuka di tab "Lapor"
- [ ] Slider estimasi tinggi genangan berfungsi
- [ ] Foto bisa dipilih dari galeri/kamera
- [ ] Laporan tersimpan lokal jika offline (tampil di "Laporan Tersimpan Lokal")

---

## 🔧 Troubleshooting Umum

### Error: `Failed to load font Poppins`
```bash
python3 download_assets.py
flutter clean && flutter pub get
```

### Error: `google-services.json not found`
```bash
flutterfire configure --project=YOUR_FIREBASE_PROJECT_ID
# Pastikan file google-services.json ada di android/app/
```

### Error: `GoogleMapsSDK: API key invalid`
- Buka Google Cloud Console
- Enable "Maps SDK for Android"
- Tambahkan key ke `.env`: `GOOGLE_MAPS_API_KEY=AIza...`
- Rebuild: `flutter run`

### Error: `Cloud Function assessRisk 500`
- Cek Firebase Functions log: `firebase functions:log`
- Pastikan `CLAUDE_API_KEY` sudah di-set: `firebase functions:secrets:set CLAUDE_API_KEY`
- Gunakan Dev Mode sebagai fallback saat develop

### Build APK gagal (NDK error)
```bash
# Pastikan NDK version sesuai di android/app/build.gradle
ndkVersion "27.0.12077973"
# Install via Android Studio → SDK Manager → SDK Tools → NDK
```

---

## 📊 Demo Flow untuk Presentasi PKM (7 menit)

```
1. Buka app → Splash screen animasi (15 detik)
2. Home → tunjukkan LlmMessageCard dengan pesan bahasa Indonesia
3. Ganti skenario → flood → refresh → tunjukkan perubahan risiko jadi DARURAT
4. Buka tab Peta → tunjukkan 9 marker + circle geofencing 5km
5. Tap marker Jl. Sulfat → detail + LLM message
6. Buka tab Lapor → isi form + foto → kirim laporan
7. Matikan internet → tunjukkan badge OFFLINE, data tetap ada
8. Nyalakan internet → refresh → tunjukkan sinkronisasi
```

---

## 🎯 Nilai Jual PKM (USP Summary)

> **"Satu-satunya aplikasi peringatan banjir di Malang yang menggunakan
> LLM untuk menerjemahkan data teknis BMKG menjadi pesan yang bisa
> dimengerti ibu rumah tangga dan lansia."**

Kompetitor | Kekurangan
-----------|------------
BMKG App | Data teknis, tidak ada rekomendasi aksi
InfoBMKG | Nasional, tidak lokasi spesifik Malang
INARISK | Tidak real-time, tidak ada plain language
WhatsApp BPBD | Manual, tidak otomatis, tidak proaktif

**PLUVIALERT unique value:**
- ✅ LLM → pesan mudah dipahami (bukan data mentah)
- ✅ Geofencing 9 titik rawan → notifikasi proaktif
- ✅ Crowdsourcing laporan warga → data lebih akurat
- ✅ Offline mode → tetap berfungsi saat sinyal buruk
- ✅ Open data BMKG → tidak bergantung sensor mahal
