# scripts/test/74-zsh-helpers.sh
# completion drift, git.zsh, update.zsh, op.zsh
#
# A SOURCED FRAGMENT of scripts/test-core.sh — not a standalone script. It runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh. See the
# header of scripts/test-core.sh for the contract.

# Fragments embed zsh code as single-quoted literals on purpose: the `$…` inside them
# must be expanded by the zsh CHILD, not by this bash parent. SC2016 is therefore a
# false positive file-wide, exactly as it is in the dispatcher.
# shellcheck disable=SC2016

hdr "completion ↔ source flag drift (serve, up, core-whatsnew, core-status)"
_flag_drift() { # _flag_drift <verb> <completion-file> <source-file>
  local verb="$1" comp="$2" src="$3" f flags miss=0
  flags="$(sed 's/^[[:space:]]*#.*//' "$comp" | grep -oE -- '--[a-z][a-z-]+' | sort -u)"
  for f in $flags; do
    grep -q -- "$f" "$src" || {
      fail "completion '$verb' advertises $f, absent from $src (drift)"
      miss=1
    }
  done
  ((miss)) || pass "completion '$verb' flags all still present in its source"
}
_flag_drift serve "$HERE/zsh/completions/_serve" "$HERE/zsh/30-functions.zsh"
_flag_drift up "$HERE/zsh/completions/_up" "$HERE/zsh/60-update.zsh"
_flag_drift core-whatsnew "$HERE/zsh/completions/_core-whatsnew" "$HERE/zsh/30-functions.zsh"
_flag_drift core-status "$HERE/zsh/completions/_core-status" "$HERE/zsh/30-functions.zsh"

# ── completion ↔ dispatcher subcommand mirror (#684) ─────────────────────────────
# _core hand-copies $_CORE_SUBCMDS and $_CORE_MAINT_SUBCMDS into `'verb:desc'` describe
# arrays, and NOTHING checked the copy — a verb added to the dispatcher without its line
# simply never completed, across nine repos. Extract the keys of each array from the
# completion file and compare them, sorted, to the dispatcher's own list.
_subs_mirror() { # _subs_mirror <describe-array-in-_core> <zsh-array-name>
  local want got
  want="$(zsh -fc "source '$UI' || exit 1; source '$FN' || exit 1; print -r -- \${(o)$2}")"
  got="$(sed -n "/local -a $1=(/,/^ *)/p" "$HERE/zsh/completions/_core" |
    grep -oE "^ *'[a-z-]+:" | tr -d " ':" | LC_ALL=C sort | tr '\n' ' ')"
  got="${got% }"
  if [[ -n "$want" && "$want" == "$got" ]]; then
    pass "_core's $1 mirrors \$$2"
  else
    fail "_core's $1 drifted from \$$2 (dispatcher: '$want'; completion: '$got')"
  fi
}
_subs_mirror subs _CORE_SUBCMDS
_subs_mirror maint_subs _CORE_MAINT_SUBCMDS

# ── git helper unit tests (git.zsh) ───────────────────────────────────────────
# git.zsh's trunk/branch resolution (git_main_branch's 6-way ref search, git_current_branch's
# detached-HEAD fallback) is real logic that branch-aware aliases (gcom/grbm/gpu) ride on and
# that fans out to fifteen repos — yet it was the ONE shell module with no behavioral coverage (only
# `zsh -n`). Drive each helper against throwaway repos, hermetic: HOME → sandbox and git config
# pinned to /dev/null so the host's init.defaultBranch can't skew the result. Skips without git.
hdr "git helper unit tests (git.zsh)"
if ! have git; then
  skip "git helpers (git not installed)"
else
  GITZSH="$HERE/zsh/25-git.zsh"
  gcheck() { # gcheck <label> <zsh-body that must exit 0>
    local out
    if out="$(HOME="$SANDBOX" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null \
      GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@e GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@e \
      zsh -fc "source '$GITZSH' || exit 1; $2" 2>&1)"; then
      pass "$1"
    else
      fail "$1"
      [[ -n "$out" ]] && printf '%s\n' "$out" | sed 's/^/    /' >&2
    fi
  }
  gcheck "git_current_branch reads the checked-out branch" \
    'd=$(mktemp -d); cd "$d"; git -c init.defaultBranch=main init -q .; [[ $(git_current_branch) == main ]]'
  gcheck "git_current_branch falls back to a short SHA on detached HEAD" \
    'd=$(mktemp -d); cd "$d"; git -c init.defaultBranch=main init -q .; git commit -q --allow-empty -m x; git checkout -q --detach HEAD; [[ -n $(git_current_branch) ]]'
  gcheck "git_current_branch is empty outside a repo" \
    'd=$(mktemp -d); cd "$d"; [[ -z $(git_current_branch) ]]'
  gcheck "git_main_branch resolves main when present" \
    'd=$(mktemp -d); cd "$d"; git -c init.defaultBranch=main init -q .; git commit -q --allow-empty -m x; [[ $(git_main_branch) == main ]]'
  gcheck "git_main_branch resolves master when that is the trunk" \
    'd=$(mktemp -d); cd "$d"; git -c init.defaultBranch=master init -q .; git commit -q --allow-empty -m x; [[ $(git_main_branch) == master ]]'
  gcheck "git_main_branch defaults to master when no known trunk exists" \
    'd=$(mktemp -d); cd "$d"; git -c init.defaultBranch=main init -q .; git commit -q --allow-empty -m x; git branch -m weirdtrunk; [[ $(git_main_branch) == master ]]'
  gcheck "git_main_branch ignores a dangling origin/HEAD (stale after a remote rename)" \
    'd=$(mktemp -d); cd "$d"; git -c init.defaultBranch=master init -q .; git commit -q --allow-empty -m x; git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main; [[ $(git_main_branch) == master ]]'
fi

hdr "core whatsnew version-bump nudge (60-update.zsh)"
# ── the version-bump nudge (zsh/60-update.zsh) ────────────────────────────────
# Band 60, and it calls band-30 helpers — so these source ui + functions + update, the
# loader's real order. `up`'s module early-returns on a non-interactive shell, hence ucheck
# (zsh -fic) rather than check. CORE_WHATSNEW_NUDGE=0 suppresses the module's OWN call site
# so each body drives the function itself, one "shell start" at a time.
_wsn="$SANDBOX/whatsnew-nudge"
mkdir -p "$_wsn"
printf '5.5.0\n' >"$_wsn/core.version"
_wsn_src="source '$UI'; source '$FN'; source '$UPD'; _CORE_VERSION_FILE='$_wsn/core.version'; _CORE_WHATSNEW_STATE='$_wsn/whatsnew';"

# A fresh box has no state and no honest "from" version — _core_welcome greets it instead.
# The suppression is STRUCTURAL (no `announced` key ⇒ seed and stay silent), not a matter of
# print order, so a later refactor cannot reintroduce a spurious "Core moved" on install.
ucheck "the bump nudge seeds silently on a box with no state (a fresh install gets the welcome, not this)" \
  "$_wsn_src rm -f '$_wsn/whatsnew'
   out=\$(_core_whatsnew_nudge 2>&1); [[ -z \$out ]] && [[ \$(<'$_wsn/whatsnew') == *'announced=5.5.0'* ]]" \
  NO_COLOR=1 UPDATE_CHECK_ENABLED=0 CORE_WELCOME=0 CORE_WHATSNEW_NUDGE=0

ucheck "the bump nudge fires ONCE on a version bump, then stays quiet" \
  "$_wsn_src printf 'seen=5.5.0\\nannounced=5.5.0\\n' >| '$_wsn/whatsnew'
   print -r -- '5.6.0' >| '$_wsn/core.version'
   first=\$(_core_whatsnew_nudge 2>&1); second=\$(_core_whatsnew_nudge 2>&1)
   [[ \$first == *'Core moved 5.5.0'*'5.6.0'* && \$first == *'core whatsnew'* && -z \$second ]]" \
  NO_COLOR=1 UPDATE_CHECK_ENABLED=0 CORE_WELCOME=0 CORE_WHATSNEW_NUDGE=0

# `seen` is carried through announcements UNCHANGED, so a host that ignored two bumps is told
# the REAL span. Collapsing the two keys would understate it as "5.6.0 → 5.7.0".
ucheck "the bump nudge names the last-READ version, not the last-announced one (multi-hop)" \
  "$_wsn_src printf 'seen=5.5.0\\nannounced=5.6.0\\n' >| '$_wsn/whatsnew'
   print -r -- '5.7.0' >| '$_wsn/core.version'
   out=\$(_core_whatsnew_nudge 2>&1); [[ \$out == *'Core moved 5.5.0'*'5.7.0'* ]]" \
  NO_COLOR=1 UPDATE_CHECK_ENABLED=0 CORE_WELCOME=0 CORE_WHATSNEW_NUDGE=0

# THE never-nag-forever CONTRACT (_core_welcome's rule). A state file it cannot write means
# it cannot remember having spoken — so it must not speak, and must not leak the shell's own
# "permission denied" from the failed redirection either. Both would recur on EVERY shell.
if [[ "$(id -u)" == 0 ]]; then
  skip "the bump nudge stays silent when the state cannot be written (running as root — file modes do not apply)"
else
  printf 'seen=5.5.0\nannounced=5.5.0\n' >"$_wsn/whatsnew"
  printf '5.9.0\n' >"$_wsn/core.version"
  chmod 444 "$_wsn/whatsnew"
  ucheck "the bump nudge stays SILENT (stdout and stderr) when the state file cannot be written" \
    "$_wsn_src a=\$(_core_whatsnew_nudge 2>&1); b=\$(_core_whatsnew_nudge 2>&1); [[ -z \$a && -z \$b ]]" \
    NO_COLOR=1 UPDATE_CHECK_ENABLED=0 CORE_WELCOME=0 CORE_WHATSNEW_NUDGE=0
  chmod 644 "$_wsn/whatsnew"
fi

hdr "relink stamp: reader, core-doctor row, shell-start nudge (#1154)"
# ── the host's relink stamp (30-functions.zsh + 60-update.zsh) ───────────────
# bootstrap-lib.sh writes the stamp (36/37 pin that half); these pin the READ half: every
# token _core_relink_state can return, the doctor's row and JSON key, and a nudge that
# speaks on `pending` and nowhere else — a bare box, a pre-stamp box, a stamp from another
# checkout and Core itself (no core.lock) must all stay quiet.
_rl="$SANDBOX/relink"
mkdir -p "$_rl/repo"
_rl_a=3ab9c385e4a6b411556cf3ed2efeeb71b038b536
_rl_b=4bb9c385e4a6b411556cf3ed2efeeb71b038b536
_rl_lock() { printf 'core_sha=%s\ncore_tag=%s\n' "$1" "$2" >"$_rl/repo/core.lock"; }
_rl_stamp() { # _rl_stamp <sha> <tag> [dotfiles]
  printf '# header\ncore_sha=%s\ncore_tag=%s\nmode=links-only\nlinked_at=2026-09-24T00:00:00Z\ndotfiles=%s\n' \
    "$1" "$2" "${3:-$_rl/repo}" >"$_rl/bootstrap.lock"
}
_rl_src="source '$UI'; source '$FN'; source '$UPD'; _CORE_LOCK_FILE='$_rl/repo/core.lock'; _CORE_RELINK_STAMP='$_rl/bootstrap.lock';"
_rl_env=(NO_COLOR=1 UPDATE_CHECK_ENABLED=0 CORE_WELCOME=0 CORE_WHATSNEW_NUDGE=0 CORE_RELINK_NUDGE=0)

_rl_lock "$_rl_a" v7.12.0
_rl_stamp "$_rl_a" v7.12.0
ucheck "relink: a stamp matching core.lock reads current, and the nudge is silent" \
  "$_rl_src _core_relink_state; [[ \$REPLY2 == current && \$REPLY == *'v7.12.0'* ]] && [[ -z \$(_core_relink_nudge 2>&1) ]]" \
  "${_rl_env[@]}"

_rl_lock "$_rl_b" v7.13.0
# The fix names THIS checkout's bootstrap, tilde-shortened (ucheck's HOME is $SANDBOX), not a
# bare ./bootstrap.sh an operator with an OS and a role checkout could run in the wrong one (#1211).
ucheck "relink: a stamp behind core.lock reads pending and names both versions and this checkout's fix" \
  "$_rl_src _core_relink_state; [[ \$REPLY2 == pending && \$REPLY == *'v7.12.0'*'v7.13.0'*'run ~/relink/repo/bootstrap.sh --links-only' ]]" \
  "${_rl_env[@]}"
mkdir -p "$_rl/my dots"
printf 'core_sha=%s\ncore_tag=v7.13.0\n' "$_rl_b" >"$_rl/my dots/core.lock"
_rl_stamp "$_rl_a" v7.12.0 "$_rl/my dots"
ucheck "relink: a checkout path with a space is quoted, so the fix stays pasteable" \
  "$_rl_src _CORE_LOCK_FILE='$_rl/my dots/core.lock'; _core_relink_state; [[ \$REPLY2 == pending && \$REPLY == *\"run '$_rl/my dots'/bootstrap.sh --links-only\" ]]" \
  "${_rl_env[@]}"
_rl_stamp "$_rl_a" v7.12.0
# Not just whitespace: a `$` or `;` mis-parses bare too, so the test is "would (q-) quote it".
mkdir -p "$_rl/a\$b;c"
printf 'core_sha=%s\ncore_tag=v7.13.0\n' "$_rl_b" >"$_rl/a\$b;c/core.lock"
_rl_stamp "$_rl_a" v7.12.0 "$_rl/a\$b;c"
ucheck "relink: a checkout path with \$ or ; is quoted too, not only one with a space" \
  "$_rl_src p='$_rl/a\$b;c'; _CORE_LOCK_FILE=\$p/core.lock; _core_relink_state
   [[ \$REPLY2 == pending && \$REPLY == *\"run \${(q-)p}/bootstrap.sh --links-only\" && \$REPLY == *\"run '\"* ]]" \
  "${_rl_env[@]}"
_rl_stamp "$_rl_a" v7.12.0
ucheck "relink: the nudge fires on pending" \
  "$_rl_src out=\$(_core_relink_nudge 2>&1); [[ \$out == *'relink pending'*'v7.13.0'* ]]" \
  "${_rl_env[@]}"
ucheck "relink: core-doctor renders the pending row and --json carries .relink" \
  "$_rl_src r=\$(_core_doctor_render 2>&1); j=\$(_core_doctor_json 2>&1)
   [[ \$r == *\$'\\nrelink\\n'*'repo vendors v7.13.0'* && \$j == *'\"relink\":{\"status\":\"pending\"'*'\"mode\":\"links-only\"'* ]]" \
  "${_rl_env[@]}"

_rl_lock "$_rl_b" v7.12.0
ucheck "relink: same tag, different sha names the shas rather than 'v7.12.0 — vendors v7.12.0'" \
  "$_rl_src _core_relink_state; [[ \$REPLY2 == pending && \$REPLY == *'3ab9c385e4a6'*'4bb9c385e4a6'* ]]" \
  "${_rl_env[@]}"

rm -f "$_rl/bootstrap.lock"
# The doctor names the remedy and NOT the old `${#_CORE_CAP}` "live check": that proves one
# contract is live, not that this box relinked, so a pass read as "you're fine" (#1204).
ucheck "relink: no stamp reads unknown (never red), the doctor names --links-only and no false live check, the nudge is silent" \
  "$_rl_src _core_relink_state; [[ \$REPLY2 == unknown ]] && _r=\$(_core_doctor_render 2>&1) && [[ \$_r == *'--links-only'* && \$_r != *'CORE_CAP_LOUD'* ]] && [[ -z \$(_core_relink_nudge 2>&1) ]]" \
  "${_rl_env[@]}"

_rl_stamp 'not-a-sha$(touch pwned)' v7.12.0
ucheck "relink: a malformed stamp reads unknown and is never evaluated" \
  "$_rl_src cd '$_rl'; _core_relink_state; [[ \$REPLY2 == unknown && ! -e pwned ]] && [[ -z \$(_core_relink_nudge 2>&1) ]]" \
  "${_rl_env[@]}"

_rl_stamp "$_rl_a" v7.11.0 /somewhere/else
# `other` names BOTH remedies — which checkout should own Core is #1211's open question (#1218).
ucheck "relink: a stamp from another checkout reads other, names both fixes, and the nudge is silent" \
  "$_rl_src _core_relink_state; [[ \$REPLY2 == other && \$REPLY == *'(/somewhere/else)'*'run ~/relink/repo/bootstrap.sh --links-only'*'/somewhere/else/bootstrap.sh --links-only'* ]] && [[ -z \$(_core_relink_nudge 2>&1) ]]" \
  "${_rl_env[@]}"

rm -f "$_rl/repo/core.lock"
_rl_stamp "$_rl_a" v7.11.0
ucheck "relink: no core.lock (Core itself) reads na — no doctor row, no nudge" \
  "$_rl_src _core_relink_state; [[ \$REPLY2 == na ]] && [[ \$(_core_doctor_render 2>&1) != *\$'\\nrelink\\n'* ]] && [[ -z \$(_core_relink_nudge 2>&1) ]]" \
  "${_rl_env[@]}"
unset -f _rl_lock _rl_stamp

# ── update.zsh per-manager count/list parse ──────────────────────────────────
# _pkgup_count/_pkgup_list run ONE parse path — the declared count verb, filtered by
# PKG_PENDING_MATCH, field PKG_PENDING_FIELD, split on PKG_PENDING_FS — and what differs
# per archive is those three declared values. A regex that miscounts a header or a blank
# row would ship silently to that one distro's repo, so pin each archive: isolate PATH to
# a lone manager stub (+ the coreutils the pipeline forks), seed THE DECLARATION THAT REPO
# ACTUALLY SHIPS, feed canned output, and assert the parsed count/names.
#
# THE DECLARATION IS NOW THE ONLY INPUT (#763). These cases used to run with no
# declaration at all, against Core's built-in `_CORE_CAP_FALLBACK` row for whichever
# manager the stub PATH resolved to. That table is gone — an undeclared box has no count
# verb and reports -1 — so each case seeds the KEY=value lines its OS repo declares. That
# is the stronger test anyway: it pins the values a real box runs, not a copy of them that
# lived in Core.
hdr "update.zsh per-manager parse (apk / xbps / dnf / zypper / pacman / brew / emerge)"
CAPD_PARSE="$SANDBOX/capparse"
rm -rf "$CAPD_PARSE"
mkdir -p "$CAPD_PARSE"
_mgr_stub() { # _mgr_stub <mgr> <sh-body>
  rm -rf "$PMBIN"
  mkdir -p "$PMBIN"
  printf '#!/bin/sh\n%s\n' "$2" >"$PMBIN/$1"
  chmod +x "$PMBIN/$1"
  local t
  for t in grep awk sort cut sed; do
    [[ -e "$PMBIN/$t" ]] || ln -s "$(command -v "$t")" "$PMBIN/$t" 2>/dev/null
  done
}
_parsecheck() { # _parsecheck <label> <decl> <zsh-body>
  printf '%s\n' "$2" >"$CAPD_PARSE/os.capabilities"
  ucheck "$1" "source '$CAPZ'; source '$UPD'; $3" \
    PATH="$PMBIN" UPDATE_CHECK_ENABLED=0 CORE_WELCOME=0 \
    CORE_CAPABILITIES_FILE="$CAPD_PARSE/os.capabilities"
}
# An UNDECLARED box is the new baseline case, and it is the one deleting the fallbacks
# changed: no count verb resolves, so the count is the -1 SENTINEL ("could not answer")
# and the shell-start nudge stays silent. Not 0 — that reads as "checked, nothing
# pending", which is a different and false claim.
_mgr_stub apt-get 'case "$*" in *"-s upgrade"*) printf "Inst bash [5.1]\n" ;; esac'
ucheck "update: an undeclared box reports -1 (no count verb), never a guessed row" \
  "source '$UPD'; [[ \$(_pkgup_count) == -1 ]]" \
  PATH="$PMBIN" UPDATE_CHECK_ENABLED=0 CORE_WELCOME=0 \
  CORE_CAPABILITIES_FILE="$SANDBOX/does-not-exist.capabilities"
# alpine: one name per line, so MATCH/FIELD/FS all default.
_mgr_stub apk 'case "$*" in *"list -u"*) printf "a-1.0 ...\nb-2.0 ...\nc-3.0 ...\n" ;; esac'
_parsecheck "update: _pkgup_count parses apk (3 upgradable)" \
  'PKG_COUNT_PENDING=apk list -u' \
  '[[ $(_pkgup_count) == 3 ]]'
_parsecheck "update: _pkgup_list parses apk package names" \
  'PKG_COUNT_PENDING=apk list -u' \
  'out=$(_pkgup_list); [[ $out == *a-1.0* && $out == *c-3.0* ]]'
# void: `xbps-install -Mnu` prints `name-version_rev action arch repo sizes`, one per line.
_mgr_stub xbps-install 'case "$*" in "-Mnu") printf "a-1.0_1 update x86_64 https://r/current 1 1\nb-2.0_3 install x86_64 https://r/current 1 1\n" ;; esac'
_parsecheck "update: _pkgup_count parses xbps-install (2 pending)" \
  'PKG_COUNT_PENDING=xbps-install -Mnu' \
  '[[ $(_pkgup_mgr) == xbps && $(_pkgup_count) == 2 ]]'
_parsecheck "update: _pkgup_list parses xbps package names" \
  'PKG_COUNT_PENDING=xbps-install -Mnu' \
  'out=$(_pkgup_list); [[ $out == *a-1.0_1* && $out == *b-2.0_3* ]]'
# fedora: PKG_PENDING_MATCH keeps the leading-alnum rows and drops dnf's blank lines.
_mgr_stub dnf 'case "$*" in *check-update*) printf "\n\nbash.x86_64    5.1-2    baseos\nvim.x86_64    9.0-1    appstream\n" ;; esac'
_parsecheck "update: _pkgup_count parses dnf check-update (2 upgradable)" \
  'PKG_COUNT_PENDING=dnf -q --refresh check-update
PKG_PENDING_MATCH=^[a-zA-Z0-9][^ ]*[[:space:]]' \
  '[[ $(_pkgup_count) == 2 ]]'
_parsecheck "update: _pkgup_list parses dnf package names" \
  'PKG_COUNT_PENDING=dnf -q --refresh check-update
PKG_PENDING_MATCH=^[a-zA-Z0-9][^ ]*[[:space:]]' \
  'out=$(_pkgup_list); [[ $out == *bash.x86_64* && $out == *vim.x86_64* ]]'
# opensuse: the one archive that needs all three values (a `|`-delimited table).
_mgr_stub zypper 'case "$*" in *list-updates*) printf "v | repo | bash | 1 | 2 | x86_64\nv | repo | vim | 1 | 2 | x86_64\n" ;; esac'
_parsecheck "update: _pkgup_count parses zypper list-updates (2 upgradable)" \
  'PKG_COUNT_PENDING=zypper -q list-updates
PKG_PENDING_MATCH=^v[[:space:]]
PKG_PENDING_FS=|
PKG_PENDING_FIELD=3' \
  '[[ $(_pkgup_count) == 2 ]]'
_parsecheck "update: _pkgup_list parses zypper package names" \
  'PKG_COUNT_PENDING=zypper -q list-updates
PKG_PENDING_MATCH=^v[[:space:]]
PKG_PENDING_FS=|
PKG_PENDING_FIELD=3' \
  'out=$(_pkgup_list); [[ $out == *bash* && $out == *vim* ]]'
# arch: checkupdates (pacman-contrib) syncs a copy in USER SPACE, which is what makes
# counting safe on a rolling distro. Core used to probe for it and fall back to `pacman
# -Qu`; the Arch repo declares it outright and installs pacman-contrib to guarantee it.
_mgr_stub checkupdates 'printf "bash 5.1.0 -> 5.2.0\nvim 9.0.0 -> 9.1.0\n"'
_parsecheck "update: _pkgup_count parses checkupdates (2 upgradable)" \
  'PKG_COUNT_PENDING=checkupdates' \
  '[[ $(_pkgup_count) == 2 ]]'
_parsecheck "update: _pkgup_list parses checkupdates package names" \
  'PKG_COUNT_PENDING=checkupdates' \
  'out=$(_pkgup_list); [[ $out == *bash* && $out == *vim* ]]'
# macos: brew is the only archive with a COUNT-path-only network refresh — the nudge has
# already paid for it, so the list path deliberately skips PKG_COUNT_REFRESH.
_mgr_stub brew 'case "$*" in *outdated*) printf "wget\nzsh\n" ;; esac'
_parsecheck "update: _pkgup_count parses brew outdated (2 upgradable)" \
  'PKG_COUNT_PENDING=brew outdated --quiet
PKG_COUNT_REFRESH=brew update' \
  '[[ $(_pkgup_count) == 2 ]]'
_parsecheck "update: _pkgup_list parses brew package names" \
  'PKG_COUNT_PENDING=brew outdated --quiet
PKG_COUNT_REFRESH=brew update' \
  'out=$(_pkgup_list); [[ $out == *wget* && $out == *zsh* ]]'
# gentoo: PKG_COUNT_PENDING names a SCRIPT THE OS REPO SHIPS (gentoo-pkg-pending), not a
# Core function. Core used to carry the Portage resolve itself as _pkgup_emerge_pending
# and name it from the built-in row; #763 deleted both, and the declaration reaching into
# Core's internals was never allowed anyway (#667). The stub stands in for that script and
# emits the same `emerge --pretend` output it parses — ebuild/binary lines counted,
# [nomerge] ignored, ::repo and the -rN revision stripped off the atom (#756).
_mgr_stub gentoo-pkg-pending 'printf "app-editors/neovim\ndev-libs/tree-sitter-c\n"'
_parsecheck "update: _pkgup_count reads the declared Portage helper (2)" \
  'PKG_COUNT_PENDING=gentoo-pkg-pending
PKG_COUNT_EXIT_TRUSTED=1' \
  '[[ $(_pkgup_count) == 2 ]]'
_parsecheck "update: _pkgup_list reads the declared Portage helper" \
  'PKG_COUNT_PENDING=gentoo-pkg-pending
PKG_COUNT_EXIT_TRUSTED=1' \
  'out=$(_pkgup_list); [[ $out == *app-editors/neovim* && $out == *tree-sitter-c* ]]'
# A HELPER THAT FAILS MUST REPORT -1, NOT 0 (#756). The two are different claims — 0 is
# "I checked, nothing pending" — and a box whose Portage cannot resolve (blocks,
# conflicts) is not a box with nothing to do. This is what PKG_COUNT_EXIT_TRUSTED buys,
# and Gentoo is the only archive that declares it: everywhere else a non-zero exit means
# something else entirely (dnf exits 100 when updates EXIST; pacman -Qu and checkupdates
# exit non-zero when there are NONE).
_mgr_stub gentoo-pkg-pending 'exit 1'
_parsecheck "update: a failed Portage resolve reports -1 (unknown), never 0" \
  'PKG_COUNT_PENDING=gentoo-pkg-pending
PKG_COUNT_EXIT_TRUSTED=1' \
  '[[ $(_pkgup_count) == -1 ]]'
# ...and the same failure on an archive that does NOT declare the key still counts lines,
# because there a non-zero exit is not a failure. dnf is the case that proves it: exit 100
# is how it says updates EXIST, and reading that as "could not answer" would report
# unknown on every Fedora box that has anything to install.
_mgr_stub dnf 'printf "bash.x86_64    5.1-2    baseos\n"; exit 100'
_parsecheck "update: dnf's exit 100 (updates EXIST) is not read as a failure" \
  'PKG_COUNT_PENDING=dnf -q --refresh check-update
PKG_PENDING_MATCH=^[a-zA-Z0-9][^ ]*[[:space:]]' \
  '[[ $(_pkgup_count) == 1 ]]'


# ── update.zsh dispatches through os.capabilities (#664) ──────────────────────
# The block above proves each archive's DECLARED count/list values parse correctly. This one
# proves the other half of the dispatch: that the declaration is what actually drives `up`'s
# apply path — the upgrade verb, the pre-step, the cleanup, the auto-confirm token and the
# partial-upgrade refusal.
#
# Every stub here prints its own argv, so the assertion is on the exact command line `up`
# builds — the thing a host notices — rather than on an exit status that a no-op also
# produces. 02-capabilities.zsh is sourced alongside update.zsh (it is band 02, far ahead of
# every consumer) and pointed at a scratch declaration via CORE_CAPABILITIES_FILE.
hdr "update.zsh dispatch through os.capabilities (#664)"
CAPD_UP="$SANDBOX/capup"
rm -rf "$CAPD_UP"
mkdir -p "$CAPD_UP"
# _up_stub <name>... — a stub per name that echoes "RUN: <name> <args>".
_up_stub() {
  rm -rf "$PMBIN"
  mkdir -p "$PMBIN"
  local n
  for n in "$@"; do
    printf '#!/bin/sh\nprintf "RUN: %s %%s\\n" "$*"\n' "$n" >"$PMBIN/$n"
    chmod +x "$PMBIN/$n"
  done
  local t
  for t in grep awk sort cut sed; do
    [[ -e "$PMBIN/$t" ]] || ln -s "$(command -v "$t")" "$PMBIN/$t" 2>/dev/null
  done
}
# _upcheck <label> <decl-lines> <zsh-body> — seed a declaration, then run the body with
# ui + capabilities + update sourced. `_core_confirm` is stubbed to accept: `up`'s
# pre-confirm declines with no TTY by design, which would otherwise short-circuit every
# assertion here before the dispatch it is testing.
_upcheck() { # _upcheck <label> <decl> <body>
  printf '%s\n' "$2" >"$CAPD_UP/os.capabilities"
  ucheck "$1" \
    "source '$UI'; source '$CAPZ'; source '$UPD'; _core_confirm() { return 0 }; $3" \
    PATH="$PMBIN" UPDATE_CHECK_ENABLED=0 CORE_WELCOME=0 \
    CORE_CAPABILITIES_FILE="$CAPD_UP/os.capabilities"
}

# 1. THE DECLARED VERB IS WHAT RUNS. Tumbleweed is the case this whole refactor existed
#    for: Core used to probe `/etc/os-release` to choose `zypper dup` over `zypper up`, and
#    a declaration had to make that probe irrelevant. #763 deleted the probe with the rest
#    of the built-in table, so this now pins the only remaining path — on any host,
#    including the one running this suite, which is not openSUSE.
_up_stub zypper sudo
_upcheck "up runs the declared PKG_UPGRADE verbatim (zypper dup on any host)" \
  'PKG_UPGRADE=sudo zypper dup' \
  'out=$(up -y 2>&1); [[ $out == *"RUN: sudo zypper dup"* ]]'
# 2. PKG_ASSUME_YES is what `up -y` appends — and its ABSENCE means never auto-confirm,
#    which is how pacman/emerge/apk keep the behaviour they had when it was hardcoded.
_upcheck "up -y appends the declared PKG_ASSUME_YES token" \
  'PKG_UPGRADE=sudo zypper up
PKG_ASSUME_YES=-y' \
  'out=$(up -y 2>&1); [[ $out == *"RUN: sudo zypper up -y"* ]]'
# OMISSION IS A STATEMENT, and this is the assertion that proves Core honours it: a repo
# that deliberately leaves PKG_ASSUME_YES out must not have one supplied for it, which
# would auto-confirm a privileged upgrade nobody asked to auto-confirm. Core has had no
# per-manager row to supply since #763; this is the gate that keeps one from coming back.
_upcheck "up -y appends nothing when the archive declares no PKG_ASSUME_YES" \
  'PKG_UPGRADE=sudo zypper up' \
  'out=$(up -y 2>&1); [[ $out == *"RUN: sudo zypper up"* && $out != *" -y"* ]]'
_upcheck "up without -y never auto-confirms, even where a token is declared" \
  'PKG_UPGRADE=sudo zypper up
PKG_ASSUME_YES=-y' \
  'out=$(up 2>&1); [[ $out == *"RUN: sudo zypper up"* && $out != *" -y"* ]]'
# 3. PKG_UPGRADE_PRE runs first and its failure ABORTS — an upgrade computed against an
#    index that could not be refreshed is how a box half-applies.
_upcheck "up runs PKG_UPGRADE_PRE before the upgrade" \
  'PKG_UPGRADE=sudo zypper up
PKG_UPGRADE_PRE=sudo zypper refresh' \
  'out=$(up 2>&1); [[ $out == *"RUN: sudo zypper refresh"*"RUN: sudo zypper up"* ]]'
_up_stub zypper sudo false
_upcheck "up aborts the upgrade when PKG_UPGRADE_PRE fails" \
  'PKG_UPGRADE=sudo zypper up
PKG_UPGRADE_PRE=false' \
  'out=$(up 2>&1); (( $? != 0 )) && [[ $out != *"RUN: sudo zypper up"* ]]'
# 4. PKG_CLEANUP runs after a successful FULL upgrade, and carries the auto-confirm token
#    too: an unattended `up -y` that then stops to ask whether to autoremove has not been
#    unattended.
_up_stub apt-get sudo
_upcheck "up -y runs PKG_CLEANUP after the upgrade, with the assume-yes token" \
  'PKG_UPGRADE=sudo apt-get full-upgrade
PKG_CLEANUP=sudo apt-get autoremove
PKG_ASSUME_YES=-y' \
  'out=$(up -y 2>&1); [[ $out == *"RUN: sudo apt-get full-upgrade -y"*"RUN: sudo apt-get autoremove -y"* ]]'
# 5. THE SAFETY DECLARATION. `up -i` refuses on an archive that declares no partial verb —
#    which is how Arch, Gentoo and Alpine say "this must update as a whole". It is the
#    ABSENCE that refuses, so an archive Core has never heard of gets the safe answer by
#    default instead of being waved through — and an undeclared box, since #763, gets that
#    same safe answer for every key rather than a row Core kept for whichever manager
#    happened to be on PATH.
_upcheck "up -i refuses when the declaration names no PKG_UPGRADE_PARTIAL" \
  'PKG_UPGRADE=sudo apt-get full-upgrade' \
  'out=$(up -i 2>&1); (( $? == 1 )) && [[ $out == *"does not support safe partial upgrades"* ]]'
_upcheck "up -i gets past the safety refusal when a partial verb IS declared" \
  'PKG_UPGRADE=sudo apt-get full-upgrade
PKG_UPGRADE_PARTIAL=sudo apt-get install --only-upgrade' \
  'out=$(up -i </dev/null 2>&1); (( $? == 1 )) && [[ $out == *"needs fzf or gum"* ]]'
# 6. A DECLARED sudo NAMES THE INTENT, NOT THE TOOL. Alpine has doas and not sudo, and a
#    container has neither — so a declaration that says `sudo` must still work on both.
#    _pkgup_run strips the prefix and hands the rest to _pkgup_priv, which is the ladder.
_up_stub zypper doas
_upcheck "up maps a declared sudo onto doas on a box that has only doas" \
  'PKG_UPGRADE=sudo zypper up' \
  'out=$(up 2>&1); [[ $out == *"RUN: doas zypper up"* ]]'
# Alpine's OS layer adds `alias sudo=doas` after Core loads. `command -v` answers for an alias,
# but a function parsed before the alias existed cannot run it: `up` died with exit 127 there.
_upcheck "up uses doas when sudo is only an alias for it (Alpine's OS layer)" \
  'PKG_UPGRADE=doas zypper up' \
  'alias sudo=doas; out=$(up 2>&1); [[ $out == *"RUN: doas zypper up"* ]]'
_up_stub brew
_upcheck "up runs an unprefixed verb bare (Homebrew must never be privileged)" \
  'PKG_UPGRADE=brew upgrade' \
  'out=$(up 2>&1); [[ $out == *"RUN: brew upgrade"* ]]'
# 7. The count path, declared. PKG_PENDING_FS/MATCH/FIELD are the three values that replaced
#    seven hand-written grep/awk heuristics, and they reach awk as DATA — a declaration is
#    never eval'd. zypper's `|`-delimited table is the one that needs all three.
rm -rf "$PMBIN"
mkdir -p "$PMBIN"
printf '#!/bin/sh\ncase "$*" in *list-updates*) printf "S | repo | name | old | new | arch\nv | repo | bash | 1 | 2 | x86_64\nv | repo | vim | 1 | 2 | x86_64\n" ;; esac\n' >"$PMBIN/zypper"
chmod +x "$PMBIN/zypper"
for t in grep awk sort cut sed; do ln -s "$(command -v "$t")" "$PMBIN/$t" 2>/dev/null; done
_upcheck "count: a declared MATCH/FS/FIELD parses the zypper table (header excluded)" \
  'PKG_COUNT_PENDING=zypper -q list-updates
PKG_PENDING_MATCH=^v[[:space:]]
PKG_PENDING_FS=|
PKG_PENDING_FIELD=3' \
  '[[ $(_pkgup_count) == 2 ]] && out=$(_pkgup_list) && [[ $out == *bash* && $out == *vim* && $out != *name* ]]'
# The defaults must cover an archive that needs none of the three — one name per line is
# the common case, and forcing every repo to declare a `.`/1 pair would be schema noise.
rm -rf "$PMBIN"
mkdir -p "$PMBIN"
printf '#!/bin/sh\nprintf "a-1.0 x\nb-2.0 x\n"\n' >"$PMBIN/apk"
chmod +x "$PMBIN/apk"
for t in grep awk sort cut sed; do ln -s "$(command -v "$t")" "$PMBIN/$t" 2>/dev/null; done
_upcheck "count: MATCH/FIELD/FS default to '.'/1/whitespace when undeclared" \
  'PKG_COUNT_PENDING=apk list -u' \
  '[[ $(_pkgup_count) == 2 ]] && out=$(_pkgup_list) && [[ $out == *a-1.0* && $out == *b-2.0* ]]'
# A declaration is DATA. If a value ever reached a shell as code, a `;` in it would run —
# and the one place that would have been easy to get wrong is the count command, which is
# the only declared value Core word-splits. Assert the split, not an eval.
rm -rf "$PMBIN"
mkdir -p "$PMBIN"
printf '#!/bin/sh\nprintf "RUN: %%s\\n" "$*"\n' >"$PMBIN/marker"
chmod +x "$PMBIN/marker"
for t in grep awk sort cut sed; do ln -s "$(command -v "$t")" "$PMBIN/$t" 2>/dev/null; done
_upcheck "count: a ';' in a declared value is an argument, never a command separator" \
  "PKG_COUNT_PENDING=marker one ; touch $CAPD_UP/pwned" \
  "_pkgup_list >/dev/null 2>&1; [[ ! -e '$CAPD_UP/pwned' ]]"
rm -rf "$PMBIN"

# ── update.zsh on a staged host (#1049, docs/archive/NON-MUTABLE-HOST-PROPOSAL.md §4.2) ──────
# An atomic (bootc) or transactional (MicroOS) host STAGES an upgrade and a reboot applies
# it; NixOS has no manager on PATH at all. Three optional keys — PROVISIONER, PKG_APPLY,
# PKG_APPLY_PENDING (+ _EXIT) — teach `up`, the nudge and the cache that, and every branch
# is on a key the nine mutable repos never declare. These cases are the R5 shim replay
# (the since-removed scripts/research/nonmutable-r5.sh §4) as a unit test: the research declarations'
# package half, a stub manager answering with the guest's measured exit status, and the
# consumers' stdout asserted — the same shape as every case above.
#
# THE REGRESSION THE FIRST CASE PINS, measured on the bootc guest against the R2 declaration:
# ten `rpm-ostree status` lines became "󰚰 10 updates available — run 'up' to apply". The
# atomic declaration now counts nothing (its AVAILABLE verb is root-only) and the STAGED
# question is asked instead — so the stub prints those ten lines and the assertion is that
# they are never counted, on top of the staged line being printed.
hdr "update.zsh on a staged host (#1049)"
CAPD_STG="$SANDBOX/capstaged"
rm -rf "$CAPD_STG"
mkdir -p "$CAPD_STG"
# The bootc declaration's package half (R2's bootc prototype, now dotfiles-Fedora os/fedora.atomic.capabilities):
# no PKG_COUNT_PENDING, the staged probe answering 77 = staged.
_DECL_ATOMIC='PROVISIONER=atomic
PKG_UPGRADE=sudo rpm-ostree upgrade
PKG_INSTALL=sudo rpm-ostree install --idempotent
PKG_APPLY_PENDING=rpm-ostree status --pending-exit-77
PKG_APPLY_PENDING_EXIT=77
PKG_APPLY=sudo systemctl reboot'
# MicroOS: a count verb (`zypper lu`) AND a staged probe — `test -e` is a zsh builtin, and
# the file it names is this suite's stand-in for /run/reboot-needed.
_DECL_TRANS="PROVISIONER=transactional
PKG_UPGRADE=sudo transactional-update dup
PKG_COUNT_PENDING=zypper -q list-updates
PKG_PENDING_MATCH=^v[[:space:]]
PKG_PENDING_FS=|
PKG_PENDING_FIELD=3
PKG_APPLY=sudo systemctl reboot
PKG_APPLY_PENDING=test -e $CAPD_STG/reboot-needed"
# NixOS: a provisioner, an upgrade verb, nothing that stages and nothing to count.
_DECL_NIX='PROVISIONER=declarative
PKG_UPGRADE=sudo nixos-rebuild switch --upgrade'
# _stg_stub <staged-rc> — rpm-ostree answering the STAGED question with <staged-rc> and
# echoing every other verb; sudo/systemctl/zypper/nixos-rebuild echo theirs, so "never run"
# is an assertion on the transcript. mkdir joins the coreutils: _pkgup_refresh creates the
# cache directory, and each case below gets a fresh one.
_stg_stub() {
  _up_stub sudo systemctl zypper nixos-rebuild transactional-update
  printf '#!/bin/sh\ncase "$*" in\n"status --pending-exit-77") printf "State: idle\\nDeployments:\\n* fedora:fedora/42/x86_64/silverblue\\n  Version: 42.1\\n  Commit: abc\\n  Staged: yes\\n  Version: 42.2\\n  Commit: def\\n  Diff: 10 upgraded\\n  LayeredPackages: htop\\n"; exit %s ;;\n*) printf "RUN: rpm-ostree %%s\\n" "$*" ;;\nesac\n' "$1" >"$PMBIN/rpm-ostree"
  chmod +x "$PMBIN/rpm-ostree"
  ln -s "$(command -v mkdir)" "$PMBIN/mkdir" 2>/dev/null
}
# _stgcheck <label> <decl> <body> — _upcheck with a fresh, per-case cache directory, so a
# case can assert the exact lines the refresh wrote.
_stgcheck() {
  printf '%s\n' "$2" >"$CAPD_STG/os.capabilities"
  rm -rf "$CAPD_STG/cache"
  ucheck "$1" \
    "source '$UI'; source '$CAPZ'; source '$UPD'; _core_confirm() { return 0 }; $3" \
    PATH="$PMBIN" UPDATE_CHECK_ENABLED=0 CORE_WELCOME=0 NO_COLOR=1 \
    XDG_CACHE_HOME="$CAPD_STG/cache" CORE_CAPABILITIES_FILE="$CAPD_STG/os.capabilities"
}
# 1. The nudge. A staged host's refresh writes the verdict as line 3 and the boot id as line
#    4, and the nudge renders "update staged" INSTEAD of a count — the ten status lines are
#    never counted (line 1 is the -1 sentinel: no count verb).
_stg_stub 77
_stgcheck "staged: the refresh records 'staged' (line 3) and the boot id (line 4) on an atomic host" \
  "$_DECL_ATOMIC" \
  '_pkgup_refresh; l=("${(@f)$(<$XDG_CACHE_HOME/zsh/pkg-updates)}"); [[ ${#l} -ge 3 && $l[1] == -1 && $l[3] == staged ]]'
_stgcheck "staged: the nudge prints 'update staged — reboot to apply' and never counts the status lines" \
  "$_DECL_ATOMIC" \
  '_pkgup_refresh; out=$(_pkgup_notice); [[ $out == *"update staged"*"reboot to apply"* && $out != *"available"* && $out != *"10 update"* ]]'
_stg_stub 0
_stgcheck "staged: an idle atomic host records 'idle' and the nudge stays silent (no count verb → -1)" \
  "$_DECL_ATOMIC" \
  '_pkgup_refresh; l=("${(@f)$(<$XDG_CACHE_HOME/zsh/pkg-updates)}"); [[ $l[3] == idle ]] && [[ -z $(_pkgup_notice) ]]'
# THE REBOOT IS WHAT CHANGES THE ANSWER, and the cache must not outlive it. A `staged` line
# recorded under a previous boot id is the reboot having happened — silence, not a stale
# "reboot to apply" for a day. Needs a readable boot id to compare against.
if [[ -r /proc/sys/kernel/random/boot_id ]]; then
  _stgcheck "staged: a 'staged' verdict from a previous boot is silent (line 4 ≠ the running boot id)" \
    "$_DECL_ATOMIC" \
    'mkdir -p $XDG_CACHE_HOME/zsh; printf -- "-1\n1\nstaged\nnot-this-boot\n" >$XDG_CACHE_HOME/zsh/pkg-updates; [[ -z $(_pkgup_notice) ]]'
  _stgcheck "staged: a 'staged' verdict from THIS boot still prints" \
    "$_DECL_ATOMIC" \
    'mkdir -p $XDG_CACHE_HOME/zsh; printf -- "-1\n1\nstaged\n%s\n" "$(</proc/sys/kernel/random/boot_id)" >$XDG_CACHE_HOME/zsh/pkg-updates; [[ $(_pkgup_notice) == *"update staged"* ]]'
else
  skip "staged: boot-id invalidation of a cached verdict (no /proc/sys/kernel/random/boot_id on this host)"
fi
# An EMPTY line 4 is "could not tell" (no /proc), and the verdict is trusted.
_stgcheck "staged: a 'staged' verdict with no boot id recorded is trusted" \
  "$_DECL_ATOMIC" \
  'mkdir -p $XDG_CACHE_HOME/zsh; printf -- "-1\n1\nstaged\n\n" >$XDG_CACHE_HOME/zsh/pkg-updates; [[ $(_pkgup_notice) == *"update staged"* ]]'
# 2. Transactional: the count verb still counts, and the staged line REPLACES the count line
#    while a snapshot waits — "2 updates available" over a reboot that makes them moot was
#    the wrong, silent-until-now answer measured on MicroOS.
_stg_stub 0
printf '#!/bin/sh\ncase "$*" in *list-updates*) printf "v | repo | bash | 1 | 2 | x86_64\\nv | repo | vim | 1 | 2 | x86_64\\n" ;; esac\n' >"$PMBIN/zypper"
chmod +x "$PMBIN/zypper"
rm -f "$CAPD_STG/reboot-needed"
_stgcheck "staged: a transactional host with nothing staged counts as before (2 updates available)" \
  "$_DECL_TRANS" \
  '_pkgup_refresh; l=("${(@f)$(<$XDG_CACHE_HOME/zsh/pkg-updates)}"); [[ $l[1] == 2 && $l[3] == idle ]] && [[ $(_pkgup_notice) == *"2 updates available"* ]]'
: >"$CAPD_STG/reboot-needed"
_stgcheck "staged: a waiting snapshot replaces the count line with 'update staged' (test -e, exit 0 = staged)" \
  "$_DECL_TRANS" \
  '_pkgup_refresh; l=("${(@f)$(<$XDG_CACHE_HOME/zsh/pkg-updates)}"); out=$(_pkgup_notice); [[ $l[1] == 2 && $l[3] == staged && $out == *"update staged"* && $out != *"available"* ]]'
rm -f "$CAPD_STG/reboot-needed"
# 3. THE MUTABLE HOST SEES NOTHING. Same stubs, the apt declaration: two cache lines exactly,
#    the count line as ever, no staged line anywhere in `up`'s transcript.
_stg_stub 0
printf '#!/bin/sh\ncase "$*" in *"-s upgrade"*) printf "Inst bash [5.1]\\n" ;; *) printf "RUN: apt-get %%s\\n" "$*" ;; esac\n' >"$PMBIN/apt-get"
chmod +x "$PMBIN/apt-get"
_stgcheck "staged: a mutable declaration still writes the two-line cache and counts (nothing changes for the nine)" \
  "$_DECL_APT" \
  '_pkgup_refresh; l=("${(@f)$(<$XDG_CACHE_HOME/zsh/pkg-updates)}"); [[ ${#l} -eq 2 && $l[1] == 1 ]] && [[ $(_pkgup_notice) == *"1 update available"* ]] && out=$(up -y 2>&1) && [[ $out == *"RUN: sudo apt-get full-upgrade -y"* && $out != *staged* ]]'
# 4. `up` itself. After a staged PKG_UPGRADE the closing line PRINTS PKG_APPLY and never runs
#    it; `up -n` with no count verb says the host stages instead of "nothing to upgrade" (an
#    empty list read as an empty answer — the 0-vs-unknown confusion, through another door).
_stg_stub 77
_stgcheck "staged: up runs the declared rpm-ostree upgrade and closes with 'staged — reboot to apply: <PKG_APPLY>'" \
  "$_DECL_ATOMIC" \
  'out=$(up -y 2>&1); [[ $out == *"RUN: sudo rpm-ostree upgrade"*"staged — reboot to apply: sudo systemctl reboot"* ]]'
_stgcheck "staged: up prints PKG_APPLY and NEVER runs it" \
  "$_DECL_ATOMIC" \
  'out=$(up -y 2>&1); [[ $out != *"RUN: sudo systemctl"* && $out != *"RUN: systemctl"* ]]'
_stgcheck "staged: up -n with no count verb reports the staged update, not 'nothing to upgrade'" \
  "$_DECL_ATOMIC" \
  'out=$(up -n 2>&1); [[ $out == *"update staged"*"sudo systemctl reboot"* && $out != *"nothing to upgrade"* ]]'
_stg_stub 0
_stgcheck "staged: up -n on an idle atomic host says the host stages (run up, then reboot)" \
  "$_DECL_ATOMIC" \
  'out=$(up -n 2>&1); [[ $out == *"this host stages"*"reboot"* && $out != *"nothing to upgrade"* ]]'
# 5. Declarative (NixOS): no manager on PATH, a PROVISIONER — `up` runs the declared verb
#    instead of refusing with "none of brew/pacman/… is on PATH", the label is the
#    provisioner's, and nothing about staging is claimed (nixos-rebuild activates in place).
#    The stub set here deliberately holds NO manager from the ladder (the zypper stub the
#    cases above carry would be found first): sudo and nixos-rebuild only.
_up_stub sudo nixos-rebuild
ln -s "$(command -v mkdir)" "$PMBIN/mkdir" 2>/dev/null
_stgcheck "staged: _pkgup_mgr answers the PROVISIONER token when no manager is on PATH" \
  "$_DECL_NIX" \
  '[[ $(_pkgup_mgr) == declarative ]]'
_stgcheck "staged: _pkgup_mgr still answers none with no manager AND no PROVISIONER" \
  "$_DECL_APT" \
  '[[ $(_pkgup_mgr) == none ]]'
_stgcheck "staged: up on a declarative host runs nixos-rebuild, labelled by the provisioner, and prints no staged line" \
  "$_DECL_NIX" \
  'out=$(up -y 2>&1); [[ $out == *"RUN: sudo nixos-rebuild switch --upgrade"* && $out != *"is on PATH"* && $out != *staged* ]]'
_stgcheck "staged: a declarative host writes the two-line cache (nothing stages there)" \
  "$_DECL_NIX" \
  '_pkgup_refresh; l=("${(@f)$(<$XDG_CACHE_HOME/zsh/pkg-updates)}"); [[ ${#l} -eq 2 ]]'
# 5b. FreeBSD: a mutable host whose manager, `pkg`, is no rung of the Linux/macOS ladder and
#    which declares no PROVISIONER, because nothing about it is staged or declarative. `up`
#    refused there with "none of brew/pacman/… is on PATH" while a complete declaration sat
#    beside it. Gated on OSTYPE: Termux and Solaris also ship a command called `pkg`.
_DECL_FBSD='PKG_UPGRADE=freebsd-pkg upgrade
PKG_COUNT_PENDING=freebsd-pkg pending
PKG_COUNT_EXIT_TRUSTED=1'
_up_stub pkg freebsd-pkg
ln -s "$(command -v mkdir)" "$PMBIN/mkdir" 2>/dev/null
_stgcheck "freebsd: _pkgup_mgr answers pkg" \
  "$_DECL_FBSD" \
  'OSTYPE=freebsd15.2; [[ $(_pkgup_mgr) == pkg ]]'
_stgcheck "freebsd: a pkg on PATH anywhere else is not taken for FreeBSD's" \
  "$_DECL_FBSD" \
  'OSTYPE=linux-android; [[ $(_pkgup_mgr) == none ]]'
_stgcheck "freebsd: up runs the declared upgrade instead of refusing" \
  "$_DECL_FBSD" \
  'OSTYPE=freebsd15.2; out=$(up -y 2>&1); [[ $out == *"RUN: freebsd-pkg upgrade"* && $out != *"is on PATH"* ]]'
# 5c. OpenBSD and NetBSD, the same way. Their tools exist on other systems too, so each answers
#    only on its own.
_up_stub pkg_add pkgin
_stgcheck "bsd: _pkgup_mgr answers pkg_add on OpenBSD and pkgin on NetBSD" \
  "$_DECL_FBSD" \
  'OSTYPE=openbsd8.0; [[ $(_pkgup_mgr) == pkg_add ]] || exit 1; OSTYPE=netbsd; [[ $(_pkgup_mgr) == pkgin ]]'
_stgcheck "bsd: pkg_add and pkgin on PATH anywhere else decide nothing" \
  "$_DECL_FBSD" \
  'OSTYPE=linux-gnu; [[ $(_pkgup_mgr) == none ]]'
# 6. The probe's contract, which every consumer above leans on: 2 = undeclared, 1 = idle
#    (exit ≠ the declared status), 0 = staged; the default status is 0.
_stg_stub 77
_stgcheck "staged: _core_cap_staged is 0 staged / 1 idle / 2 undeclared" \
  "$_DECL_ATOMIC" \
  '_core_cap_staged; (( $? == 0 )) || exit 1; _CORE_CAP[PKG_APPLY_PENDING_EXIT]=0; _core_cap_staged; (( $? == 1 )) || exit 1; unset "_CORE_CAP[PKG_APPLY_PENDING]"; _core_cap_staged; (( $? == 2 ))'
rm -rf "$PMBIN"

# ── op.zsh 1Password helpers ──────────────────────────────────────────────────
# op.zsh fans out to fifteen repos and handles SECRETS, yet had zero behavioral coverage. The
# module short-circuits (returns) unless `op` is on PATH, so we stub a fake `op` (echoes
# its args) + a fake `clip` (captures stdin) on an isolated PATH — the same hermetic
# technique as the clip ladder — and assert the verbs' input-guards, the op:// path
# construction, and optoken's clip dependency. No real 1Password, no network, no secrets.
hdr "op.zsh 1Password helpers (hermetic stubs)"
OPZSH="$HERE/zsh/50-op.zsh"
OPBIN="$SANDBOX/opbin"
_op_reset() { # _op_reset [with-clip]
  rm -rf "$OPBIN"
  mkdir -p "$OPBIN"
  # $_real_zsh: the absolute zsh, resolved once in scripts/test/70-detection.sh's preamble.
  # shellcheck disable=SC2154  # cross-fragment: set in scripts/test/70-detection.sh
  ln -s "$_real_zsh" "$OPBIN/zsh" 2>/dev/null
  # fake op: print the OTP for `item get --otp`, a table for `item list`, else echo args.
  cat >"$OPBIN/op" <<'OPSTUB'
#!/bin/sh
case "$*" in
*"item get"*--otp*) echo 123456 ;;
*"item list"*) printf 'NAME\tKEY\nmykey\tabc\n' ;;
*) printf 'op %s\n' "$*" ;;
esac
OPSTUB
  chmod +x "$OPBIN/op"
  # fake clip: records its argv and what it was fed, so a test can prove optoken passed
  # `--sensitive` (#690) — a stub that discarded both would pass with the flag deleted.
  if [[ "${1:-}" == with-clip ]]; then
    printf '#!/bin/sh\nprintf "%%s\\n" "$*" >"%s"\ncat >"%s"\n' "$OPBIN/clip.args" "$OPBIN/clip.stdin" >"$OPBIN/clip"
    chmod +x "$OPBIN/clip"
  fi
}
# ocheck: source ui+op under a PATH that includes the op stub, run a body, expect exit 0.
ocheck() { # ocheck <label> <zsh-body> [extra PATH entries already in OPBIN]
  local out
  if out="$(PATH="$OPBIN:$PATH" HOME="$SANDBOX" "$_real_zsh" -fc "source '$UI'||exit 1; source '$OPZSH'||exit 1; $2" 2>&1)"; then
    pass "$1"
  else
    fail "$1"
    [[ -n "$out" ]] && printf '%s\n' "$out" | sed 's/^/    /' >&2
  fi
}
if ! have zsh; then
  skip "op.zsh helpers (zsh not installed)"
else
  _op_reset with-clip
  # input guards: a missing required arg is a usage error (rc 1), in Core's voice.
  ocheck "opsecret with no arg is a usage error" 'opsecret 2>/dev/null; (( $? != 0 ))'
  ocheck "openv with no arg is a usage error" 'openv 2>/dev/null; (( $? != 0 ))'
  ocheck "optoken with no arg is a usage error" 'optoken 2>/dev/null; (( $? != 0 ))'
  # op:// path construction: opsecret <path> must call `op read op://<path>` verbatim.
  ocheck "opsecret builds the op:// read path" \
    'out=$(opsecret Personal/AWS/key); [[ $out == *"op read op://Personal/AWS/key"* ]]'
  # optoken copies the OTP via clip and confirms — present clip → success + the ok line.
  # "sent", not "copied": clip's OSC 52 last resort returns success once the escape is
  # WRITTEN, which is not the same as a terminal having accepted it (#525).
  ocheck "optoken fetches the OTP and hands it to clip" \
    'out=$(optoken Personal/GitHub 2>&1); (( $? == 0 )) && [[ $out == *"TOTP sent"* ]]'
  # The integration #690 hinges on: the OTP must reach clip on stdin, with --sensitive and
  # nothing else on argv, and with no trailing newline (a bare `\n` pasted into a TOTP
  # field submits the form early on some sites).
  if [[ "$(cat "$OPBIN/clip.args" 2>/dev/null)" == "--sensitive" ]] \
    && [[ "$(od -An -c "$OPBIN/clip.stdin" 2>/dev/null | tr -d ' ')" == "123456" ]]; then
    pass "optoken invokes clip --sensitive with exactly the OTP on stdin (no newline)"
  else
    fail "optoken did not invoke clip --sensitive with the bare OTP (argv='$(cat "$OPBIN/clip.args" 2>/dev/null)', stdin=$(od -An -c "$OPBIN/clip.stdin" 2>/dev/null | tr -s ' '))"
  fi
  ocheck "opssh lists stored SSH keys (rc 0)" \
    'out=$(opssh 2>&1); (( $? == 0 )) && [[ $out == *mykey* ]]'
  # uniform --help contract: each op verb answers --help on stdout, rc 0.
  ocheck "opsecret --help returns 0 with usage" \
    'out=$(opsecret --help); (( $? == 0 )) && [[ $out == *"usage: opsecret"* ]]'
  # optoken's clip dependency (U4 errbox): with NO clip on PATH it must fail in Core's
  # voice (rc 1) rather than silently swallow the TOTP down a broken pipe.
  _op_reset # no clip this time
  ocheck "optoken fails clearly when clip is absent (no silent TOTP loss)" \
    'path=(/usr/bin /bin); out=$(optoken Personal/GitHub 2>&1); (( $? != 0 )) && [[ $out == *"requires Core"* && $out == *clip* ]]'
fi
