#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
AUDIT="${ROOT_DIR}/scripts/audit-editor-defaults.sh"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

pass=0
fail=0

check_status() {
  local expected="$1"
  shift
  local label="$1"
  shift
  set +e
  "$@" >"$TMP_DIR/stdout" 2>"$TMP_DIR/stderr"
  local status=$?
  set -e
  if [[ "$status" -eq "$expected" ]]; then
    printf 'ok - %s\n' "$label"
    pass=$((pass + 1))
  else
    printf 'not ok - %s (expected %s, got %s)\n' "$label" "$expected" "$status"
    sed 's/^/  /' "$TMP_DIR/stderr"
    fail=$((fail + 1))
  fi
}

cp "$ROOT_DIR/.editorconfig" "$TMP_DIR/editorconfig"
cp "$ROOT_DIR/config/editor-profiles.json" "$TMP_DIR/profiles.json"

check_status 0 "valid defaults pass" "$AUDIT" --config "$TMP_DIR/editorconfig" --profiles "$TMP_DIR/profiles.json"

sed 's/root = true/root = false/' "$ROOT_DIR/.editorconfig" > "$TMP_DIR/editorconfig-bad-root"
check_status 3 "root false is rejected" "$AUDIT" --config "$TMP_DIR/editorconfig-bad-root" --profiles "$TMP_DIR/profiles.json"

printf '{"version": 1, "languages": {}}\n' > "$TMP_DIR/profiles-empty.json"
check_status 2 "missing bash profile is rejected" "$AUDIT" --config "$TMP_DIR/editorconfig" --profiles "$TMP_DIR/profiles-empty.json"

printf '{not-json}\n' > "$TMP_DIR/profiles-broken.json"
check_status 2 "malformed JSON is rejected" "$AUDIT" --config "$TMP_DIR/editorconfig" --profiles "$TMP_DIR/profiles-broken.json"

check_status 1 "missing config is rejected" "$AUDIT" --config "$TMP_DIR/absent" --profiles "$TMP_DIR/profiles.json"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[[ "$fail" -eq 0 ]]
