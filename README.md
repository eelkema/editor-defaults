# editor-defaults

Editor defaults for indentation and whitespace, expressed as an EditorConfig root file with a JSON catalog for per-language overrides. The repository is intentionally small: it documents the policy, ships a shell audit, and keeps formatting decisions reproducible across editors.

## Context

- The root `.editorconfig` is the entry point loaded by editors that implement the EditorConfig specification.
- `config/editor-profiles.json` mirrors the same policy in a machine-readable form for scripts and reviews.
- `scripts/audit-editor-defaults.sh` checks that the root file and catalog stay in sync on the keys that matter most.

## Defaults

- UTF-8, LF line endings, final newline required.
- Spaces with width 2 for general text and configuration files.
- Trailing whitespace trimmed except in Markdown and nginx-style `.conf`/`.log` files.
- Tabs are reserved for Go and Makefile recipes.

## Per-language overrides

- Bash: four spaces, case labels indented.
- Python: four spaces, line length 88.
- Go: tabs, width 4.
- Rust: four spaces, line length 100.
- JSON, YAML, TOML: two spaces.
- Markdown: trailing whitespace preserved so hard line breaks survive.
- Nginx access logs: treated as opaque text; the editor should not rewrite whitespace inside log lines.

## Usage

```sh
git clone https://github.com/eelkema/editor-defaults.git
cd editor-defaults
./scripts/audit-editor-defaults.sh
```

The audit exits `0` when the checked keys match, `1` for missing files, `2` for an invalid profile catalog, and `3` for an editorconfig mismatch.

## Caveats

- EditorConfig support varies by editor; the JSON catalog is not consumed automatically.
- The audit checks representative sections, not the full EditorConfig grammar.
- Nginx log lines are not formatted by this repository; the `.conf`/`.log` rules only prevent destructive whitespace trimming.

## Tests

```sh
./tests/test-audit.sh
```

The tests exercise the happy path and the missing-file, malformed-JSON, and root-mismatch failures.
