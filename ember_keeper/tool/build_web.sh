#!/usr/bin/env bash
# Web-сборка для meetup.pleion.dev/flame/: build/web.
#   bash tool/build_web.sh                       — игра
#   bash tool/build_web.sh --dart-define=EMBER_PILOT=5  — с автопилотом
set -euo pipefail
cd "$(dirname "$0")/.."
mise exec flutter@3.50.2 -- flutter build web --release \
  --base-href /flame/ --pwa-strategy=none "$@"
echo "build/web готов: $(du -sh build/web | cut -f1)"
