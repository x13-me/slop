#!/usr/bin/env bash
# Audit agent:model pairings against the currently available models.
#
# Usage:
#   pairings-audit.sh [models-file]
#
# With no argument, uses this host's live `opencode models` list. Pass a
# models file (one `provider/model` per line) to audit against another
# host's list — availability is per host, because auth.json is.
#
# Scans project-level ./opencode.json(c), ./.opencode/… and the global
# ~/.config/opencode tree. Prints one line per pairing, then a spread
# summary.
#
# Exit status: 0 all CURRENT · 1 any ROTATED or MANUAL · 2 no usable models list.

set -uo pipefail

die() { printf 'ERROR: %s\n' "$*" >&2; exit 2; }

MODELS_FILE="${1:-}"
if [[ -z "$MODELS_FILE" ]]; then
  MODELS_FILE="$(mktemp)" || die "could not create a temp file"
  trap 'rm -f "$MODELS_FILE"' EXIT
  opencode models >"$MODELS_FILE" || die "'opencode models' failed"
fi
[[ -s "$MODELS_FILE" ]] || die "empty models list: $MODELS_FILE"

rotated=0
manual=0
variant_seen=0
spread=()

check() { # agent, location, pairing
  local agent="$1" location="$2" pairing="$3" base status
  [[ "$pairing" == *#* ]] && variant_seen=1
  base="${pairing%%#*}"
  spread+=("$base")
  if grep -qxF "$base" "$MODELS_FILE"; then
    status=CURRENT
  else
    status=ROTATED
    rotated=1
  fi
  printf '%-8s %-14s %-48s %s\n' "$status" "$agent" "$pairing" "$location"
}

scan_agents_dir() {
  local dir="$1" f name raw lineno pairing
  shopt -s nullglob
  for f in "$dir"/*.md; do
    name="$(basename "$f" .md)"
    while IFS= read -r raw; do
      lineno="${raw%%:*}"
      read -r _ pairing <<<"${raw#*:}"
      [[ -n "$pairing" ]] || continue
      check "$name" "$f:$lineno" "$pairing"
    done < <(grep -n '^model:' "$f" 2>/dev/null)
  done
}

scan_json() {
  local f="$1" lineno=0 line pairing in_obj=0
  [[ -f "$f" ]] || return 0
  while IFS= read -r line || [[ -n "$line" ]]; do
    lineno=$((lineno+1))
    if (( in_obj )); then
      [[ "$line" == *'}'* ]] && in_obj=0
      continue
    fi
    if [[ "$line" == *'"model"'*'{'* ]]; then
      printf '%-8s %-14s %-48s %s\n' MANUAL json "expanded object" \
        "$f:$lineno — check providerID/model/variant by hand"
      manual=1
      [[ "$line" == *'}'* ]] || in_obj=1
      continue
    fi
    [[ "$line" == *'"model"'* ]] || continue
    pairing="$(printf '%s\n' "$line" \
      | sed -n 's/.*"model"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
    [[ -n "$pairing" ]] || continue
    check json "$f:$lineno" "$pairing"
  done < "$f"
}

# Project scope first (higher precedence), then global.
scan_json ./opencode.json
scan_json ./opencode.jsonc
scan_json ./.opencode/opencode.json
scan_json ./.opencode/opencode.jsonc
scan_agents_dir ./.opencode/agents
scan_json "$HOME/.config/opencode/opencode.json"
scan_json "$HOME/.config/opencode/opencode.jsonc"
scan_agents_dir "$HOME/.config/opencode/agents"

if (( ${#spread[@]} )); then
  distinct="$(printf '%s\n' "${spread[@]}" | sort -u)"
  n="$(printf '%s\n' "$distinct" | grep -c .)"
  csv="$(printf '%s' "$distinct" | tr '\n' ',' | sed 's/,$//; s/,/, /g')"
  printf '\nspread: %d distinct base model(s) across %d pairing(s): %s\n' \
    "$n" "${#spread[@]}" "$csv"
  if (( n == 1 && ${#spread[@]} > 1 )); then
    printf 'WARNING: every agent shares one base model — the main session and\n'
    printf '         all subagents contend for the same free-tier rate limit.\n'
    printf '         Keep at least two distinct base models.\n'
  fi
else
  printf '\nno pairings found\n'
fi

(( variant_seen )) && printf 'note: #variant suffixes are not listed by `opencode models`; base models are checked only.\n'

if (( rotated || manual )); then exit 1; fi
exit 0
