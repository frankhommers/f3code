#!/usr/bin/env bash
# Renders the F3 Code icons into branding/overlay, mirroring the T3 Code paths they replace.
# Needs rsvg-convert and ImageMagick (brew install librsvg imagemagick).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HERE/overlay"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
# shellcheck source=mark-paths.env
. "$HERE/mark-paths.env"

# The glyph box of the mark in its 128-unit design space.
GLYPH_X=15.5309 GLYPH_W=94.3941 GLYPH_Y=37 GLYPH_H=56.96

defs() {
  cat <<EOF
<defs>
<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1c1c1f"/><stop offset="1" stop-color="#000"/></linearGradient>
<linearGradient id="w" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#9c9c9c"/></linearGradient>
<linearGradient id="o" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FF3366"/><stop offset="1" stop-color="#FF3366"/></linearGradient>
<filter id="s" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="12" stdDeviation="16" flood-color="#000" flood-opacity="0.35"/></filter>
</defs>
EOF
}

# glyph <size> <glyph width as a fraction of size> <center y as a fraction of size>
glyph() {
  awk -v s="$1" -v f="$2" -v cy="$3" -v gx="$GLYPH_X" -v gw="$GLYPH_W" -v gy="$GLYPH_Y" -v gh="$GLYPH_H" \
    -v fp="$F_PATH" -v tp="$THREE_PATH" 'BEGIN {
      k = s * f / gw
      tx = s / 2 - (gx + gw / 2) * k
      ty = s * cy - (gy + gh / 2) * k
      printf "<g transform=\"translate(%.3f %.3f) scale(%.5f)\"><path d=\"%s\" fill=\"url(#o)\"/><path d=\"%s\" fill=\"url(#w)\"/></g>\n", tx, ty, k, fp, tp
    }'
}

# macOS: the classic safe area, an 824 px body inset 100 px with a soft shadow.
mac_svg() {
  echo '<svg width="1024" height="1024" viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg">'
  defs
  echo '<rect x="100" y="100" width="824" height="824" rx="185" fill="url(#bg)" filter="url(#s)"/>'
  glyph 1024 0.63 0.508
  echo '</svg>'
}

# Web, Linux, Windows and the splash logo (apple-touch-icon): a full-bleed rounded square, as T3 Code ships them.
# The iOS app icon: a full square (the system masks it).
bleed_svg() {
  local size="$1" radius="$2"
  echo "<svg width=\"$size\" height=\"$size\" viewBox=\"0 0 $size $size\" xmlns=\"http://www.w3.org/2000/svg\">"
  defs
  echo "<rect width=\"$size\" height=\"$size\" rx=\"$radius\" fill=\"url(#bg)\"/>"
  glyph "$size" 0.74 0.5
  echo '</svg>'
}

mac_svg >"$TMP/mac.svg"
bleed_svg 1024 230 >"$TMP/rounded.svg"
bleed_svg 1024 0 >"$TMP/square.svg"

render() { rsvg-convert -w "$2" -h "$2" "$TMP/$1.svg" -o "$3"; }

mkdir -p "$OUT/assets/prod" "$OUT/assets/nightly" "$OUT/apps/web/public" "$TMP/ico"
for size in 16 24 32 48 64 128 256; do render rounded "$size" "$TMP/ico/$size.png"; done
ico() { magick "$TMP"/ico/{16,24,32,48,64,128,256}.png "$1"; }

for brand in prod nightly; do
  if [ "$brand" = prod ]; then mac=black-macos-1024 ios=black-ios-1024 uni=black-universal-1024 web=t3-black-web win=t3-black-windows
  else mac=nightly-macos-1024 ios=nightly-ios-1024 uni=nightly-universal-1024 web=nightly-web win=nightly-windows; fi
  dir="$OUT/assets/$brand"
  render mac 1024 "$dir/$mac.png"
  render square 1024 "$dir/$ios.png"
  render rounded 1024 "$dir/$uni.png"
  render rounded 512 "$dir/$web-icon-512x512.png"
  render rounded 192 "$dir/$web-icon-192x192.png"
  render rounded 180 "$dir/$web-apple-touch-180.png"
  render rounded 32 "$dir/$web-favicon-32x32.png"
  render rounded 16 "$dir/$web-favicon-16x16.png"
  ico "$dir/$web-favicon.ico"
  ico "$dir/$win.ico"
done

public="$OUT/apps/web/public"
render rounded 512 "$public/icon-512x512.png"
render rounded 192 "$public/icon-192x192.png"
render rounded 180 "$public/apple-touch-icon.png"
render rounded 32 "$public/favicon-32x32.png"
render rounded 16 "$public/favicon-16x16.png"
ico "$public/favicon.ico"

echo "Icons written to $OUT"
