# SJA Toolkit

> A command-line Swiss army knife — a growing set of focused productivity tools under one `sja` command.

[![Ruby](https://img.shields.io/badge/Ruby-%3E%3D%203.0-CC342D?logo=ruby&logoColor=white)](https://www.ruby-lang.org)
[![Built with Thor](https://img.shields.io/badge/CLI-Thor-555?logo=ruby&logoColor=white)](https://github.com/rails/thor)
[![Tests](https://img.shields.io/badge/specs-RSpec-43A047)](https://rspec.info)
[![Style](https://img.shields.io/badge/style-RuboCop-7B42BC)](https://rubocop.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

SJA Toolkit bundles the small, repetitive jobs you keep reaching for — sorting a
messy folder, cleaning a CSV, validating JSON, scraping a page, profiling a
dataset — into a single, consistent CLI. Every command ships with **colored
output**, **progress bars**, and **friendly, actionable error messages**.

```text
┌──────────────────┐
│  File Organizer  │
└──────────────────┘
› Target directory: /Users/you/Downloads
Organizing |██████████████████████████████| 100% (128/128)

✔ Sorted 128 files into 6 categories.
  • Images: 64
  • Documents: 38
  • Archives: 12
  • Code: 9
  • Videos: 4
  • Other: 1
```

---

## Table of contents

- [Features](#features)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Commands](#commands)
  - [`sja file-organizer`](#sja-file-organizer-path)
  - [`sja csv-clean`](#sja-csv-clean-file)
  - [`sja json-format`](#sja-json-format-file)
  - [`sja web-scrape`](#sja-web-scrape-url)
  - [`sja stats`](#sja-stats-file)
- [Global options](#global-options)
- [Roadmap](#roadmap)
- [Development](#development)
- [Contributing](#contributing)
- [License](#license)

---

## Features

- **Five tools, one command.** No more juggling one-off scripts — everything lives under `sja`.
- **Beautiful terminal UX.** Colored output ([colorize](https://github.com/fazibear/colorize)) and live progress bars ([ruby-progressbar](https://github.com/jfelchner/ruby-progressbar)).
- **Friendly failures.** Clear, colored error messages with non-zero exit codes — no raw stack traces for expected problems.
- **Safe by default.** `--dry-run` previews, automatic de-duplication of filenames, and never overwrites your originals unless you ask.
- **Scriptable.** Honors `NO_COLOR` and `--no-color` so output stays clean in pipes and CI.
- **`--help` everywhere.** Every command documents its own flags and usage examples.
- **Battle-tested.** Full RSpec suite (with mocked network requests) and a clean RuboCop config.

## Installation

### As a command-line tool

```bash
gem install sja-toolkit
```

> Not yet published to RubyGems? Install straight from source (see below).

### From source

```bash
git clone https://github.com/sja-thedude/SJA-CLI-Toolkit.git
cd SJA-CLI-Toolkit
bundle install
bundle exec exe/sja --help

# optional: install the gem locally so `sja` is on your PATH
gem build sja-toolkit.gemspec
gem install ./sja-toolkit-*.gem
```

### In a Gemfile

```ruby
gem "sja-toolkit"
```

## Quick start

```bash
sja                       # list every available command
sja help file-organizer   # detailed help for one command
sja version               # print the version

sja file-organizer ~/Downloads --dry-run
sja csv-clean contacts.csv
sja json-format config.json
sja web-scrape https://example.com
sja stats sales.csv
```

---

## Commands

### `sja file-organizer PATH`

Scans a directory and sorts every file into a category sub-folder based on its
extension: **Images, Documents, Videos, Audio, Code, Archives,** or **Other**.

```bash
# Preview the changes without touching anything
sja file-organizer ~/Downloads --dry-run

# Actually organize the folder
sja file-organizer ~/Downloads

# Recurse into sub-directories and copy instead of move
sja file-organizer ~/Downloads --recursive --copy
```

| Option            | Alias | Description                                             |
| ----------------- | ----- | ------------------------------------------------------- |
| `--dry-run`       | `-d`  | Preview the changes without moving any files            |
| `--recursive`     | `-r`  | Organize files in nested sub-directories too            |
| `--copy`          | `-c`  | Copy files into category folders instead of moving them |

**Highlights:** files with no extension land in `Other`, and name collisions are
resolved automatically (`report.pdf` → `report (1).pdf`) so nothing is ever
overwritten.

---

### `sja csv-clean FILE`

Reads a CSV, **trims whitespace** from every cell, **drops blank rows**, and
**removes exact duplicate rows**, then writes a cleaned copy and reports exactly
what changed.

```bash
sja csv-clean data.csv                       # → data_cleaned.csv
sja csv-clean data.csv --output clean.csv    # custom destination
sja csv-clean data.csv --no-header           # first row is data, not a header
sja csv-clean data.csv --keep-duplicates     # trim & de-blank, keep dupes
```

| Option              | Alias | Description                                              |
| ------------------- | ----- | ------------------------------------------------------- |
| `--output PATH`     | `-o`  | Where to write the cleaned CSV (default `<name>_cleaned.csv`) |
| `--no-header`       |       | Treat the first row as data instead of a header         |
| `--keep-duplicates` |       | Keep duplicate rows instead of removing them            |

```text
✔ Cleaned file written to data_cleaned.csv
  • Rows read: 6
  • Empty rows removed: 2
  • Duplicate rows removed: 1
  • Rows written: 3
```

---

### `sja json-format FILE`

Validates a JSON file, reports its structure, and pretty-prints it (with optional
syntax highlighting in the terminal). On failure it points you at the offending
line.

```bash
sja json-format config.json                       # validate + pretty-print to screen
sja json-format config.json --in-place            # rewrite the file, formatted
sja json-format config.json --output pretty.json  # write a formatted copy
sja json-format config.json --indent 4            # 4-space indentation
sja json-format config.json --compact             # minify instead
```

| Option          | Alias | Description                                       |
| --------------- | ----- | ------------------------------------------------ |
| `--output PATH` | `-o`  | Write the formatted JSON to this path             |
| `--in-place`    | `-i`  | Overwrite the original file with the formatted version |
| `--indent N`    |       | Spaces per indent level (default `2`)             |
| `--compact`     |       | Minify the JSON instead of pretty-printing        |

```text
✔ Valid JSON.
  • Top-level type: Object
  • Total keys: 4
  • Max depth: 4
```

Invalid input produces a precise, colored error:

```text
✖ Invalid JSON: unexpected character: ',}' at line 1 column 12 (line 1: {"broken": ,})
```

---

### `sja web-scrape URL`

Fetches a webpage and extracts **every link, heading (h1–h6), and image** into a
single tidy CSV. Relative URLs are resolved to absolute ones, and `mailto:`,
`tel:`, `javascript:`, and in-page anchors are skipped. Redirects are followed.

```bash
sja web-scrape https://example.com
sja web-scrape example.com --output links.csv    # scheme is added for you
sja web-scrape https://example.com --timeout 30
```

| Option          | Alias | Description                                            |
| --------------- | ----- | ----------------------------------------------------- |
| `--output PATH` | `-o`  | Where to write the CSV (default `scrape_<host>_<timestamp>.csv`) |
| `--timeout N`   |       | Request timeout in seconds (default `15`)              |

The output CSV has four columns — `type`, `tag`, `text`, `url` — so links,
headings, and images live side by side and are easy to filter:

```text
✔ Scraped 47 elements → scrape_example.com_20260521_011500.csv
┌──────────┬───────┐
│ Type     │ Count │
├──────────┼───────┤
│ Links    │ 32    │
│ Headings │ 6     │
│ Images   │ 9     │
└──────────┴───────┘
```

---

### `sja stats FILE`

Profiles a CSV and prints a summary table: **row & column counts, inferred data
type, missing values, unique values,** and **min / max / mean** for numeric
columns.

```bash
sja stats sales.csv
sja stats sales.csv --no-header   # auto-name columns (column_1, column_2, ...)
```

| Option        | Description                                          |
| ------------- | --------------------------------------------------- |
| `--no-header` | Treat the first row as data and auto-name columns    |

```text
✔ Profiled 4 rows across 5 columns.
  • Rows: 4
  • Columns: 5
  • Total missing values: 2

┌────────┬─────────┬───────────┬────────┬──────────────────┐
│ Column │ Type    │ Missing   │ Unique │ Min / Max / Mean │
├────────┼─────────┼───────────┼────────┼──────────────────┤
│ name   │ string  │ 0 (0.0%)  │ 4      │ —                │
│ age    │ integer │ 1 (25.0%) │ 3      │ 25 / 40 / 31.67  │
│ score  │ float   │ 1 (25.0%) │ 3      │ 7.5 / 9.5 / 8.33 │
│ active │ boolean │ 0 (0.0%)  │ 2      │ —                │
│ joined │ date    │ 0 (0.0%)  │ 4      │ —                │
└────────┴─────────┴───────────┴────────┴──────────────────┘
```

The type detector recognizes integers, floats, booleans (`true/false/yes/no`),
ISO-style dates, and falls back to `string` (or `mixed` for inconsistent columns).

---

## Global options

| Option       | Description                                                          |
| ------------ | ------------------------------------------------------------------- |
| `--no-color` | Disable colored output (also auto-disabled when piped or when the `NO_COLOR` env var is set) |
| `--help`     | Show help for the toolkit or any command (`sja help <command>`)     |
| `version`    | Print the installed version (`sja version`)                          |

---

## Roadmap

SJA Toolkit is built to grow. Planned and in-progress tools:

- 🔜 **`sja img-resize PATH`** — batch-resize / compress / convert images.
- 🔜 **`sja dupe-find PATH`** — find duplicate files by content hash, not just name.
- 🔜 **`sja csv-convert FILE`** — convert between CSV ⇄ JSON ⇄ Excel.
- 🔜 **`sja rename PATH`** — bulk rename with patterns, sequences, and regex.
- 🔜 **`sja serve PATH`** — instant static file server for the current folder.
- 🔜 **`sja pdf-merge FILES`** — merge, split, and reorder PDF documents.
- 🔜 **Config file support** (`~/.sja.yml`) for per-user defaults.
- 🔜 **Shell completions** for Bash, Zsh, and Fish.
- 🔜 **Plugin API** so you can drop in your own `sja` subcommands.

Have an idea? [Open an issue](https://github.com/sja-thedude/SJA-CLI-Toolkit/issues) — contributions welcome.

---

## Development

```bash
git clone https://github.com/sja-thedude/SJA-CLI-Toolkit.git
cd SJA-CLI-Toolkit
bin/setup              # bundle install

bundle exec rspec      # run the test suite
bundle exec rubocop    # lint
bundle exec rake       # default task: run the specs
bin/console            # interactive prompt with the gem loaded
```

The project is organized as a standard gem:

```text
lib/
  sja_toolkit.rb              # entry point — wires everything together
  sja_toolkit/
    cli.rb                    # Thor command-line interface
    ui.rb                     # shared colored output + progress bars
    table.rb                  # dependency-free ASCII tables
    errors.rb                 # typed errors for clean failures
    commands/                 # one self-contained object per tool
exe/sja                       # the executable
spec/                         # RSpec tests for every tool
```

Each tool is a plain command object under `lib/sja_toolkit/commands/`, which keeps
the logic easy to unit-test in isolation from Thor.

## Contributing

1. Fork the repository and create a feature branch.
2. Add or update specs for your change (`bundle exec rspec`).
3. Make sure RuboCop is happy (`bundle exec rubocop`).
4. Open a pull request with a clear description.

## License

Released under the [MIT License](LICENSE).

## Author

Built and maintained by **Syeda Juveria Afreen** ([@sja-thedude](https://github.com/sja-thedude)).
