#!/usr/bin/env bash
set -euo pipefail

# Netlify does not provide Flutter in its default build image. Use the same
# release as local development and keep the SDK between Netlify builds.
if ! command -v flutter >/dev/null 2>&1; then
  flutter_sdk_dir="${HOME}/.cache/nivora/flutter-3.44.0"
  if [[ ! -x "${flutter_sdk_dir}/bin/flutter" ]]; then
    mkdir -p "$(dirname "${flutter_sdk_dir}")"
    git clone --depth 1 --branch 3.44.0 https://github.com/flutter/flutter.git "${flutter_sdk_dir}"
  fi
  export PATH="${flutter_sdk_dir}/bin:${PATH}"
fi

export FLUTTER_SUPPRESS_ANALYTICS=true
flutter pub get
python3 legal/scripts/build.py

# Fail the deploy if the iframe target or its Flutter application is missing.
test -s legal/dist/flutter-demo/index.html
test -s legal/dist/flutter-demo/main.dart.js
