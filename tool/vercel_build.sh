#!/usr/bin/env bash
set -euo pipefail

# Vercel build. The dart-defines come from the project environment variables,
# because api_keys.json is git-ignored and never reaches the build.

dart=flutter-sdk/bin/dart
flutter=flutter-sdk/bin/flutter

"$dart" run slang
"$dart" run build_runner build --delete-conflicting-outputs

"$flutter" build web --release \
  --dart-define=R2_PUBLIC_URL="${R2_PUBLIC_URL:-}"
