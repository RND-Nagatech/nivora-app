#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

for tool in python3 flutter unzip jarsigner shasum; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Perintah $tool belum tersedia di PATH." >&2
    exit 1
  fi
done

if [[ -z "${NIVORA_API_BASE_URL:-}" ]]; then
  read -r -p 'URL HTTPS backend produksi: ' NIVORA_API_BASE_URL
  export NIVORA_API_BASE_URL
fi

# Validate signing and production URL before changing the version.
bash scripts/build_play_aab.sh --check
current=$(python3 scripts/app_version.py show)
echo "Versi saat ini $current"
echo '1) Major  perubahan besar'
echo '2) Minor  fitur baru'
echo '3) Patch  perbaikan bug'
echo '4) Build versi saat ini'
read -r -p 'Pilih 1-4: ' choice
case "$choice" in
  1) action=major ;;
  2) action=minor ;;
  3) action=patch ;;
  4) action=sync ;;
  *) echo 'Pilihan tidak valid.' >&2; exit 1 ;;
esac

version=$(python3 scripts/app_version.py "$action")
echo "Versi untuk build $version"
echo 'Versi tetap tersimpan jika build gagal. Gunakan pilihan 4 untuk mengulang.'
bash scripts/build_play_aab.sh
