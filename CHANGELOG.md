# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Planned
- `img-resize`, `dupe-find`, `csv-convert`, `rename`, `serve`, and `pdf-merge` tools.
- User config file (`~/.sja.yml`) and shell completions.

## [0.1.0] - 2026-05-21

### Added
- Initial release of the `sja` command-line toolkit, built on Thor.
- `file-organizer` — sort a directory's files into category folders, with
  `--dry-run`, `--recursive`, and `--copy`; auto-resolves name collisions.
- `csv-clean` — trim whitespace, drop blank rows, and remove duplicate rows,
  with `--output`, `--no-header`, and `--keep-duplicates`.
- `json-format` — validate and pretty-print JSON, with `--in-place`, `--output`,
  `--indent`, and `--compact`, plus precise parse-error reporting.
- `web-scrape` — extract links, headings, and images from a page into CSV, with
  absolute-URL resolution, redirect following, and `--timeout`.
- `stats` — profile a CSV (row/column counts, inferred types, missing & unique
  values, numeric summaries).
- Shared colored output and progress bars, `NO_COLOR`/`--no-color` support, and
  consistent, friendly error handling across all commands.
- Full RSpec suite and RuboCop configuration.

[Unreleased]: https://github.com/sja-thedude/SJA-CLI-Toolkit/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/sja-thedude/SJA-CLI-Toolkit/releases/tag/v0.1.0
