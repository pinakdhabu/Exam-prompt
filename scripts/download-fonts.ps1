<#
.SYNOPSIS
  Cross-platform font installer for Windows
.DESCRIPTION
  Downloads free/open-source fonts for PDF generation.
  Every download is validated by font magic bytes (TTF 00 01 00 00 / OTF
  'OTTO' / ...). Files that are actually HTML error pages — a past bug where
  github.com/.../raw/... URLs saved blob pages as .ttf — are re-downloaded.
.PARAMETER NotoOnly
  Download only Noto families
#>

param(
  [switch]$NotoOnly
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
$FontsDir = Join-Path $RepoRoot "fonts"

Write-Host "=== Exam Prompt - Font Downloader ===" -ForegroundColor Cyan
Write-Host "  Target: $FontsDir"
Write-Host ""

if (-not (Test-Path $FontsDir)) { New-Item -ItemType Directory -Path $FontsDir -Force | Out-Null }

function Test-ValidFont {
  param([string]$Path)
  if (-not (Test-Path -LiteralPath $Path)) { return $false }
  try {
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -lt 100) { return $false }
    $sig = ($bytes[0..3] | ForEach-Object { $_.ToString('x2') }) -join ''
    return $sig -in @('00010000', '4f54544f', '74727565', '74746366', '774f4632', '774f4646')
  } catch { return $false }
}

function Download-Font {
  param([string]$DirName, [string]$FileName, [string]$Url)

  $targetDir = Join-Path $FontsDir $DirName
  $target = Join-Path $targetDir $FileName

  if (Test-ValidFont $target) {
    Write-Host "  [OK] $DirName/$FileName already exists" -ForegroundColor Green
    return $true
  }

  if (-not (Test-Path -LiteralPath $targetDir)) { New-Item -ItemType Directory -Path $targetDir -Force | Out-Null }

  Write-Host "  Downloading $DirName/$FileName..." -ForegroundColor Yellow
  try {
    Invoke-WebRequest -Uri $Url -OutFile $target -UseBasicParsing -ErrorAction Stop
  } catch {
    Write-Host "  [FAIL] Failed to download $DirName/$FileName" -ForegroundColor Red
    return $false
  }
  if (Test-ValidFont $target) {
    $size = "{0:N1} KB" -f ((Get-Item -LiteralPath $target).Length / 1KB)
    Write-Host "  [OK] $DirName/$FileName downloaded ($size)" -ForegroundColor Green
    return $true
  }
  Write-Host "  [FAIL] $DirName/$FileName is not a valid font (HTML error page?) - deleting" -ForegroundColor Red
  Remove-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
  return $false
}

function Download-GoogleRaw {
  param([string]$GoogleDir, [string]$FileName, [string]$DirName)
  $url = "https://raw.githubusercontent.com/google/fonts/main/ofl/$GoogleDir/$FileName"
  $null = Download-Font -DirName $DirName -FileName $FileName -Url $url
}

function Download-GoogleStatic {
  param(
    [string]$Family,
    [string]$DirName,
    [string]$Prefix,
    [string]$Weights = '400;700',
    [string[]]$Suffixes = @('Regular', 'Bold')
  )
  try {
    $css = (Invoke-WebRequest -Uri "https://fonts.googleapis.com/css2?family=${Family}:wght@${Weights}" -UseBasicParsing -ErrorAction Stop).Content
  } catch {
    Write-Host "  [FAIL] Google Fonts CSS request failed for $Family" -ForegroundColor Red
    return
  }
  $urls = [regex]::Matches($css, 'https://[^)]+') | ForEach-Object { $_.Value }
  if ($urls.Count -lt $Suffixes.Count) {
    Write-Host "  [FAIL] Google Fonts returned $($urls.Count) file(s) for $Family, expected $($Suffixes.Count)" -ForegroundColor Red
    return
  }
  for ($i = 0; $i -lt $Suffixes.Count; $i++) {
    $null = Download-Font -DirName $DirName -FileName "$Prefix-$($Suffixes[$i]).ttf" -Url $urls[$i]
  }
}

Write-Host "[1/6] Noto script families (Google Fonts statics)..."
Download-GoogleStatic -Family "Noto+Sans+Devanagari"   -DirName "noto-sans-devanagari"   -Prefix "NotoSansDevanagari"
Download-GoogleStatic -Family "Noto+Serif+Devanagari"  -DirName "noto-serif-devanagari"  -Prefix "NotoSerifDevanagari"
Download-GoogleStatic -Family "Noto+Sans+Bengali"      -DirName "noto-sans-bengali"      -Prefix "NotoSansBengali"
Download-GoogleStatic -Family "Noto+Sans+Gurmukhi"     -DirName "noto-sans-gurmukhi"     -Prefix "NotoSansGurmukhi"
Download-GoogleStatic -Family "Noto+Sans+Gujarati"     -DirName "noto-sans-gujarati"     -Prefix "NotoSansGujarati"
Download-GoogleStatic -Family "Noto+Sans+Oriya"        -DirName "noto-sans-oriya"        -Prefix "NotoSansOriya"
Download-GoogleStatic -Family "Noto+Sans+Tamil"        -DirName "noto-sans-tamil"        -Prefix "NotoSansTamil"
Download-GoogleStatic -Family "Noto+Sans+Telugu"       -DirName "noto-sans-telugu"       -Prefix "NotoSansTelugu"
Download-GoogleStatic -Family "Noto+Sans+Kannada"      -DirName "noto-sans-kannada"      -Prefix "NotoSansKannada"
Download-GoogleStatic -Family "Noto+Sans+Malayalam"    -DirName "noto-sans-malayalam"    -Prefix "NotoSansMalayalam"
Download-GoogleStatic -Family "Noto+Sans+Sinhala"      -DirName "noto-sans-sinhala"      -Prefix "NotoSansSinhala"
Download-GoogleStatic -Family "Noto+Naskh+Arabic"      -DirName "noto-sans-arabic"       -Prefix "NotoNaskhArabic"
Download-GoogleStatic -Family "Noto+Sans+Hebrew"       -DirName "noto-sans-hebrew"       -Prefix "NotoSansHebrew"
Download-GoogleStatic -Family "Noto+Sans+Thai"         -DirName "noto-sans-thai"         -Prefix "NotoSansThai"
Download-GoogleStatic -Family "Noto+Sans+Lao"          -DirName "noto-sans-lao"          -Prefix "NotoSansLao"
Download-GoogleStatic -Family "Noto+Sans+Khmer"        -DirName "noto-sans-khmer"        -Prefix "NotoSansKhmer"
Download-GoogleStatic -Family "Noto+Sans+Myanmar"      -DirName "noto-sans-myanmar"      -Prefix "NotoSansMyanmar"
Download-GoogleStatic -Family "Noto+Sans+Armenian"     -DirName "noto-sans-armenian"     -Prefix "NotoSansArmenian"
Download-GoogleStatic -Family "Noto+Sans+Georgian"     -DirName "noto-sans-georgian"     -Prefix "NotoSansGeorgian"
Download-GoogleStatic -Family "Noto+Sans+Ethiopic"     -DirName "noto-sans-ethiopic"     -Prefix "NotoSansEthiopic"

if ($NotoOnly) {
  Write-Host "=== Font download complete (Noto only) ===" -ForegroundColor Green
  exit 0
}

Write-Host "[2/6] TeX Gyre Termes (CTAN)..."
foreach ($f in @("texgyretermes-regular.otf", "texgyretermes-bold.otf", "texgyretermes-italic.otf", "texgyretermes-bolditalic.otf")) {
  $null = Download-Font -DirName "termes" -FileName $f -Url "https://mirrors.ctan.org/fonts/tex-gyre/opentype/$f"
}

Write-Host "[3/6] Shobhika (IIT Bombay - release zip)..."
$shobhikaDir = Join-Path $FontsDir "shobhika"
if ((Test-ValidFont (Join-Path $shobhikaDir "Shobhika-Regular.otf")) -and (Test-ValidFont (Join-Path $shobhikaDir "Shobhika-Bold.otf"))) {
  Write-Host "  [OK] shobhika/Shobhika-Regular.otf already exists" -ForegroundColor Green
} else {
  try {
    if (-not (Test-Path -LiteralPath $shobhikaDir)) { New-Item -ItemType Directory -Path $shobhikaDir -Force | Out-Null }
    $tmpZip = Join-Path ([System.IO.Path]::GetTempPath()) ("shobhika-" + [guid]::NewGuid().ToString('N') + ".zip")
    $tmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("shobhika-" + [guid]::NewGuid().ToString('N'))
    Invoke-WebRequest -Uri "https://github.com/Sandhi-IITBombay/Shobhika/releases/download/v1.05/Shobhika-1.05.zip" -OutFile $tmpZip -UseBasicParsing -ErrorAction Stop
    Expand-Archive -Path $tmpZip -DestinationPath $tmpDir -Force
    foreach ($f in @("Shobhika-Regular.otf", "Shobhika-Bold.otf")) {
      $src = Get-ChildItem -Path $tmpDir -Recurse -Filter $f | Select-Object -First 1
      if ($src) { Copy-Item -LiteralPath $src.FullName -Destination (Join-Path $shobhikaDir $f) -Force }
    }
    Remove-Item -LiteralPath $tmpZip -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
    if ((Test-ValidFont (Join-Path $shobhikaDir "Shobhika-Regular.otf")) -and (Test-ValidFont (Join-Path $shobhikaDir "Shobhika-Bold.otf"))) {
      Write-Host "  [OK] shobhika downloaded from release v1.05" -ForegroundColor Green
    } else {
      Write-Host "  [FAIL] shobhika invalid after download" -ForegroundColor Red
    }
  } catch {
    Write-Host "  [FAIL] shobhika download failed" -ForegroundColor Red
  }
}

Write-Host "[4/6] Mukta (Google Fonts statics)..."
Download-GoogleStatic -Family "Mukta" -DirName "mukta" -Prefix "Mukta"

Write-Host "[5/6] OpenDyslexic, Klee One, Patrick Hand, Kalam, Caveat, Chilanka..."
foreach ($f in @("OpenDyslexic-Regular.otf", "OpenDyslexic-Bold.otf", "OpenDyslexic-Italic.otf")) {
  $null = Download-Font -DirName "opendyslexic" -FileName $f -Url "https://raw.githubusercontent.com/antijingoist/opendyslexic/main/compiled/$f"
}
Download-GoogleStatic -Family "Klee+One" -DirName "klee" -Prefix "Klee" -Weights '400;600' -Suffixes @('Regular', 'SemiBold')
Download-GoogleRaw -GoogleDir "patrickhand" -FileName "PatrickHand-Regular.ttf" -DirName "patrick-hand"
Download-GoogleRaw -GoogleDir "kalam" -FileName "Kalam-Regular.ttf" -DirName "kalam"
Download-GoogleRaw -GoogleDir "kalam" -FileName "Kalam-Bold.ttf" -DirName "kalam"
Download-GoogleRaw -GoogleDir "kalam" -FileName "Kalam-Light.ttf" -DirName "kalam"
$null = Download-Font -DirName "caveat" -FileName "Caveat-Variable.ttf" -Url "https://raw.githubusercontent.com/google/fonts/main/ofl/caveat/Caveat%5Bwght%5D.ttf"
$null = Download-Font -DirName "chilanka" -FileName "Chilanka-Regular.ttf" -Url "https://smc.org.in/downloads/fonts/chilanka/Chilanka-Regular.ttf"

Write-Host "[6/6] CJK Bold fonts (download-only, ~15 MB each)..."
$cjkVariants = @(
  @{variant="sc"; dir="noto-sans-cjk-sc"}
  @{variant="tc"; dir="noto-sans-cjk-tc"}
  @{variant="jp"; dir="noto-sans-cjk-jp"}
  @{variant="kr"; dir="noto-sans-cjk-kr"}
  @{variant="hk"; dir="noto-sans-cjk-hk"}
)

foreach ($v in $cjkVariants) {
  $fileName = "NotoSansCJK$($v.variant)-Bold.otf"
  $targetDir = Join-Path $FontsDir $v.dir
  $target = Join-Path $targetDir $fileName

  if (Test-ValidFont $target) {
    Write-Host "  [OK] $($v.dir)/$fileName already exists" -ForegroundColor Green
    continue
  }

  Write-Host "  Downloading CJK Bold ($($v.variant))..." -ForegroundColor Yellow
  $zipUrl = "https://github.com/notofonts/noto-cjk/releases/download/Sans2.004/03_NotoSansCJK$($v.variant).zip"

  try {
    if (-not (Test-Path -LiteralPath $targetDir)) { New-Item -ItemType Directory -Path $targetDir -Force | Out-Null }
    $tmpZip = Join-Path ([System.IO.Path]::GetTempPath()) ("cjk-" + [guid]::NewGuid().ToString('N') + ".zip")
    Invoke-WebRequest -Uri $zipUrl -OutFile $tmpZip -UseBasicParsing -ErrorAction Stop

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($tmpZip)
    $entry = $zip.Entries | Where-Object { $_.Name -eq $fileName }
    if ($entry) {
      [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry[0], $target, $true)
    }
    $zip.Dispose()
    Remove-Item -LiteralPath $tmpZip -Force -ErrorAction SilentlyContinue

    if (Test-ValidFont $target) {
      $size = "{0:N1} KB" -f ((Get-Item -LiteralPath $target).Length / 1KB)
      Write-Host "  [OK] $($v.dir)/$fileName downloaded ($size)" -ForegroundColor Green
    } else {
      Write-Host "  [FAIL] $fileName invalid after download" -ForegroundColor Red
    }
  } catch {
    Write-Host "  [FAIL] Failed to download $fileName" -ForegroundColor Red
  }
}

Write-Host "=== Font download complete ===" -ForegroundColor Green
Write-Host "TIP: System fonts (Times New Roman, Cambria) are pre-installed." -ForegroundColor Cyan
