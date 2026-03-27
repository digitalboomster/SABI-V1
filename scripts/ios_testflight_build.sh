#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
flutter pub get
flutter build ipa --release --export-options-plist=ios/ExportOptions-appstore.plist
echo ""
echo "IPA path (upload with Transporter or Xcode Organizer):"
find "$ROOT/build/ios/ipa" -name '*.ipa' 2>/dev/null || true
