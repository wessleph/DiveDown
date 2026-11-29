#!/usr/bin/env bash
# Checks the App Store screenshots in $1 (T45.3): exactly five PNGs, each in
# the size Apple asks for on 6.9-inch iPhones (1320x2868, or 1290x2796 on the
# previous Pro Max). macOS only (sips).
set -euo pipefail

dir="${1:?folder with the screenshots}"
expected=5
shopt -s nullglob
files=("$dir"/*.png)
if [ "${#files[@]}" -ne "$expected" ]; then
  echo "::error::Expected $expected screenshots in $dir, found ${#files[@]}"
  exit 1
fi
status=0
for f in "${files[@]}"; do
  w="$(sips -g pixelWidth "$f" | awk '/pixelWidth/ {print $2}')"
  h="$(sips -g pixelHeight "$f" | awk '/pixelHeight/ {print $2}')"
  case "${w}x${h}" in
    1320x2868 | 1290x2796) echo "ok  $f ${w}x${h}" ;;
    *) echo "::error::$f is ${w}x${h}, not 1320x2868 or 1290x2796"; status=1 ;;
  esac
done
exit "$status"
