#!/bin/sh
# Collects every visible text from the code into App/Localizable.xcstrings, ready to translate.
# Run it after adding or changing text. Existing translations are kept.
set -e
cd "$(dirname "$0")/.."
build="${TMPDIR:-/tmp}/taildue-text"
xcodebuild build -quiet -project TailDue.xcodeproj -scheme TailDue -destination "generic/platform=iOS Simulator" \
  -derivedDataPath "$build" SWIFT_EMIT_LOC_STRINGS=YES CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES ARCHS=arm64
find "$build/Build/Intermediates.noindex" -name "*.stringsdata" -print0 | xargs -0 -n 1000 sh -c '
  for file in "$@"; do set -- "$@" --stringsdata "$file"; shift; done
  xcrun xcstringstool sync App/Localizable.xcstrings "$@"' sh
