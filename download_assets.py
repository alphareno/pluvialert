#!/usr/bin/env python3
"""
PLUVIALERT — Font Downloader
Jalankan script ini SATU KALI di folder project sebelum flutter run.
Requirement: pip install requests
Usage: python3 download_assets.py
"""
import os, sys, urllib.request

FONTS = {
    "assets/fonts/Poppins-Regular.ttf":
        "https://fonts.gstatic.com/s/poppins/v21/pxiEyp8kv8JHgFVrJJfecnFHGPc.woff2",
    "assets/fonts/Poppins-Medium.ttf":
        "https://fonts.gstatic.com/s/poppins/v21/pxiByp8kv8JHgFVrLGT9Z1xlFd2JQEk.woff2",
    "assets/fonts/Poppins-SemiBold.ttf":
        "https://fonts.gstatic.com/s/poppins/v21/pxiByp8kv8JHgFVrLEj6Z1xlFd2JQEk.woff2",
    "assets/fonts/Poppins-Bold.ttf":
        "https://fonts.gstatic.com/s/poppins/v21/pxiByp8kv8JHgFVrLCz7Z1xlFd2JQEk.woff2",
    "assets/fonts/IBMPlexMono-Regular.ttf":
        "https://fonts.gstatic.com/s/ibmplexmono/v19/-F63fjptAgt5VM-kVkqdyU8n3kwq0n1hj-sNFQ.woff2",
    "assets/fonts/IBMPlexMono-Medium.ttf":
        "https://fonts.gstatic.com/s/ibmplexmono/v19/-F6qfjptAgt5VM-kVkqdyU8n3uAa6Jh_f4uMBQ.woff2",
}

# Alternatif: download TTF langsung dari bunny.net CDN (lebih reliable)
FONTS_CDN = {
    "assets/fonts/Poppins-Regular.ttf":
        "https://fonts.bunny.net/poppins/files/poppins-latin-400-normal.woff2",
    "assets/fonts/Poppins-Medium.ttf":
        "https://fonts.bunny.net/poppins/files/poppins-latin-500-normal.woff2",
    "assets/fonts/Poppins-SemiBold.ttf":
        "https://fonts.bunny.net/poppins/files/poppins-latin-600-normal.woff2",
    "assets/fonts/Poppins-Bold.ttf":
        "https://fonts.bunny.net/poppins/files/poppins-latin-700-normal.woff2",
    "assets/fonts/IBMPlexMono-Regular.ttf":
        "https://fonts.bunny.net/ibm-plex-mono/files/ibm-plex-mono-latin-400-normal.woff2",
    "assets/fonts/IBMPlexMono-Medium.ttf":
        "https://fonts.bunny.net/ibm-plex-mono/files/ibm-plex-mono-latin-500-normal.woff2",
}

print("=" * 55)
print("  PLUVIALERT — Download Fonts & Assets")
print("=" * 55)

os.makedirs("assets/fonts", exist_ok=True)
os.makedirs("assets/images", exist_ok=True)

ok = 0
for dest, url in FONTS_CDN.items():
    if os.path.exists(dest):
        size = os.path.getsize(dest)
        if size > 5000:
            print(f"  SKIP  {dest} (sudah ada, {size//1024}KB)")
            ok += 1
            continue
    print(f"  DL    {os.path.basename(dest)} ...", end=" ", flush=True)
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=20) as r:
            data = r.read()
        if len(data) < 5000:
            raise Exception(f"File terlalu kecil ({len(data)} bytes) — mungkin bukan TTF")
        with open(dest, "wb") as f:
            f.write(data)
        print(f"OK ({len(data)//1024}KB)")
        ok += 1
    except Exception as e:
        print(f"GAGAL: {e}")
        print(f"         Manual: download dari https://fonts.google.com/specimen/Poppins")
        print(f"         Simpan ke: {dest}")

print()
if ok == len(FONTS_CDN):
    print("✅ Semua font siap! Jalankan: flutter pub get && flutter run")
else:
    failed = len(FONTS_CDN) - ok
    print(f"⚠️  {failed} font gagal didownload. Lihat petunjuk manual di atas.")
    print()
    print("CARA MANUAL:")
    print("  1. Buka https://fonts.google.com/specimen/Poppins")
    print("  2. Klik 'Download family'")
    print("  3. Ekstrak Poppins-Regular/Medium/SemiBold/Bold.ttf ke assets/fonts/")
    print("  4. Buka https://fonts.google.com/specimen/IBM+Plex+Mono")
    print("  5. Download & simpan IBMPlexMono-Regular/Medium.ttf ke assets/fonts/")
    print()
    print("ATAU pakai flutter_google_fonts package (ubah pubspec.yaml):")
    print("  Hapus deklarasi fonts di pubspec.yaml")
    print("  Tambah: google_fonts: ^6.2.1")
    print("  Ganti fontFamily di theme.dart dengan GoogleFonts.poppins()")
