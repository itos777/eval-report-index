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
