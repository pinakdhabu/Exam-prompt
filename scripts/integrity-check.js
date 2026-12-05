#!/usr/bin/env node
/**
 * integrity-check.js — Cross-platform base integrity check
 *
 * Works on Linux, macOS, and Windows (Node.js).
 * Checks that the repo foundation is intact:
 *   1. skills.json vs disk sync
 *   2. AGENTS.md freshness
 *   3. package.json validity
 *   4. Git working tree clean
 *   5. No orphan skill dirs
 *   6. Font files essential check
 *
 * Usage: node scripts/integrity-check.js
 *        npm run integrity
 */
const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

const ROOT = __dirname + '/..';
let passed = 0;
let failed = 0;
const errors = [];

function ok(msg) { passed++; console.log(`  ✅ ${msg}`); }
function fail(msg) { failed++; errors.push(msg); console.log(`  ❌ ${msg}`); }

function readJSON(p) {
  try { return JSON.parse(fs.readFileSync(p, 'utf-8')); }
  catch { return null; }
}

function dirCount(p) {
  try {
    return fs.readdirSync(p).filter(f => fs.statSync(path.join(p, f)).isDirectory()).length;
  } catch { return -1; }
}

console.log('=== Exam Prompt — Base Integrity Check ===\n');

// ─── 1. Package.json validity ─────────────────────────
console.log('[1/6] Validating package.json...');
const pkg = readJSON(path.join(ROOT, 'package.json'));
if (pkg && pkg.scripts) {
  const count = Object.keys(pkg.scripts).length;
  ok(`package.json valid (${count} scripts)`);
} else {
  fail('package.json broken or missing scripts');
}

// ─── 2. skills.json vs disk ───────────────────────────
console.log('[2/6] Verifying skills.json vs disk...');
const skillsJson = readJSON(path.join(ROOT, 'skills/skills.json'));
const diskCount = dirCount(path.join(ROOT, 'skills'));
if (skillsJson && skillsJson.skills) {
  const jsonCount = skillsJson.skills.length;
  if (jsonCount === diskCount) {
    ok(`skills.json: ${jsonCount} skills matches disk (${diskCount})`);
  } else {
    fail(`skills.json lists ${jsonCount}, disk has ${diskCount}`);
  }
} else {
  fail('skills/skills.json not found or invalid');
}

// ─── 3. AGENTS.md freshness ───────────────────────────
console.log('[3/6] Checking AGENTS.md freshness...');
try {
  const runner = path.join(ROOT, 'scripts', 'runner.js');
  const nullDev = process.platform === 'win32' ? 'nul' : '/dev/null';
  const cmd = 'node "' + runner + '" generate-agents-md --dry-run 2>' + nullDev;
  const generated = execSync(cmd, {
    cwd: ROOT, stdio: 'pipe', encoding: 'utf-8', shell: true,
  });
  const lines = generated.split('\n').filter(l => !/^(WARN|INFO|ERR)/.test(l));
  const cleanOutput = lines.join('\n').replace(/\r/g, '').trimEnd() + '\n';
  const current = fs.readFileSync(path.join(ROOT, 'AGENTS.md'), 'utf-8').replace(/^\uFEFF/, '').replace(/\r/g, '').trimEnd() + '\n';
  if (cleanOutput === current) {
    ok('AGENTS.md is fresh');
  } else {
    fail('AGENTS.md is stale - run: npm run generate:agents');
  }
} catch {
  fail('Could not verify AGENTS.md freshness');
}

// ─── 4. No orphan skill dirs ──────────────────────────
console.log('[4/6] Checking for orphan skill directories...');
const skillsDir = path.join(ROOT, 'skills');
const orphans = fs.readdirSync(skillsDir).filter(f => {
  const dir = path.join(skillsDir, f);
  return fs.statSync(dir).isDirectory() && !fs.existsSync(path.join(dir, 'SKILL.md'));
});
if (orphans.length === 0) {
  ok('No orphan skill directories');
} else {
  fail(`Orphan directories without SKILL.md: ${orphans.join(', ')}`);
}

// ─── 5. Git working tree check (best-effort) ──────────
console.log('[5/6] Checking git working tree...');
try {
  const status = execSync('git status --porcelain', { cwd: ROOT, encoding: 'utf-8' }).trim();
  if (!status) {
    ok('Git working tree clean');
  } else {
    const untracked = status.split('\n').filter(l => l.startsWith('??')).length;
    const modified = status.split('\n').length - untracked;
    if (modified === 0) {
      ok(`Git working tree clean (${untracked} untracked files)`);
    } else {
      fail(`${modified} modified tracked file(s) — commit or stash`);
    }
  }
} catch {
  fail('Git not available — skipping working tree check');
}

// ─── 6. Font files essential check ────────────────────
console.log('[6/6] Checking essential fonts...');
const fontsDir = path.join(ROOT, 'fonts');
const required = [
  ['termes', 'texgyretermes-regular.otf'],
  ['termes', 'texgyretermes-bold.otf'],
  ['dejavu', 'DejaVuSans.ttf'],
  ['dejavu', 'DejaVuSerif.ttf'],
  ['dejavu', 'DejaVuSansMono.ttf'],
  ['caskaydia', 'CaskaydiaCoveNerdFontMono-Regular.ttf'],
  ['caskaydia', 'CaskaydiaCoveNerdFontMono-Bold.ttf'],
  ['termes-math', 'texgyretermes-math.otf'],
  ['noto-sans-devanagari', 'NotoSansDevanagari-Regular.ttf'],
  ['noto-sans-devanagari', 'NotoSansDevanagari-Bold.ttf'],
  ['noto-serif-devanagari', 'NotoSerifDevanagari-Regular.ttf'],
  ['noto-serif-devanagari', 'NotoSerifDevanagari-Bold.ttf'],
  ['shobhika', 'Shobhika-Regular.otf'],
  ['shobhika', 'Shobhika-Bold.otf'],
  ['mukta', 'Mukta-Regular.ttf'],
  ['mukta', 'Mukta-Bold.ttf'],
  ['opendyslexic', 'OpenDyslexic-Regular.otf'],
  ['opendyslexic', 'OpenDyslexic-Bold.otf'],
  ['opendyslexic', 'OpenDyslexic-Italic.otf'],
  ['klee', 'Klee-Regular.ttf'],
  ['klee', 'Klee-SemiBold.ttf'],
  ['patrick-hand', 'PatrickHand-Regular.ttf'],
  ['chilanka', 'Chilanka-Regular.ttf'],
  ['noto-sans-bengali', 'NotoSansBengali-Regular.ttf'],
  ['noto-sans-gujarati', 'NotoSansGujarati-Regular.ttf'],
  ['noto-sans-gurmukhi', 'NotoSansGurmukhi-Regular.ttf'],
  ['noto-sans-tamil', 'NotoSansTamil-Regular.ttf'],
  ['noto-sans-telugu', 'NotoSansTelugu-Regular.ttf'],
  ['noto-sans-kannada', 'NotoSansKannada-Regular.ttf'],
  ['noto-sans-malayalam', 'NotoSansMalayalam-Regular.ttf'],
  ['noto-sans-oriya', 'NotoSansOriya-Regular.ttf'],
  ['noto-sans-sinhala', 'NotoSansSinhala-Regular.ttf'],
  ['noto-sans-arabic', 'NotoNaskhArabic-Regular.ttf'],
  ['noto-sans-hebrew', 'NotoSansHebrew-Regular.ttf'],
  ['noto-sans-thai', 'NotoSansThai-Regular.ttf'],
  ['noto-sans-lao', 'NotoSansLao-Regular.ttf'],
  ['noto-sans-khmer', 'NotoSansKhmer-Regular.ttf'],
  ['noto-sans-myanmar', 'NotoSansMyanmar-Regular.ttf'],
  ['noto-sans-cjk-sc', 'NotoSansCJKsc-Regular.otf'],
  ['noto-sans-cjk-tc', 'NotoSansCJKtc-Regular.otf'],
  ['noto-sans-cjk-jp', 'NotoSansCJKjp-Regular.otf'],
  ['noto-sans-cjk-kr', 'NotoSansCJKkr-Regular.otf'],
  ['noto-sans-cjk-hk', 'NotoSansCJKhk-Regular.otf'],
  ['noto-sans-armenian', 'NotoSansArmenian-Regular.ttf'],
  ['noto-sans-georgian', 'NotoSansGeorgian-Regular.ttf'],
  ['noto-sans-ethiopic', 'NotoSansEthiopic-Regular.ttf'],
];
const FONT_SIGS = new Set(['00010000', '4f54544f', '74727565', '74746366', '774f4632', '774f4646']);
function fontMagicOk(fp) {
  try {
    const b = fs.readFileSync(fp);
    return b.length >= 100 && FONT_SIGS.has(b.subarray(0, 4).toString('hex'));
  } catch { return false; }
}
const missingFonts = [];
for (const [subdir, file] of required) {
  const fp = path.join(fontsDir, subdir, file);
  if (!fs.existsSync(fp)) {
    missingFonts.push(`${subdir}/${file}`);
  } else if (!fontMagicOk(fp)) {
    missingFonts.push(`${subdir}/${file} (invalid font data)`);
  }
}
// Scan every font file under fonts/: HTML-corrupted downloads must fail loudly.
const corruptFonts = [];
(function walk(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p);
    else if (/\.(ttf|otf)$/i.test(e.name) && !fontMagicOk(p)) corruptFonts.push(path.relative(path.resolve(ROOT), p));
  }
})(fontsDir);
if (missingFonts.length === 0 && corruptFonts.length === 0) {
  ok(`All essential fonts present (${required.length} files)`);
} else {
  fail(`Missing/invalid fonts: ${missingFonts.join(', ')}`);
  if (corruptFonts.length) fail(`${corruptFonts.length} corrupt font file(s): ${corruptFonts.join(', ')}`);
}

// ─── Results ──────────────────────────────────────────
console.log('\n=== Results ===');
if (errors.length) {
  errors.forEach(e => console.log(`  ❌ ${e}`));
}
console.log(`  Passed: ${passed} / ${passed + failed}`);
if (failed > 0) {
  console.log(`  FAILED: ${failed} checks — base integrity compromised`);
  process.exit(1);
} else {
  console.log('  ✅ Base integrity: STRONG');
  process.exit(0);
}
