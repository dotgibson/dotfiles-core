#!/usr/bin/env bash
# scripts/update-tool-assets.sh
# ──────────────────────────────────────────────────────────────────────────────
# Recompute the SHA-256 of every release asset in lib/tool-assets.tsv and lib/home-tools.tsv
# and write it back into the table. Run this AFTER bumping a version there: blib_install_tool_assets
# refuses any download whose hash does not match, so a bump is only complete once its
# checksums are refreshed.
#
# Cross-check before committing. Hashing what the CDN served you only proves the
# download was self-consistent; where upstream publishes a .sha256 sidecar (jnv,
# watchexec), this script fetches it and fails on disagreement.
#
#   scripts/update-tool-assets.sh          # refresh the hashes in place
#   scripts/update-tool-assets.sh --check  # report drift only, write nothing
#   scripts/update-tool-assets.sh --latest # list tools with a newer upstream release
# ──────────────────────────────────────────────────────────────────────────────
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tables=("$here/../lib/tool-assets.tsv" "$here/../lib/home-tools.tsv")

CHECK=0 LATEST=0
for a in "$@"; do case "$a" in
  --check) CHECK=1 ;;
  --latest) LATEST=1 ;;
  -h | --help) sed -n '2,16p' "$0"; exit 0 ;;
  *) echo "unknown flag: $a" >&2; exit 2 ;;
esac; done

sha_of() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1
  else shasum -a 256 "$1" | cut -d' ' -f1; fi
}

# The newest release tag, read from GitHub's redirect rather than the API (no token).
latest_tag() {
  curl -sL -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest/download/__probe__" 2>/dev/null |
    sed -n 's#.*/download/\([^/]*\)/.*#\1#p'
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
rc=0 seen=" "
for table in "${tables[@]}"; do
[[ -r "$table" ]] || { echo "error: $table not found" >&2; exit 1; }
out="$tmp/table" changed=0
: >"$out"
while IFS= read -r line; do
  case "$line" in '' | '#'*) printf '%s\n' "$line" >>"$out"; continue ;; esac
  IFS=$'\t' read -r name ver arch libc bins sha url min <<<"$line"
  if ((LATEST)); then
    if [[ "$seen" != *" $name "* ]]; then
      seen="$seen$name "
      repo="$(printf '%s' "$url" | sed -n 's#https://github.com/\([^/]*/[^/]*\)/.*#\1#p')"
      up="$(latest_tag "$repo")"; up="${up#v}" up="${up#jq-}"
      [[ -n "$up" && "$up" != "$ver" ]] && printf '  %-10s pinned %-10s upstream %s\n' "$name" "$ver" "$up"
    fi
    continue
  fi
  u="${url//\{V\}/$ver}"
  if ! curl -fsSL --retry 3 --retry-delay 2 -o "$tmp/asset" "$u"; then
    echo "! $name $arch: download failed — $u" >&2
    printf '%s\n' "$line" >>"$out"; rc=1; continue
  fi
  got="$(sha_of "$tmp/asset")"
  side="$(curl -fsSL "$u.sha256" 2>/dev/null | grep -oE '[0-9a-f]{64}' | head -n 1 || true)"
  if [[ -n "$side" && "$side" != "$got" ]]; then
    echo "! $name $arch: UPSTREAM SIDECAR DISAGREES (sidecar $side, download $got)" >&2
    printf '%s\n' "$line" >>"$out"; rc=1; continue
  fi
  if [[ "$got" == "$sha" ]]; then
    printf '  %-10s %-8s unchanged%s\n' "$name" "$arch" "${side:+ (matches upstream sidecar)}"
  else
    changed=1
    if ((CHECK)); then echo "! $name $arch: DRIFT — pinned $sha, actual $got" >&2; rc=1
    else printf '  %-10s %-8s %s -> %s\n' "$name" "$arch" "${sha:-none}" "$got"; fi
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s%s\n' "$name" "$ver" "$arch" "$libc" "$bins" "$got" "$url" "${min:+$'\t'$min}" >>"$out"
done <"$table"
((LATEST == 0 && CHECK == 0 && changed)) && cp "$out" "$table" && echo "review: git diff -- lib/${table##*/}"
done

((LATEST)) && exit 0
if ((CHECK)); then ((rc == 0)) && echo "all tool-asset pins match"; exit "$rc"; fi
exit "$rc"
