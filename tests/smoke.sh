#!/usr/bin/env bash
# Usage: tests/smoke.sh path/to/ExtractMotionPhotos.exe
# On Linux, set RUNNER="wine" to run the exe through Wine.
set -euo pipefail

exe=$(realpath "$1")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

fail() { echo "FAIL: $*" >&2; exit 1; }
expect() { grep -qF -- "$1" out.txt || { cat out.txt; fail "output lacks: $1"; }; }

for ext in jpg jpeg heic; do
	head -c 50000 /dev/urandom > "photo.$ext"
	head -c 90000 /dev/urandom > "video.$ext"
	{ cat "photo.$ext"; printf MotionPhoto_Data; cat "video.$ext"; } > "in_$ext.$ext"
done
head -c 50000 /dev/urandom > plain.jpg

# The _en suffix forces English messages whatever the system language is
cp "$exe" emp_en.exe
${RUNNER:-} ./emp_en.exe -q in_jpg.jpg in_jpeg.jpeg in_heic.heic plain.jpg missing.jpg > out.txt

for ext in jpg jpeg heic; do
	cmp "photo.$ext" "in_${ext}_photo.$ext"
	cmp "video.$ext" "in_${ext}_video.mp4"
done
[ ! -e plain_photo.jpg ] || fail "plain.jpg was treated as a motion photo"

expect "Photos extracted: 3"
expect "Videos extracted: 3"
expect "2 files were skipped"
# Errors must show the whole filename followed by the reason from Windows
expect "missing.jpg"
grep -A2 -F "missing.jpg" out.txt | tail -n +2 | grep -qi "file" || { cat out.txt; fail "no reason given for missing.jpg"; }

echo "All smoke tests passed"
