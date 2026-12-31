#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--check" ) ]]; then
  echo "Gunakan: $0 [--check]" >&2
  exit 1
fi

if [[ -z "${NIVORA_API_BASE_URL:-}" ]]; then
  echo "Set NIVORA_API_BASE_URL ke origin HTTPS backend produksi sebelum build." >&2
  exit 1
fi

python3 - "$NIVORA_API_BASE_URL" <<'PY'
import ipaddress
import sys
from urllib.parse import urlsplit

url = urlsplit(sys.argv[1])
host = url.hostname or ''
if (url.scheme != 'https' or not host or url.username or url.password
        or url.query or url.fragment or url.path not in ('', '/api/v1')
        or host in ('localhost', 'example.com', 'example.net', 'example.org')
        or host.endswith(('.invalid', '.example', '.test'))):
    raise SystemExit('NIVORA_API_BASE_URL harus origin HTTPS produksi atau berakhir /api/v1.')
try:
    address = ipaddress.ip_address(host)
except ValueError:
    pass
else:
    if not address.is_global:
        raise SystemExit('NIVORA_API_BASE_URL tidak boleh memakai IP lokal/private.')

import json
from pathlib import Path

config = Path('android/app/google-services.json')
if not config.exists():
    raise SystemExit('google-services.json belum ada. Jalankan flutterfire configure.')
packages = [
    client.get('client_info', {}).get('android_client_info', {}).get('package_name')
    for client in json.loads(config.read_text()).get('client', [])
]
if 'id.giapp.nivora' not in packages:
    raise SystemExit('Firebase Android belum terdaftar untuk id.giapp.nivora.')
if not Path('android/key.properties').exists() or not Path('android/nivora-upload.jks').exists():
    raise SystemExit('Upload keystore belum tersedia di android/.')
PY

if [[ "${1:-}" == "--check" ]]; then
  echo "Konfigurasi rilis tersedia."
  exit 0
fi

python3 scripts/app_version.py sync

flutter build appbundle --release --dart-define="API_BASE_URL=$NIVORA_API_BASE_URL"

bundle=build/app/outputs/bundle/release/app-release.aab
if ! unzip -Z1 "$bundle" | grep -E '^META-INF/[^/]+\.(RSA|EC|DSA)$' >/dev/null; then
  echo "AAB tidak ditandatangani dengan upload key." >&2
  exit 1
fi
if ! jarsigner -verify "$bundle" | grep 'jar verified' >/dev/null; then
  echo "Verifikasi tanda tangan AAB gagal." >&2
  exit 1
fi

echo "AAB bertanda tangan siap diperiksa: $bundle"
shasum -a 256 "$bundle"
