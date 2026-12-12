#!/usr/bin/env bash
# Builds the therapist/admin web portal on Vercel (runs on every push to main).
# Parent & child spaces are mobile-only and are not part of this build.
set -euo pipefail

FLUTTER_VERSION="3.50.1"
FLUTTER_DIR="${FLUTTER_DIR:-$HOME/flutter-sdk}"

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi
export PATH="$FLUTTER_DIR/bin:$PATH"

flutter config --no-analytics >/dev/null
flutter config --enable-web >/dev/null
flutter --version
flutter pub get
flutter build web --release -t lib/main_web.dart
