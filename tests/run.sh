#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/reports"
cat > "$TMP/reports/alpha.csv" <<'CSV'
case,score,status
case-a,0.80,pass
case-b,0.40,fail
CSV
cat > "$TMP/reports/beta.csv" <<'CSV'
case,score,status
case-c,0.95,pass
CSV
cat > "$TMP/index.toml" <<'TOML'
title = "Test Eval Reports"
reports_dir = "reports"
output_file = "out/index.html"
TOML

(
  cd "$TMP"
  "$ROOT/bin/eval-index" --config index.toml >/dev/null
)

[[ -f "$TMP/out/index.html" ]] || { echo 'missing output' >&2; exit 1; }
grep -q 'alpha.csv' "$TMP/out/index.html"
grep -q 'beta.csv' "$TMP/out/index.html"
grep -q '0.60' "$TMP/out/index.html"

mkdir -p "$TMP/bad"
cat > "$TMP/bad/bad.csv" <<'CSV'
case,score
x,1
CSV
if (
  cd "$TMP"
  "$ROOT/bin/eval-index" --config index.toml --reports bad --output out/bad.html
) >/dev/null 2>&1; then
  echo 'expected missing columns to fail' >&2
  exit 1
fi

echo 'all tests passed'
