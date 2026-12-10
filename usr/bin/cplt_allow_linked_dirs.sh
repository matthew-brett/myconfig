#!/usr/bin/env bash
# Grant cplt read access to symlinked directories in this repo (their resolved targets).
#
# Usage:
#   setup/cplt_allow_linked_dirs.sh           # apply allow.read for each target
#   setup/cplt_allow_linked_dirs.sh --list    # list symlinked directories only
#   setup/cplt_allow_linked_dirs.sh --dry-run # print cplt commands without running
set -euo pipefail

ROOT=$PWD

list_only=false
dry_run=false
for arg in "$@"; do
  case "$arg" in
    --list) list_only=true ;;
    --dry-run) dry_run=true ;;
    -h|--help)
      sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "error: unknown argument: $arg" >&2
      exit 2
      ;;
  esac
done

if ! command -v cplt >/dev/null 2>&1; then
  echo "error: cplt not found on PATH" >&2
  exit 1
fi

declare -a targets=()
while IFS= read -r -d '' link; do
  if [[ ! -d "$link" ]]; then
    continue
  fi
  resolved="$(realpath "$link")"
  rel="${link#"$ROOT"/}"
  printf '%s -> %s\n' "$rel" "$resolved"
  if $list_only; then
    continue
  fi
  seen=false
  if ((${#targets[@]} > 0)); then
    for t in "${targets[@]}"; do
      if [[ "$t" == "$resolved" ]]; then
        seen=true
        break
      fi
    done
  fi
  if ! $seen; then
    targets+=("$resolved")
  fi
done < <(find "$ROOT" -type l -print0)

if $list_only; then
  exit 0
fi

if [[ ${#targets[@]} -eq 0 ]]; then
  echo "No symlinked directories found under $ROOT"
  exit 0
fi

for path in "${targets[@]}"; do
  cmd=(cplt config set --local allow.read "$path")
  if $dry_run; then
    printf '%q ' "${cmd[@]}"
    echo
  else
    echo "Setting allow.read: $path"
    "${cmd[@]}"
  fi
done

if ! $dry_run; then
  echo "Done. Approve with cplt trust if prompted."
fi
