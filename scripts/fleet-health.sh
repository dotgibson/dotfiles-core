#!/usr/bin/env bash
# scripts/fleet-health.sh
# ──────────────────────────────────────────────────────────────────────────────
# FLEET HEALTH — one live table answering "is anything in the fleet on fire?"
#
# For every fleet repo (scripts/os-repos.txt, plus Core, Windows, and the three repos
# outside the layers: htpx, dotfiles-nvim, dotfiles-web) it reads, straight from GitHub:
#   • the repo's own latest release tag
#   • the Core version it vendors (core.lock core_version) vs Core's latest release
#   • CI on the head of main — every check run on that commit folded into one verdict
#     (any red run = failing, anything queued/running = pending)
#   • open PRs, open issues, and stale issues (open, untouched for --stale-days)
#
# The terminal twin of dotfiles-web's /status board, which reads the same signals the
# same way (src/lib/fleet-status.ts) at build time. Unlike fleet-drift.sh it needs no
# cloned fleet: everything comes from the API, so it runs from any checkout in seconds.
# A REPORTER: it changes nothing, and a signal GitHub doesn't answer prints `?`.
#
# Usage:  ./scripts/fleet-health.sh [--stale-days N] [--color auto|always|never]
#         make fleet-health
# Needs:  gh (authenticated) — anonymous API limits are too low for ~60 calls.
# Exit:   0 = no repo failing CI and none behind Core · 1 = at least one is
#         2 = usage error / gh missing
# ──────────────────────────────────────────────────────────────────────────────
set -uo pipefail

HERE="$(cd "${BASH_SOURCE[0]%/*}/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$HERE/scripts/lib/common.sh"
OWNER="${GITHUB_REPOSITORY_OWNER:-dotgibson}"
STALE_DAYS=30

while [ $# -gt 0 ]; do
  case "$1" in
    --stale-days)
      STALE_DAYS="${2:-}"
      shift 2 || true
      ;;
    --color)
      CORE_COLOR="${2:-auto}"
      shift 2 || true
      _core_palette
      ;;
    -h | --help)
      sed -n '2,25p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "fleet-health: unknown argument: $1" >&2
      exit 2
      ;;
  esac
done
[[ "$STALE_DAYS" =~ ^[0-9]+$ ]] || {
  echo "fleet-health: --stale-days needs a whole number" >&2
  exit 2
}
have gh || {
  echo "fleet-health: needs the GitHub CLI (gh) — https://cli.github.com" >&2
  exit 2
}
load_os_repos || {
  echo "fleet-health: $CORE_OS_REPOS_ERR" >&2
  exit 2
}

# <repo> <kind>: core | vendor (carries core.lock) | other
REPOS=("dotfiles-core core")
for r in "${CORE_OS_REPOS[@]}"; do REPOS+=("$r vendor"); done
REPOS+=("dotfiles-Windows other" "htpx other" "dotfiles-nvim other" "dotfiles-web other")

# gh api copies an HTTP error BODY to stdout, so trust the output only on exit 0.
_api() {
  local out
  out=$(gh api "$@" 2>/dev/null) || return 1
  printf '%s' "$out"
}

CUTOFF=$(($(date +%s) - STALE_DAYS * 86400))
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

core_latest=$(_api "repos/$OWNER/dotfiles-core/releases/latest" --jq .tag_name) || core_latest=""

# One repo → one tab-separated line in $TMP/<repo>: release core ci prs issues stale
_probe() {
  local repo="$1" kind="$2" release core ci counts
  release=$(_api "repos/$OWNER/$repo/releases/latest" --jq .tag_name) || release="-"
  core="-"
  if [ "$kind" = vendor ]; then
    core=$(_api "repos/$OWNER/$repo/contents/core.lock" -H 'Accept: application/vnd.github.raw' |
      sed -n 's/^[[:space:]]*core_version[[:space:]]*=[[:space:]]*//p' | head -n1)
    [ -n "$core" ] || core="?"
  elif [ "$kind" = core ]; then
    core="reference"
  fi
  # shellcheck disable=SC2016 # jq's own $vars, not the shell's
  ci=$(_api "repos/$OWNER/$repo/commits/main/check-runs?per_page=100" --jq '
    .check_runs as $r
    | if ($r | length) == 0 then "none"
      elif any($r[]; .conclusion as $c
             | ["failure","timed_out","startup_failure","action_required"] | index($c)) then "failing"
      elif any($r[]; .status != "completed") then "pending"
      else "passing" end') || ci="?"
  # The issues endpoint lists PRs too; one page of 100 covers the fleet (a full page → "+").
  counts=$(_api "repos/$OWNER/$repo/issues?state=open&per_page=100" --jq "
    (if length >= 100 then \"+\" else \"\" end) as \$cap
    | [ (map(select(.pull_request)) | length | tostring + \$cap),
        (map(select(.pull_request | not)) | length | tostring + \$cap),
        (map(select((.pull_request | not) and (.updated_at | fromdateiso8601) < $CUTOFF))
         | length | tostring + \$cap) ] | @tsv") || counts=$'?\t?\t?'
  printf '%s\t%s\t%s\t%s\n' "$release" "$core" "$ci" "$counts" >"$TMP/$repo"
}

for entry in "${REPOS[@]}"; do
  read -r repo kind <<<"$entry"
  _probe "$repo" "$kind" &
done
wait

# Bare X.Y.Z, so v7.18.1 / 7.18.1 / v7.18.1-2-gabc compare equal.
_base() { printf '%s' "${1#v}" | grep -oE '^[0-9]+\.[0-9]+\.[0-9]+' || true; }
cb=$(_base "$core_latest")

printf '%sFleet health%s · Core %s · stale = no update in %sd\n\n' \
  "$UX_ACCENT" "$c_rst" "${core_latest:-?}" "$STALE_DAYS"
fmt='%-18s %-10s %-10s %-8s %-9s %5s %6s %6s\n'
# shellcheck disable=SC2059 # fmt is ours, not data
printf "$fmt" REPO RELEASE CORE DRIFT CI PRS ISSUES STALE
bad=0 n_fail=0 n_behind=0 t_prs=0 t_stale=0
for entry in "${REPOS[@]}"; do
  read -r repo kind <<<"$entry"
  IFS=$'\t' read -r release core ci prs issues stale <"$TMP/$repo"
  drift="-"
  if [ "$kind" = vendor ]; then
    vb=$(_base "$core")
    if [ -z "$vb" ] || [ -z "$cb" ]; then drift="?"
    elif [ "$vb" = "$cb" ]; then drift="current"
    else drift="behind" n_behind=$((n_behind + 1)) bad=1
    fi
  fi
  [ "$ci" = failing ] && n_fail=$((n_fail + 1)) bad=1
  [[ "${prs%+}" =~ ^[0-9]+$ ]] && t_prs=$((t_prs + ${prs%+}))
  [[ "${stale%+}" =~ ^[0-9]+$ ]] && t_stale=$((t_stale + ${stale%+}))
  # Colour after padding, so escapes never skew the columns. Cells stay ASCII ("-", not
  # an em dash): printf pads by bytes, and a multibyte dash shifts every column after it.
  case "$drift" in current) dc=$c_grn ;; behind) dc=$c_yel ;; *) dc="" ;; esac
  case "$ci" in passing) cc=$c_grn ;; failing) cc=$c_red ;; pending) cc=$c_yel ;; *) cc="" ;; esac
  sc=""
  [[ "${stale%+}" =~ ^[1-9][0-9]*$ ]] && sc=$c_yel
  printf '%-18s %-10s %-10s %s%-8s%s %s%-9s%s %5s %6s %s%6s%s\n' \
    "$repo" "$release" "$core" "$dc" "$drift" "$c_rst" "$cc" "$ci" "$c_rst" \
    "$prs" "$issues" "$sc" "$stale" "$c_rst"
done

printf '\n%s failing CI · %s behind Core · %s open PRs · %s stale issues\n' \
  "$n_fail" "$n_behind" "$t_prs" "$t_stale"
exit "$bad"
