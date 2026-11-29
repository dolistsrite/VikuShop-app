#!/usr/bin/env bash
# The fork's workflow "Fork builds": `apk` builds the release APK (signed
# with the debug key, as in the CI job `android`, so it installs directly),
# `ipa` an unsigned IPA for iOS devices (to be signed before installing).
# The files land in build/fork for the upload.
set -euo pipefail
# shellcheck source=tool/ci/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

out="${repo_root}/build/fork"
rm -rf "$out"
mkdir -p "$out"

case "${1:-}" in
  apk)
    setup_flutter
    ci_gradle_setup
    (cd "${repo_root}/app" && flutter build apk --release)
    cp "${repo_root}/app/build/app/outputs/flutter-apk/app-release.apk" "${out}/vikunja-dl-release.apk"
    ;;
  ipa)
    use_selected_xcode
    setup_flutter
    (cd "${repo_root}/app" && flutter build ios --release --no-codesign)
    payload="$(mktemp -d)"
    mkdir "${payload}/Payload"
    cp -R "${repo_root}/app/build/ios/iphoneos/Runner.app" "${payload}/Payload/"
    (cd "$payload" && zip -qry "${out}/vikunja-dl-unsigned.ipa" Payload)
    rm -rf "$payload"
    ;;
  *)
    echo "usage: $0 apk|ipa" >&2
    exit 2
    ;;
esac
ls -l "$out"
