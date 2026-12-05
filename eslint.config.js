// ESLint flat config — migrated from .eslintrc.json (ESLint v10 dropped legacy config).
const nodeGlobals = {
  require: 'readonly',
  module: 'writable',
  exports: 'writable',
  __dirname: 'readonly',
  __filename: 'readonly',
  process: 'readonly',
  console: 'readonly',
  Buffer: 'readonly',
  global: 'readonly',
  setTimeout: 'readonly',
  clearTimeout: 'readonly',
  setInterval: 'readonly',
  clearInterval: 'readonly',
  setImmediate: 'readonly',
  clearImmediate: 'readonly',
  URL: 'readonly',
  fetch: 'readonly',
  Promise: 'readonly',
  Symbol: 'readonly',
  BigInt: 'readonly',
};

module.exports = [
  {
    ignores: [
      'node_modules/**',
      'architectures/**',
      'generated-examples/**',
      'cline_docs/**',
      'templates/**',
    ],
  },
  {
    files: ['scripts/*.js'],
    languageOptions: {
      ecmaVersion: 2022,
      sourceType: 'commonjs',
      globals: nodeGlobals,
    },
    rules: {
      'no-unused-vars': ['warn', { argsIgnorePattern: '^_', varsIgnorePattern: '^_' }],
      'no-undef': 'error',
      'no-redeclare': 'error',
      'no-constant-condition': 'warn',
      'no-empty': ['warn', { allowEmptyCatch: true }],
      'no-extra-semi': 'warn',
      'no-unreachable': 'error',
      eqeqeq: ['warn', 'smart'],
      'no-var': 'warn',
      'prefer-const': 'warn',
      'no-process-exit': 'off',
    },
  },
  {
    // notebook-to-pdf.js runs code inside page.evaluate() in Chromium.
    files: ['scripts/notebook-to-pdf.js'],
    languageOptions: {
      globals: {
        document: 'readonly',
        window: 'readonly',
      },
    },
  },
];
