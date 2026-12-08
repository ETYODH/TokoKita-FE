#!/usr/bin/env bash
# Build Flutter Web untuk Vercel.
# Vercel tidak menyediakan Flutter SDK, jadi SDK diunduh sekali per build.
set -euo pipefail

FLUTTER_DIR="${FLUTTER_DIR:-$PWD/.flutter}"
FLUTTER_VERSION="${FLUTTER_VERSION:-stable}"

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  echo "Mengunduh Flutter ($FLUTTER_VERSION) ke $FLUTTER_DIR ..."
  git clone --depth 1 --branch "$FLUTTER_VERSION" \
    https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi

export PATH="$FLUTTER_DIR/bin:$PATH"
export PUB_CACHE="${PUB_CACHE:-$PWD/.pub-cache}"

flutter --version
flutter config --no-analytics --enable-web >/dev/null
flutter pub get

BUILD_ARGS=(web --release)

# Base URL backend diatur lewat Environment Variable di Vercel.
if [ -n "${API_BASE_URL:-}" ]; then
  BUILD_ARGS+=("--dart-define=API_BASE_URL=${API_BASE_URL}")
fi

flutter build "${BUILD_ARGS[@]}"
