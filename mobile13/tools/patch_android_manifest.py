#!/usr/bin/env python3
"""Langkah 6 modul: menambahkan izin INTERNET dan usesCleartextTraffic
ke android/app/src/main/AndroidManifest.xml.

Jalankan SETELAH `flutter create .` dari folder proyek:
    python tools/patch_android_manifest.py
"""
import re
import sys
from pathlib import Path

path = Path("android/app/src/main/AndroidManifest.xml")
if not path.exists():
    sys.exit("AndroidManifest.xml tidak ditemukan. Jalankan `flutter create .` dulu.")

xml = path.read_text(encoding="utf-8")

if "android.permission.INTERNET" not in xml:
    xml = re.sub(
        r"(<manifest[^>]*>)",
        r'\1\n    <!-- Akses REST API Laravel -->\n'
        r'    <uses-permission android:name="android.permission.INTERNET" />',
        xml,
        count=1,
    )

if "usesCleartextTraffic" not in xml:
    xml = xml.replace(
        "<application",
        '<application\n        android:usesCleartextTraffic="true"',
        1,
    )

xml = re.sub(r'android:label="[^"]*"', 'android:label="Blog Post"', xml, count=1)

path.write_text(xml, encoding="utf-8")
print("AndroidManifest.xml berhasil diperbarui.")
