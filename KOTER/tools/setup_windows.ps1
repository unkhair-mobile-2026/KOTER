$ErrorActionPreference = "Stop"
if (!(Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Host "Flutter belum terpasang atau belum ada di PATH." -ForegroundColor Red
    exit 1
}
flutter create --platforms=android,ios,web .
flutter pub get
python tools/configure_native.py
flutter analyze
flutter test
Write-Host "Siap untuk: flutter run --dart-define-from-file=env.json" -ForegroundColor Green
