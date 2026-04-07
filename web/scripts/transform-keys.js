#!/usr/bin/env node

/**
 * transform-keys.js
 *
 * Post-processing step for the Ruby DSL JSON export.
 * Converts all snake_case keys to camelCase recursively,
 * so the SvelteKit frontend follows JavaScript conventions.
 *
 * Usage:  node scripts/transform-keys.js
 *   Reads and rewrites:
 *     src/lib/data/components.json
 *     src/lib/data/graph.json
 *     src/lib/data/system-stats.json
 */

import { readFileSync, writeFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const dataDir = join(__dirname, '..', 'src', 'lib', 'data');

/**
 * Convert a snake_case string to camelCase.
 * Handles leading underscores and multiple consecutive underscores.
 * Leaves strings that are already camelCase or single words untouched.
 */
function snakeToCamel(str) {
  // Preserve strings that don't contain underscores between word chars
  if (!/_[a-z0-9]/i.test(str)) return str;
  return str.replace(/_([a-z0-9])/gi, (_, char) => char.toUpperCase());
}

/**
 * Recursively transform all object keys from snake_case to camelCase.
 * Arrays and primitive values pass through unchanged.
 */
function transformKeys(obj) {
  if (Array.isArray(obj)) {
    return obj.map(transformKeys);
  }
  if (obj !== null && typeof obj === 'object') {
    const result = {};
    for (const [key, value] of Object.entries(obj)) {
      result[snakeToCamel(key)] = transformKeys(value);
    }
    return result;
  }
  return obj;
}

const files = ['components.json', 'graph.json', 'system-stats.json'];

let errors = 0;
for (const file of files) {
  const filePath = join(dataDir, file);
  try {
    const raw = readFileSync(filePath, 'utf-8');
    const data = JSON.parse(raw);
    const transformed = transformKeys(data);
    writeFileSync(filePath, JSON.stringify(transformed, null, 2) + '\n');
    console.log(`  ✓ ${file} — keys converted to camelCase`);
  } catch (err) {
    console.error(`  ✗ ${file} — ${err.message}`);
    errors++;
  }
}

if (errors > 0) {
  console.error(`\n${errors} file(s) failed transformation.`);
  process.exit(1);
}

console.log('\nAll JSON files transformed successfully.');
