#!/usr/bin/env bash
set -euo pipefail

: "${FLUTTER_VERSION:?Set FLUTTER_VERSION to a pinned Flutter release tag}"
: "${API_BASE_URL:?Set API_BASE_URL to the HTTPS Render API origin, ending in /api}"

git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$HOME/flutter"
export PATH="$HOME/flutter/bin:$PATH"

flutter config --enable-web
cd flutter_app
flutter pub get
flutter build web --release --pwa-strategy=none --dart-define="API_BASE_URL=$API_BASE_URL"