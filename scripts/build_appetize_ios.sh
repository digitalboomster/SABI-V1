#!/usr/bin/env bash
# Appetize.io expects a zipped iOS *Simulator* .app (not an App Store IPA).
# This script:
#   1. Temporarily moves the large splash .mov aside (~272MB) so the zip stays small and uploads faster.
#   2. Builds with --dart-define=APPETIZE_DEMO=true (same offline/mock path as the web MVP; no Firebase init).
#   3. Writes build/ios/appetize_runner.zip — upload that in the Appetize dashboard.
#
# Usage: from repo root,  ./scripts/build_appetize_ios.sh
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
VIDEO="assets/videos/MVI_0434_Bee_lotus.mov"
STASH_DIR="$ROOT/.appetize_build_stash"

restore_video() {
  if [[ -f "$STASH_DIR/MVI_0434_Bee_lotus.mov" ]]; then
    mv "$STASH_DIR/MVI_0434_Bee_lotus.mov" "$ROOT/$VIDEO"
    echo "Restored splash video to $VIDEO"
  fi
  rmdir "$STASH_DIR" 2>/dev/null || true
}
trap restore_video EXIT

mkdir -p "$STASH_DIR"
if [[ -f "$VIDEO" ]]; then
  mv "$VIDEO" "$STASH_DIR/"
  echo "Moved heavy splash video aside for a smaller bundle (still under Appetize 1.5GB limit either way)."
fi

flutter pub get
flutter build ios --simulator --dart-define=APPETIZE_DEMO=true

APP_PATH="$ROOT/build/ios/iphonesimulator/Runner.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "error: expected simulator app at $APP_PATH" >&2
  exit 1
fi

ZIP_OUT="$ROOT/build/ios/appetize_runner.zip"
rm -f "$ZIP_OUT"
( cd "$(dirname "$APP_PATH")" && zip -ry "$ZIP_OUT" "$(basename "$APP_PATH")" )

echo ""
echo "Done. Upload to Appetize.io:"
echo "  $ZIP_OUT"
ls -lh "$ZIP_OUT"
