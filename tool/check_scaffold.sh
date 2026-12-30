#!/usr/bin/env bash
# Usage: tool/check_scaffold.sh <riverpod|bloc> <all|preset slug> <empty dir> [apk]
set -euo pipefail

stack=$1
selection=$2
workspace=$(mkdir -p "$3" && cd "$3" && pwd)
target=${4:-}
repo=$(cd "$(dirname "$0")/.." && pwd)
project="$workspace/demo"

flutter create --platforms=android,ios --org dev.moarch.check \
  --project-name demo "$project"

if [ "$selection" = all ]; then
  dart run "$repo/bin/main.dart" init -p "$project" --state "$stack" --all
else
  # Enter on each checklist keeps what the preset ticked.
  printf '\n\n\n\n' | dart run "$repo/bin/main.dart" init -p "$project" \
    --state "$stack" --preset "$selection"
fi

cd "$project"
dart run "$repo/bin/main.dart" create feature orders --all -p lib
dart run "$repo/bin/main.dart" create screen orders create -p lib
flutter pub get
dart run build_runner build
flutter analyze
flutter test
if [ "$target" = apk ]; then
  flutter build apk --debug --target-platform android-arm64
fi
