# Font Setup — PLUVIALERT

## Cara Cepat (Recommended)
```bash
# Di folder project pluvialert/
python3 download_assets.py
```

## Alternatif: google_fonts Package
Jika download_assets.py gagal (proxy/firewall kantor), pakai package:

### 1. pubspec.yaml — tambah dependency:
```yaml
dependencies:
  google_fonts: ^6.2.1
```

### 2. Hapus blok fonts di pubspec.yaml:
```yaml
# HAPUS bagian ini:
  fonts:
    - family: Poppins
      fonts: ...
    - family: IBMPlexMono
      fonts: ...
```

### 3. lib/config/theme.dart — ganti fontFamily:
```dart
import 'package:google_fonts/google_fonts.dart';

// Di darkTheme, ganti:
fontFamily: 'Poppins',
// Menjadi — HAPUS baris fontFamily di ThemeData

// Tambah di colorScheme:
textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).apply(
  bodyColor: AppTheme.textPrimary,
  displayColor: AppTheme.textPrimary,
),
```

### 4. Di semua widget — ganti IBMPlexMono:
```dart
// Sebelum:
style: TextStyle(fontFamily: 'IBMPlexMono', fontSize: 11)

// Sesudah:
style: GoogleFonts.ibmPlexMono(fontSize: 11, color: AppTheme.textMuted)
```

## Manual Download
- Poppins: https://fonts.google.com/specimen/Poppins → Download family
- IBM Plex Mono: https://fonts.google.com/specimen/IBM+Plex+Mono → Download family
- Simpan ke: `assets/fonts/`
