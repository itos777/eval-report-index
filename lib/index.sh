# shellcheck shell=bash

TITLE="Eval Reports"
REPORTS_DIR="reports"
OUTPUT_FILE="index.html"

usage() {
  cat <<'USAGE'
Usage: eval-index [options]

Build an HTML index for local evaluation report CSV files.

Options:
  --config PATH   TOML config file (default: config/index.toml)
  --reports PATH  Override reports directory
  --output PATH   Override output HTML file
  -h, --help      Show this help
USAGE
}

die() {
  echo "eval-index: $*" >&2
  exit 1
}

load_config() {
  local config_path="$1"
  [[ -f "$config_path" ]] || die "config not found: $config_path"

  local generated
  generated="$(python3 - "$config_path" <<'PY'
import shlex
import sys
import tomllib

path = sys.argv[1]
with open(path, "rb") as handle:
    data = tomllib.load(handle)

defaults = {
    "title": "Eval Reports",
    "reports_dir": "reports",
    "output_file": "index.html",
}
for key, default in defaults.items():
    value = data.get(key, default)
    if not isinstance(value, str):
        raise SystemExit(f"{key} must be a string")
    print(f"{key.upper()}={shlex.quote(value)}")
PY
)"
  eval "$generated"
}

render_index() {
  local title="$1"
  local reports_dir="$2"
  local output_file="$3"
  local file_list=()
  local file

  while IFS= read -r -d '' file; do
    file_list+=("$file")
  done < <(find "$reports_dir" -maxdepth 1 -type f -name '*.csv' -print0 | sort -z)

  python3 - "$title" "$output_file" "${file_list[@]}" <<'PY'
import csv
import html
import os
import sys

title = sys.argv[1]
output_path = sys.argv[2]
paths = sys.argv[3:]

rows = []
for path in paths:
    with open(path, newline='', encoding='utf-8') as handle:
        reader = csv.DictReader(handle)
        fields = set(reader.fieldnames or [])
        missing = {'case', 'score', 'status'} - fields
        if missing:
            names = ', '.join(sorted(missing))
            raise SystemExit(f'{path}: missing columns: {names}')

        cases = 0
        total = 0.0
        passed = 0
        for record in reader:
            cases += 1
            try:
                score = float(record['score'])
            except (TypeError, ValueError):
                raise SystemExit(f'{path}: score must be numeric')
            total += score
            if record['status'].strip().lower() == 'pass':
                passed += 1

    average = total / cases if cases else 0.0
    rows.append(
        {
            'name': os.path.basename(path),
            'cases': cases,
            'average': average,
            'passed': passed,
        }
    )

rows.sort(key=lambda item: item['name'])
total_cases = sum(item['cases'] for item in rows)

lines = [
    '<!doctype html>',
    '<html lang="en">',
    '<head>',
    '  <meta charset="utf-8">',
    f'  <title>{html.escape(title)}</title>',
    '  <style>',
    '    body { font-family: system-ui, sans-serif; margin: 2rem; }',
    '    table { border-collapse: collapse; width: 100%; }',
    '    th, td { border-bottom: 1px solid #ccc; padding: 0.5rem; text-align: left; }',
    '    td.number { text-align: right; }',
    '  </style>',
    '</head>',
    '<body>',
    f'  <h1>{html.escape(title)}</h1>',
    f'  <p>{len(rows)} reports, {total_cases} cases</p>',
    '  <table>',
    '    <thead>',
    '      <tr><th>Report</th><th>Cases</th><th>Average</th><th>Passed</th></tr>',
    '    </thead>',
    '    <tbody>',
]
for item in rows:
    name = html.escape(item['name'])
    lines.append(
        '      <tr>'
        + '<td>' + name + '</td>'
        + "<td class='number'>" + str(item['cases']) + '</td>'
        + "<td class='number'>" + f"{item['average']:.2f}" + '</td>'
        + "<td class='number'>" + str(item['passed']) + '</td>'
        + '</tr>'
    )
lines.extend(['    </tbody>', '  </table>', '</body>', '</html>', ''])

with open(output_path, 'w', encoding='utf-8') as handle:
    handle.write(chr(10).join(lines))

print(f'indexed {len(rows)} reports -> {output_path}')
PY
}
