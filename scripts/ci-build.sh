#!/usr/bin/env bash
# Build app dengan xcodebuild untuk CI. Argumen tambahan diteruskan ke xcodebuild.
# Log lengkap ditulis ke build.log; error/warning dari kode app jadi anotasi GitHub.
#
#   scripts/ci-build.sh -configuration Debug -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO
set -uo pipefail

xcodebuild -version

if xcodebuild build \
    -project Pomopet.xcodeproj \
    -scheme Pomopet \
    -clonedSourcePackagesDirPath .spm \
    -skipPackagePluginValidation \
    -skipMacroValidation \
    "$@" \
    > build.log 2>&1; then
  echo "BUILD SUCCEEDED"
  grep -E ':[0-9]+:[0-9]+: warning:' build.log | grep '/Pomopet/' | grep -v '/.spm/' | sort -u |
    while read -r line; do echo "::warning::$line"; done
  exit 0
fi

grep -E 'error:' build.log | sort -u | head -50 | while read -r line; do echo "::error::$line"; done
tail -40 build.log
exit 1
