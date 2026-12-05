#!/usr/bin/env node
/**
 * sync-architectures.js — Mirror the website subset of architecture diagrams
 * from the canonical architectures/ tree into docs/architectures/ (GitHub
 * Pages serves only docs/, and docs/index.html links to these files).
 *
 * Canonical source: architectures/d2/*.d2 + architectures/exports/*
 * (exports are rendered by .github/workflows/render-diagrams.yml).
 * Run after re-rendering diagrams: npm run sync:architectures
 */
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const SRC = path.join(ROOT, 'architectures');
const DST = path.join(ROOT, 'docs', 'architectures');

// Files the docs site links to (keep in sync with docs/index.html).
const SITE_FILES = [
  'd2/system.d2',
  'd2/rag-pipeline.d2',
  'd2/deployment.d2',
  'd2/student-flow.d2',
  'exports/system.svg',
  'exports/system.png',
  'exports/rag-pipeline.svg',
  'exports/rag-pipeline.png',
  'exports/deployment.svg',
  'exports/deployment.png',
  'exports/student-flow.svg',
  'exports/student-flow.png',
];

let copied = 0;
for (const rel of SITE_FILES) {
  const from = path.join(SRC, rel);
  const to = path.join(DST, rel);
  if (!fs.existsSync(from)) {
    console.error(`MISSING source: architectures/${rel}`);
    process.exit(1);
  }
  fs.mkdirSync(path.dirname(to), { recursive: true });
  fs.copyFileSync(from, to);
  copied++;
}
console.log(`Synced ${copied} architecture files architectures/ -> docs/architectures/`);
