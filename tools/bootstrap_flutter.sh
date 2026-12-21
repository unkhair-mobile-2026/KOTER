#!/usr/bin/env bash
set -euo pipefail

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter SDK belum ditemukan. Install Flutter stable terlebih dahulu."
  exit 1
fi

flutter create --platforms=android,ios,web .
flutter pub get
flutter analyze
