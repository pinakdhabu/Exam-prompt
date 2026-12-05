#!/usr/bin/env bash
# ============================================================
# download-fonts.sh — Cross-platform font installer
#
# Downloads free/open-source fonts (SIL OFL, MIT, GFL) for PDF generation.
# Works on Linux, macOS, and Windows (Git Bash / WSL).
#
# Usage:
#   bash scripts/download-fonts.sh           # download all fonts
#   bash scripts/download-fonts.sh noto-only  # download only Noto families
#
# Every download is validated by font magic bytes (TTF 00 01 00 00 / OTF
# 'OTTO' / ...). Files that are actually HTML error pages — a past bug where
# github.com/.../raw/... URLs saved blob pages as .ttf — are re-downloaded.
# ============================================================
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FONTS_DIR="$REPO_ROOT/fonts"
NOTO_ONLY="${1:-}"

case "$(uname -s)" in
  Linux*)   OS="linux" ;;
  Darwin*)  OS="macos" ;;
  CYGWIN*|MINGW*|MSYS*) OS="windows" ;;
  *)        OS="unknown" ;;
esac

echo "=== Exam Prompt — Font Downloader ==="
echo "  OS detected: $OS"
echo "  Target: $FONTS_DIR"
echo ""

mkdir -p "$FONTS_DIR"

# ─── Helpers ───────────────────────────────────────────────
font_is_valid() {
  local f="$1"
  [ -f "$f" ] && [ -s "$f" ] || return 1
  local sig
  sig=$(head -c 4 "$f" | od -An -tx1 | tr -d ' \n')
  case "$sig" in
    00010000|4f54544f|74727565|74746366|774f4632|774f4646) return 0 ;;
    *) return 1 ;;
  esac
}

fetch_font() { # <dir> <filename> <url>
  local dir="$1" file="$2" url="$3"
  local target="$FONTS_DIR/$dir/$file"
  mkdir -p "$FONTS_DIR/$dir"
  if font_is_valid "$target"; then
    echo "  ✅ $dir/$file already exists"
    return 0
  fi
  echo "  ⬇️  Downloading $dir/$file..."
  if command -v curl &>/dev/null; then
    curl -sfL -o "$target" "$url" || { echo "  ❌ Failed: $dir/$file"; return 1; }
  elif command -v wget &>/dev/null; then
    wget -q -O "$target" "$url" || { echo "  ❌ Failed: $dir/$file"; return 1; }
  else
    echo "  ❌ Need curl or wget to download fonts"
    return 1
  fi
  if font_is_valid "$target"; then
    echo "  ✅ $dir/$file downloaded"
  else
    echo "  ❌ $dir/$file is not a valid font (HTML error page?) — deleting"
    rm -f "$target"
    return 1
  fi
}

# Download static Regular/Bold TTFs from the Google Fonts css2 API.
# Empty UA makes Google serve one full TTF per weight (no subsetting).
download_google_static() { # <family+-encoded> <dir> <file-prefix> [weights] [suffix1,suffix2]
  local family="$1" dir="$2" prefix="$3"
  local weights="${4:-400;700}" suffixes="${5:-Regular,Bold}"
  local css urls
  css=$(curl -sf -A "" "https://fonts.googleapis.com/css2?family=${family}:wght@${weights}") || return 1
  urls=$(printf '%s' "$css" | grep -o 'https://[^)]*' || true)
  local -a suffixArr
  IFS=',' read -ra suffixArr <<< "$suffixes"
  local i url
  for i in "${!suffixArr[@]}"; do
    url=$(printf '%s\n' "$urls" | sed -n "$((i + 1))p")
    [ -n "$url" ] || { echo "  ❌ No GF URL for $family (${suffixArr[$i]})"; return 1; }
    fetch_font "$dir" "${prefix}-${suffixArr[$i]}.ttf" "$url"
  done
}

download_google_raw() { # <google-dir> <filename> <dest-dir>
  local gdir="$1" file="$2" dir="$3"
  fetch_font "$dir" "$file" "https://raw.githubusercontent.com/google/fonts/main/ofl/$gdir/$file"
}

# ─── [1/6] Noto script families (Google Fonts statics) ─────
echo "[1/6] Noto script families..."
download_google_static "Noto+Sans+Devanagari"   "noto-sans-devanagari"   "NotoSansDevanagari"
download_google_static "Noto+Serif+Devanagari"  "noto-serif-devanagari"  "NotoSerifDevanagari"
download_google_static "Noto+Sans+Bengali"      "noto-sans-bengali"      "NotoSansBengali"
download_google_static "Noto+Sans+Gurmukhi"     "noto-sans-gurmukhi"     "NotoSansGurmukhi"
download_google_static "Noto+Sans+Gujarati"     "noto-sans-gujarati"     "NotoSansGujarati"
download_google_static "Noto+Sans+Oriya"        "noto-sans-oriya"        "NotoSansOriya"
download_google_static "Noto+Sans+Tamil"        "noto-sans-tamil"        "NotoSansTamil"
download_google_static "Noto+Sans+Telugu"       "noto-sans-telugu"       "NotoSansTelugu"
download_google_static "Noto+Sans+Kannada"      "noto-sans-kannada"      "NotoSansKannada"
download_google_static "Noto+Sans+Malayalam"    "noto-sans-malayalam"    "NotoSansMalayalam"
download_google_static "Noto+Sans+Sinhala"      "noto-sans-sinhala"      "NotoSansSinhala"
download_google_static "Noto+Naskh+Arabic"      "noto-sans-arabic"       "NotoNaskhArabic"
download_google_static "Noto+Sans+Hebrew"       "noto-sans-hebrew"       "NotoSansHebrew"
download_google_static "Noto+Sans+Thai"         "noto-sans-thai"         "NotoSansThai"
download_google_static "Noto+Sans+Lao"          "noto-sans-lao"          "NotoSansLao"
download_google_static "Noto+Sans+Khmer"        "noto-sans-khmer"        "NotoSansKhmer"
download_google_static "Noto+Sans+Myanmar"      "noto-sans-myanmar"      "NotoSansMyanmar"
download_google_static "Noto+Sans+Armenian"     "noto-sans-armenian"     "NotoSansArmenian"
download_google_static "Noto+Sans+Georgian"     "noto-sans-georgian"     "NotoSansGeorgian"
download_google_static "Noto+Sans+Ethiopic"     "noto-sans-ethiopic"     "NotoSansEthiopic"

if [ "$NOTO_ONLY" = "noto-only" ]; then
  echo "=== Noto-only download complete ==="
  exit 0
fi

# ─── [2/6] TeX Gyre Termes (CTAN) ──────────────────────────
echo "[2/6] TeX Gyre Termes..."
for f in texgyretermes-regular.otf texgyretermes-bold.otf texgyretermes-italic.otf texgyretermes-bolditalic.otf; do
  fetch_font "termes" "$f" "https://mirrors.ctan.org/fonts/tex-gyre/opentype/$f"
done

# ─── [3/6] Shobhika (IIT Bombay — release zip) ─────────────
echo "[3/6] Shobhika..."
if font_is_valid "$FONTS_DIR/shobhika/Shobhika-Regular.otf" && font_is_valid "$FONTS_DIR/shobhika/Shobhika-Bold.otf"; then
  echo "  ✅ shobhika/Shobhika-Regular.otf already exists"
else
  tmpdir="$(mktemp -d)"
  curl -sfL -o "$tmpdir/shobhika.zip" "https://github.com/Sandhi-IITBombay/Shobhika/releases/download/v1.05/Shobhika-1.05.zip"
  unzip -j -o "$tmpdir/shobhika.zip" "*/Shobhika-Regular.otf" "*/Shobhika-Bold.otf" -d "$FONTS_DIR/shobhika" >/dev/null
  rm -rf "$tmpdir"
  font_is_valid "$FONTS_DIR/shobhika/Shobhika-Regular.otf" || { echo "  ❌ Shobhika-Regular invalid after download"; exit 1; }
  font_is_valid "$FONTS_DIR/shobhika/Shobhika-Bold.otf" || { echo "  ❌ Shobhika-Bold invalid after download"; exit 1; }
  echo "  ✅ shobhika downloaded from release v1.05"
fi

# ─── [4/6] Mukta (Google Fonts statics) ────────────────────
echo "[4/6] Mukta..."
download_google_static "Mukta" "mukta" "Mukta"

# ─── [5/6] Handwriting + accessibility ─────────────────────
echo "[5/6] OpenDyslexic, Klee One, Patrick Hand, Kalam, Caveat, Chilanka..."
for f in OpenDyslexic-Regular.otf OpenDyslexic-Bold.otf OpenDyslexic-Italic.otf; do
  fetch_font "opendyslexic" "$f" "https://raw.githubusercontent.com/antijingoist/opendyslexic/main/compiled/$f"
done
download_google_static "Klee+One" "klee" "Klee" "400;600" "Regular,SemiBold"
download_google_raw "patrickhand" "PatrickHand-Regular.ttf" "patrick-hand"
download_google_raw "kalam" "Kalam-Regular.ttf" "kalam"
download_google_raw "kalam" "Kalam-Bold.ttf" "kalam"
download_google_raw "kalam" "Kalam-Light.ttf" "kalam"
fetch_font "caveat" "Caveat-Variable.ttf" "https://raw.githubusercontent.com/google/fonts/main/ofl/caveat/Caveat%5Bwght%5D.ttf"
fetch_font "chilanka" "Chilanka-Regular.ttf" "https://smc.org.in/downloads/fonts/chilanka/Chilanka-Regular.ttf"

# ─── [6/6] CJK Bold weights (download-only, not bundled) ───
cjk_downloaded=0
cjk_skipped=0
echo "[6/6] CJK Bold fonts (download-only — ~15 MB each)..."
download_cjk_bold() {
  local variant="$1" dirname="$2"
  local filename="NotoSansCJK${variant}-Bold.otf"
  local target="$FONTS_DIR/$dirname/$filename"
  if font_is_valid "$target"; then
    echo "  ✅ $dirname/$filename already exists"
    cjk_skipped=$((cjk_skipped + 1))
    return 0
  fi
  echo "  ⬇️  Downloading CJK Bold ($variant)..."
  mkdir -p "$FONTS_DIR/$dirname"
  local zip_url="https://github.com/notofonts/noto-cjk/releases/download/Sans2.004/03_NotoSansCJK${variant}.zip"
  local tmpdir
  tmpdir="$(mktemp -d)"
  curl -sfL -o "$tmpdir/cjk.zip" "$zip_url" || wget -q -O "$tmpdir/cjk.zip" "$zip_url"
  unzip -j "$tmpdir/cjk.zip" "*/$filename" -d "$FONTS_DIR/$dirname" 2>/dev/null
  rm -rf "$tmpdir"
  if font_is_valid "$target"; then
    echo "  ✅ $dirname/$filename downloaded"
    cjk_downloaded=$((cjk_downloaded + 1))
  else
    echo "  ❌ $dirname/$filename failed"
    return 1
  fi
}
download_cjk_bold "sc" "noto-sans-cjk-sc"
download_cjk_bold "tc" "noto-sans-cjk-tc"
download_cjk_bold "jp" "noto-sans-cjk-jp"
download_cjk_bold "kr" "noto-sans-cjk-kr"
download_cjk_bold "hk" "noto-sans-cjk-hk"

echo ""
echo "=== Font download complete ==="
echo "  Check fonts/ for available fonts."
echo "  Total size: $(du -sh "$FONTS_DIR" | cut -f1)"
echo ""

case "$OS" in
  linux)
    echo "TIP: Install system fonts for full support:"
    echo "  sudo apt install fonts-noto fonts-noto-cjk fonts-noto-color-emoji"
    echo "  sudo apt install ttf-mscorefonts-installer  # Times New Roman"
    ;;
  macos)
    echo "TIP: System fonts (Times New Roman, Cambria) are pre-installed on macOS."
    ;;
  windows)
    echo "TIP: System fonts (Times New Roman, Cambria) are pre-installed on Windows."
    echo "     Bundled fonts in fonts/ serve as cross-platform fallback."
    ;;
esac
