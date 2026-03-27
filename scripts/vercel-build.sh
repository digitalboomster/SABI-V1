#!/usr/bin/env bash
# Vercel / Linux CI: install Flutter stable and build web (output: build/web).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

FLUTTER_VERSION="${FLUTTER_VERSION:-stable}"
export PATH="$ROOT/.flutter/bin:$PATH"

if ! command -v flutter >/dev/null 2>&1; then
  git clone https://github.com/flutter/flutter.git -b "$FLUTTER_VERSION" --depth 1 "$ROOT/.flutter"
  flutter config --enable-web
  flutter precache --web
fi

flutter pub get
flutter build web --release
