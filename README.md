# eval-report-index

`eval-report-index` builds a static HTML index for local evaluation reports. Each report is a CSV export with `case`, `score`, and `status` columns. The script reads a small TOML config, scans a reports directory, and writes one page that shows pass counts and average scores.

## Quick start

```sh
bin/eval-index --config config/index.toml
```

Expected output:

```text
indexed 2 reports -> index.html
```

Open `index.html` in a browser. The page lists each CSV file, the number of cases, the average score, and how many cases passed.

## How it works

1. `bin/eval-index` loads `lib/index.sh`.
2. The TOML config is parsed with Python's standard `tomllib` module.
3. CSV files in `reports_dir` are sorted by file name.
4. A Python helper reads each CSV, checks for `case`, `score`, and `status`, and writes the HTML file.
5. The output file is replaced on every run, so repeated runs are safe.

## Configuration

`config/index.toml`:

```toml
title = "Local Evaluation Reports"
reports_dir = "reports"
output_file = "index.html"
```

- `title`: heading shown in the page.
- `reports_dir`: directory containing `*.csv` reports.
- `output_file`: path for the generated HTML file.

Command-line flags override the config values:

```sh
bin/eval-index --config config/index.toml --reports reports/2024 --output public/index.html
```

## CSV format

Each CSV must have a header row with these columns:

```csv
case,score,status
case-001,0.92,pass
case-002,0.41,fail
```

`score` must be a number. `status` is counted as a pass when it equals `pass` after trimming and lowercasing.

## Project layout

```text
bin/eval-index      entry point
lib/index.sh        config loading and HTML rendering
config/index.toml   default settings
tests/run.sh        smoke tests
```

## Development and tests

Run the test script from the repository root:

```sh
tests/run.sh
```

The tests create a temporary reports directory, generate an index, and check the HTML output. They also confirm that a CSV missing required columns exits with an error.

## Limitations

The index reads files from one directory only. It does not recurse into subdirectories, call external services, or store history between runs. Python 3.11 or newer is required for `tomllib`.

## License

MIT
