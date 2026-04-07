#!/usr/bin/env bash
set -euo pipefail

# ─── export-dsl.sh ────────────────────────────────────────────────────────────
# Exports the Ruby DSL architecture data as JSON for the SvelteKit web app.
#
# Steps:
#   1. Ensure Ruby/Bundler are available (skip gracefully if not)
#   2. Run `bundle exec breakdex` commands to produce JSON
#   3. Validate each file is valid JSON
#   4. Convert snake_case keys → camelCase via Node.js post-processor
#
# If Ruby is unavailable, the script exits cleanly so that pre-committed
# fixture JSON files in src/lib/data/ can serve as a fallback for CI
# or environments without the Ruby toolchain.
# ──────────────────────────────────────────────────────────────────────────────

# Navigate to repo root (parent of web/)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
WEB_DIR="$REPO_ROOT/web"
DATA_DIR="$WEB_DIR/src/lib/data"

echo "=== Breakdex DSL Export ==="
echo "  repo root:  $REPO_ROOT"
echo "  data dir:   $DATA_DIR"

# Ensure the data directory exists
mkdir -p "$DATA_DIR"

# ─── Check Ruby availability ──────────────────────────────────────────────────

# Activate mise if available (for Ruby version management)
if command -v mise &>/dev/null; then
  eval "$(mise activate bash 2>/dev/null)" || true
fi

if ! command -v ruby &>/dev/null || ! command -v bundle &>/dev/null; then
  echo ""
  echo "  ⚠  Ruby or Bundler not found — skipping DSL export."
  echo "     Using existing JSON fixture files in src/lib/data/."
  echo "     Install Ruby via mise (see mise.toml) to regenerate."
  echo ""

  # Verify fixture files exist
  for f in components.json graph.json system-stats.json; do
    if [ ! -f "$DATA_DIR/$f" ]; then
      echo "  ✗ Missing fixture: $DATA_DIR/$f"
      echo "    Cannot build without either Ruby or pre-generated fixtures."
      exit 1
    fi
  done

  echo "  ✓ Fixture files present — proceeding with existing data."
  exit 0
fi

# ─── Install gems (skip if lock is fresh) ─────────────────────────────────────

cd "$REPO_ROOT"

if bundle check &>/dev/null; then
  echo "  ✓ Bundle dependencies satisfied"
else
  echo "  → Running bundle install..."
  bundle install --quiet
fi

# ─── Export JSON from Ruby DSL ────────────────────────────────────────────────

echo ""
echo "Exporting architecture data..."

echo "  → contracts..."
bundle exec breakdex contracts --format json > "$DATA_DIR/components.json"

echo "  → graph..."
bundle exec breakdex graph --format json > "$DATA_DIR/graph.json"

echo "  → stats..."
bundle exec breakdex stats --format json > "$DATA_DIR/system-stats.json"

# ─── Validate JSON ────────────────────────────────────────────────────────────

echo ""
echo "Validating JSON..."

validate_json() {
  local file="$1"
  if node -e "JSON.parse(require('fs').readFileSync('$file', 'utf-8'))" 2>/dev/null; then
    echo "  ✓ $(basename "$file") — valid JSON"
  elif python3 -m json.tool "$file" >/dev/null 2>&1; then
    echo "  ✓ $(basename "$file") — valid JSON (python3)"
  else
    echo "  ✗ $(basename "$file") — INVALID JSON"
    exit 1
  fi
}

validate_json "$DATA_DIR/components.json"
validate_json "$DATA_DIR/graph.json"
validate_json "$DATA_DIR/system-stats.json"

# ─── Transform snake_case → camelCase ─────────────────────────────────────────

echo ""
echo "Transforming keys to camelCase..."
node "$WEB_DIR/scripts/transform-keys.js"

echo ""
echo "=== Export complete ==="
