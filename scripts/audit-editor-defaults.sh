#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
DEFAULT_CONFIG="${ROOT_DIR}/.editorconfig"
DEFAULT_PROFILES="${ROOT_DIR}/config/editor-profiles.json"

usage() {
  printf 'Usage: %s [--config PATH] [--profiles PATH]\n' "${0##*/}"
  printf '\nValidates editor defaults and the JSON profile catalog.\n'
}

config_path="$DEFAULT_CONFIG"
profiles_path="$DEFAULT_PROFILES"

while (($# > 0)); do
  case "$1" in
    --config)
      [[ $# -ge 2 ]] || { printf 'missing value for --config\n' >&2; exit 64; }
      config_path="$2"
      shift 2
      ;;
    --profiles)
      [[ $# -ge 2 ]] || { printf 'missing value for --profiles\n' >&2; exit 64; }
      profiles_path="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 64
      ;;
  esac
done

fail() {
  printf 'audit: %s\n' "$1" >&2
  exit "${2:-1}"
}

require_file() {
  local path="$1"
  local label="$2"
  [[ -f "$path" ]] || fail "missing ${label}: ${path}" 1
}

require_section() {
  local section="$1"
  grep -Fq "$section" "$config_path" || fail "missing editorconfig section: ${section}" 3
}

require_file "$config_path" "editorconfig"
require_file "$profiles_path" "profile catalog"

grep -Eq '^root[[:space:]]*=[[:space:]]*true$' "$config_path" || fail "editorconfig must set root = true" 3
grep -Eq '^indent_size[[:space:]]*=[[:space:]]*2$' "$config_path" || fail "default indent_size must be 2" 3

require_section "[*.{sh,bash}]"
require_section "[*.py]"
require_section "[*.go]"
require_section "[*.{md,markdown}]"
require_section "[*.{conf,log}]"

if ! python3 - "$profiles_path" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as handle:
    data = json.load(handle)

if data.get("version") != 1:
    raise SystemExit("profile version must be 1")

languages = data.get("languages")
if not isinstance(languages, dict) or "bash" not in languages:
    raise SystemExit("profile catalog must include bash")

for name, profile in languages.items():
    if not isinstance(profile, dict):
        raise SystemExit(f"profile {name} must be an object")
    extensions = profile.get("extensions")
    if not isinstance(extensions, list) or not extensions:
        raise SystemExit(f"profile {name} needs extensions")

print(f"profiles: {len(languages)} languages")
PY
then
  fail "profile catalog is invalid" 2
fi

printf 'audit: editor defaults are consistent\n'
