# scripts/test/38-tool-assets.sh
# blib_install_tool_assets — pinned, SHA-256-checked downloads for the Core tools a distro
# does not package (lib/tool-assets.tsv)
#
# A SOURCED FRAGMENT of scripts/test-core.sh — not a standalone script. It runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh. See the
# header of scripts/test-core.sh for the contract.
#
# Offline on purpose: the installer is driven against a file:// fixture table, so the
# suite proves the verify-before-install contract without the network. The shipped
# table is checked for SHAPE only; scripts/update-tool-assets.sh --check proves its hashes.

# The bash -c bodies are single-quoted on purpose (expanded by the child). SC2016 is a
# false positive file-wide, as in the other fragments.
# shellcheck disable=SC2016

hdr "tool-assets table shape (lib/tool-assets.tsv)"
_ta_bad="$(awk -F'\t' '
  /^#/ || NF == 0 { next }
  NF != 7                                  { print NR": expected 7 tab-separated fields, got "NF; next }
  $3 !~ /^(x86_64|aarch64)$/               { print NR": arch "$3 }
  $4 !~ /^(any|gnu)$/                      { print NR": libc "$4 }
  $6 !~ /^[0-9a-f]{64}$/                   { print NR": sha256 is not 64 hex" }
  $7 !~ /^https:\/\/github\.com\//         { print NR": url is not a github.com release asset" }
  { key = $1 "|" $3; if (key in seen) print NR": duplicate row for "$1" "$3; seen[key] = 1 }
' "$HERE/lib/tool-assets.tsv")"
if [[ -z "$_ta_bad" ]]; then
  pass "every row has 7 fields, a known arch and libc, a 64-hex sha256 and a github.com url"
else
  fail "lib/tool-assets.tsv rows are malformed: $_ta_bad"
fi

hdr "blib_install_tool_assets (file:// fixture)"
if ! have curl || ! have tar; then
  skip "blib_install_tool_assets: needs curl and tar"
else
  _ta="$(mktemp -d "$SANDBOX/toolassets.XXXXXX")"
  mkdir -p "$_ta/pkg/blibfake-1.0" "$_ta/home"
  printf '#!/bin/sh\necho blibfake-ok\n' >"$_ta/pkg/blibfake-1.0/blibfake"
  tar -czf "$_ta/blibfake.tar.gz" -C "$_ta/pkg" blibfake-1.0
  _ta_sha="$(sha256sum "$_ta/blibfake.tar.gz" 2>/dev/null | cut -d' ' -f1)"
  [[ -n "$_ta_sha" ]] || _ta_sha="$(shasum -a 256 "$_ta/blibfake.tar.gz" | cut -d' ' -f1)"
  _ta_arch="$(uname -m)"; [[ "$_ta_arch" == arm64 ]] && _ta_arch=aarch64
  printf '# fixture\nblibfake\t1.0\t%s\tany\tblibfake\t%s\tfile://%s/blibfake.tar.gz\n' \
    "$_ta_arch" "$_ta_sha" "$_ta" >"$_ta/good.tsv"
  printf 'blibfake\t1.0\t%s\tany\tblibfake\t%s\tfile://%s/blibfake.tar.gz\n' \
    "$_ta_arch" "$(printf '0%.0s' $(seq 64))" "$_ta" >"$_ta/bad.tsv"

  # Fresh bash -c per run: the lib's re-entry guard would make a re-source a no-op.
  _ta_run() { # <home> <table> [env…] -- prints output, then "--", then the failure count
    local home="$1" table="$2"; shift 2
    env HOME="$home" BLIB_TOOL_ASSETS="$table" PATH="/usr/bin:/bin" "$@" bash -c '
      set -u
      . "'"$HERE/lib/bootstrap-lib.sh"'"
      blib_install_tool_assets
      printf -- "--\n%s\n" "$(blib_failed_count)"
    ' 2>&1
  }

  if [[ "$(uname -s)" != Linux ]]; then
    skip "blib_install_tool_assets: Linux-only helper"
  else
    _ta_out="$(_ta_run "$_ta/home" "$_ta/good.tsv")"
    if [[ -x "$_ta/home/.local/bin/blibfake" ]] && [[ "$("$_ta/home/.local/bin/blibfake")" == blibfake-ok ]]; then
      pass "a verified asset is unpacked and its binary installed to ~/.local/bin, executable"
    else
      fail "verified asset not installed (output: $_ta_out)"
    fi
    _ta_out="$(_ta_run "$_ta/home" "$_ta/good.tsv")"
    case "$_ta_out" in
    *"already present"*) pass "a second run sees the installed binary and skips it" ;;
    *) fail "second run did not skip the present tool (output: $_ta_out)" ;;
    esac

    _ta_h2="$(mktemp -d "$SANDBOX/toolassets-bad.XXXXXX")"
    _ta_out="$(_ta_run "$_ta_h2" "$_ta/bad.tsv")"
    if [[ ! -e "$_ta_h2/.local/bin/blibfake" && "$_ta_out" == *"SHA-256 mismatch"* && "${_ta_out##*$'--\n'}" == 1 ]]; then
      pass "a checksum mismatch installs nothing and is recorded as a failure"
    else
      fail "checksum mismatch was not refused cleanly (output: $_ta_out)"
    fi

    _ta_h3="$(mktemp -d "$SANDBOX/toolassets-dry.XXXXXX")"
    _ta_out="$(_ta_run "$_ta_h3" "$_ta/good.tsv" BLIB_DRY=1)"
    if [[ ! -e "$_ta_h3/.local/bin/blibfake" && "$_ta_out" == *"(dry run) would install blibfake"* ]]; then
      pass "BLIB_DRY=1 prints the plan and installs nothing"
    else
      fail "dry run installed or did not announce (output: $_ta_out)"
    fi

    _ta_h4="$(mktemp -d "$SANDBOX/toolassets-off.XXXXXX")"
    _ta_out="$(_ta_run "$_ta_h4" "$_ta/good.tsv" DOTFILES_TOOL_ASSETS=0)"
    if [[ ! -e "$_ta_h4/.local/bin/blibfake" ]]; then
      pass "DOTFILES_TOOL_ASSETS=0 skips the installer entirely"
    else
      fail "DOTFILES_TOOL_ASSETS=0 still installed (output: $_ta_out)"
    fi
  fi
fi
