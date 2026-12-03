#!/usr/bin/env bash
# Every check a commit must pass; stops at the first failure.
set -euo pipefail
cd "$(dirname "$0")/.."

dart format --output=none --set-exit-if-changed lib test pigeons
flutter analyze
flutter test
(cd android && ./gradlew :app:lintDebug :app:testDebugUnitTest --console=plain -q)
echo "All checks passed"
