#!/usr/bin/env python3
"""Run after `flutter create ...` to apply camera permission declarations."""
from pathlib import Path
root = Path(__file__).resolve().parent.parent
manifest = root / 'android/app/src/main/AndroidManifest.xml'
if manifest.exists():
    src = manifest.read_text()
    for permission in ('android.permission.CAMERA', 'android.permission.INTERNET'):
        if permission not in src:
            point = src.find('>')
            if point >= 0:
                entry = f'\n    <uses-permission android:name="{permission}" />'
                src = src[:point+1] + entry + src[point+1:]
    manifest.write_text(src)
    print('Android CAMERA permission ready')
else:
    print('android manifest not found: run flutter create first')
plist = root / 'ios/Runner/Info.plist'
if plist.exists():
    src = plist.read_text()
    marker='\t<key>NSCameraUsageDescription</key>\n\t<string>KOTER menggunakan kamera untuk memvalidasi QR tiket konser.</string>\n'
    if 'NSCameraUsageDescription' not in src:
        src = src.replace('</dict>',marker+'</dict>',1)
    marker2='\t<key>NSPhotoLibraryUsageDescription</key>\n\t<string>KOTER memerlukan akses galeri untuk memilih poster event.</string>\n'
    if 'NSPhotoLibraryUsageDescription' not in src:
        src = src.replace('</dict>',marker2+'</dict>',1)
    plist.write_text(src)
    print('iOS camera/gallery permissions ready')
else:
    print('ios Info.plist not found: run flutter create first')
