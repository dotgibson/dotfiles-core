# scripts/test/73-maint-runner.sh
# maint runner stdin contract + step() on a TTY
#
# A SOURCED FRAGMENT of scripts/test-core.sh — not a standalone script. It runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh. See the
# header of scripts/test-core.sh for the contract.

# Fragments embed zsh code as single-quoted literals on purpose: the `$…` inside them
# must be expanded by the zsh CHILD, not by this bash parent. SC2016 is therefore a
# false positive file-wide, exactly as it is in the dispatcher.
# shellcheck disable=SC2016

# ── maint RUNNER stdin contract (hermetic, bash — the runner is not zsh) ──────
# The runner is unattended but inherits whatever stdin started it (a terminal, via
# `maint-run`). Every step's output goes to $LOG, so a step that PROMPTS asks its question
# where nobody can see it and then blocks on the tty forever — the run stops dead after the
# last ✓ with no error. THREE separate redirects prevent that FOR THE THREE SITES A REDIRECT
# CAN REACH, in three different shapes, each easy to drop in a refactor with no other test
# noticing:
#
#   step()          `"$@" </dev/null >>"$LOG" 2>&1`   — covers every labelled step
#   package count   `fi </dev/null` on the if/elif    — that chain is NOT a step()
#   mise bump       `</dev/null` on the $( ) probe    — a bare command substitution, and
#                                                       the only one whose stderr is
#                                                       /dev/null too, so a prompt there is
#                                                       invisible as well as blocking
#
# A FOURTH SITE IS NOT ON THAT LIST BECAUSE A REDIRECT DOES NOT FIX IT (#899). The zsh-plugin
# loop is not a step() call either, and its git fetch/pull put stdout AND stderr into $LOG —
# invisible and blocking, the worse of the two shapes. The header above used to read as the
# complete inventory of this contract and was not: git asks for credentials on /dev/tty, so an
# EOF on stdin leaves the prompt exactly where it was. That site is answered by
# `export GIT_TERMINAL_PROMPT=0` plus a ceiling, and it has its own section further down.
#
# These extract the REAL definitions out of the runner rather than restating them, so the
# assertions track the shipped code: delete a redirect and the extracted text changes and
# the check fails. The extractors match the block boundaries only (`^step() {`..`^}`,
# `^count=-1`..`^fi`, and the `bump="$(_to ` assignment head), never the redirect itself —
# matching on `</dev/null` would make the test vacuously pass by finding nothing once the
# fix was gone.
#
# step() additionally has a SECOND arm (tty) that none of the above enters, since a command
# substitution is never a terminal; its own cases follow the package-count ones below.
hdr "maint runner stdin contract (unpromptable steps, hermetic)"
_MAINT_SH="$HERE/maint/dotfiles-maint.sh"
_MRT="$SANDBOX/maint-runner"
rm -rf "$_MRT"
mkdir -p "$_MRT/bin"

# A step that tries to eat a line of the caller's stdin. If step() has no redirect it
# succeeds and swallows the sentinel; with the redirect it reads EOF and the sentinel
# survives for the caller. Asserting on the SENTINEL (not on a hang) keeps a regression a
# fast failure — this suite has no timeout anywhere, so a test that detected the hang by
# hanging would wedge the run instead of reporting it.
if sed -n '/^step() {/,/^}/p' "$_MAINT_SH" >"$_MRT/step.bash" && [[ -s "$_MRT/step.bash" ]]; then
  if out="$(printf 'sentinel\n' | bash -c '
      LOG=/dev/null; log() { :; }
      . "'"$_MRT/step.bash"'"
      step "eats stdin" sh -c "read -r stolen; echo \"STOLE=\$stolen\" >&2"
      read -r survivor || survivor=GONE
      printf "%s\n" "$survivor"
    ' 2>/dev/null)" && [[ "$out" == sentinel ]]; then
    pass "maint: step() cannot consume the caller's stdin (unpromptable)"
  else
    fail "maint: step() cannot consume the caller's stdin (unpromptable) — got '${out:-}'"
  fi
else
  fail "maint: could not extract step() from ${_MAINT_SH##*/}"
fi

# Same contract, different construct: the upgradable-count chain is a bare if/elif, so it
# carries its own `</dev/null` on the `fi`. Driven with a prompting stub manager (the live
# case is dnf5 asking to import a repo_gpgcheck key into the per-user keyring, forever,
# because a declined import is never persisted).
printf '#!/bin/sh\nprintf "Import key? [y/N]: "\nread -r a\nprintf "pkg-alpha 1.0 updates\\n"\n' >"$_MRT/bin/stubmgr"
chmod +x "$_MRT/bin/stubmgr"
#
# The chain goes through _pkgcount_decl, so that helper is extracted alongside the chain
# (same block-boundary rule as step()). _to stays STUBBED here — this case is about stdin,
# and the real timeout is exercised by the separate case below.
#
# cap_declared/cap ARE THE FIXTURE NOW (#763). The chain used to end in a seven-arm
# `have brew / checkupdates / pacman / dnf / zypper / apt-get / apk` ladder, and this case
# shadowed every arm onto the prompting stub to be deterministic on any host. That ladder is
# gone: an undeclared box runs nothing at all, so the declaration IS the input, and stubbing
# the two reader functions is both simpler and closer to what a real box does.
sed -n '/^_pkgcount_decl() {/,/^}/p' "$_MAINT_SH" >"$_MRT/pkgcount.bash"
if sed -n '/^count=-1$/,/^fi/p' "$_MAINT_SH" >"$_MRT/count.bash" &&
  [[ -s "$_MRT/count.bash" && -s "$_MRT/pkgcount.bash" ]]; then
  if out="$(printf 'sentinel\n' | bash -c '
      _to() { shift; "$@"; }
      cap_declared() { return 0; }
      cap() { [ "$1" = PKG_COUNT_PENDING ] && printf "stubmgr"; return 0; }
      . "'"$_MRT/pkgcount.bash"'"
      MAINT_PKGCOUNT_TIMEOUT=30
      PATH="'"$_MRT/bin"'":$PATH
      . "'"$_MRT/count.bash"'" >/dev/null 2>&1
      read -r survivor || survivor=GONE
      printf "%s\n" "$survivor"
    ' 2>/dev/null)" && [[ "$out" == sentinel ]]; then
    pass "maint: package-count chain cannot consume the caller's stdin (unpromptable)"
  else
    fail "maint: package-count chain cannot consume the caller's stdin (unpromptable) — got '${out:-}'"
  fi
else
  fail "maint: could not extract the package-count chain from ${_MAINT_SH##*/}"
fi

# Same contract, a THIRD construct: the `mise outdated --bump` probe is a bare command
# substitution, not a step() call, so it carries its own `</dev/null`. It is also the one
# command in the run whose stderr goes to /dev/null, so a mise that prompts here asks a
# question that is invisible AND blocking — the worse of the two shapes, and the reason this
# case exists separately from step()'s. Driven with a prompting stub mise (the live case is
# mise asking whether to trust a config path).
printf '#!/bin/sh\nprintf "Trust config file? [y/N]: "\nread -r a\nprintf "node lts 24.19.0 [NONE] 26.8.1 config.toml\\n"\n' >"$_MRT/bin/stubmise"
chmod +x "$_MRT/bin/stubmise"
# Extracted by the assignment's HEAD (`bump="$(_to `), never by the redirect — matching
# `</dev/null` would find nothing once the fix was gone and pass vacuously, the same trap
# the two cases above are written around.
if sed -n '/^  bump="\$(_to /p' "$_MAINT_SH" >"$_MRT/bump.bash" && [[ -s "$_MRT/bump.bash" ]]; then
  if out="$(printf 'sentinel\n' | bash -c '
      _to() { shift; "$@"; }
      MAINT_MISE_TIMEOUT=30
      PATH="'"$_MRT/bin"'":$PATH
      mise() { stubmise "$@"; }
      . "'"$_MRT/bump.bash"'"
      read -r survivor || survivor=GONE
      printf "%s\n" "$survivor"
    ' 2>/dev/null)" && [[ "$out" == sentinel ]]; then
    pass "maint: the mise bump probe cannot consume the caller's stdin (unpromptable)"
  else
    fail "maint: the mise bump probe cannot consume the caller's stdin (unpromptable) — got '${out:-}'"
  fi
else
  fail "maint: could not extract the mise bump probe from ${_MAINT_SH##*/}"
fi


# ── the daily run upgrades installed runtimes and installs none ───────────────
# A bare `mise upgrade` installs every declared-but-missing tool, which on Alpine started the
# ruby compile bootstrap refuses to run on a small VM. The stub answers `ls --installed` from
# $INSTALLED and records the argv of `upgrade`.
if sed -n '/^_mise_upgrade_installed() {/,/^}/p' "$_MAINT_SH" >"$_MRT/upg.bash" && [[ -s "$_MRT/upg.bash" ]]; then
  _mise_upg() { # <installed listing> <ls rc>
    INSTALLED="$1" LS_RC="$2" bash -uc '
      _to() { shift; "$@"; }
      log() { printf "LOG %s\n" "$*"; }
      step() { shift; "$@"; }
      MAINT_MISE_TIMEOUT=30 LOG=/dev/null
      mise() {
        case "$1" in
        ls) [[ " $* " == *" --installed "* ]] || return 9
            printf "%s" "$INSTALLED"; return "$LS_RC" ;;
        settings) [[ "$3" == ruby.compile ]] && echo true ;;
        outdated) printf "%s" "${OUTDATED:-}"; return "${OUT_RC:-0}" ;;
        upgrade) shift; printf "UPGRADE %s\n" "$*" ;;
        esac
      }
      . "'"$_MRT/upg.bash"'"
      _mise_upgrade_installed' 2>&1
  }
  out="$(_mise_upg $'node  24.1.0  ~/c.toml  lts\nnode  22.1.0\nnpm:x  1.0.0\n' 0)"
  if [[ "$out" == "UPGRADE --yes node npm:x" ]]; then
    pass "maint: mise upgrade names each installed runtime once, so a missing one is never installed"
  else
    fail "maint: mise upgrade must name only the installed runtimes — got '$out'"
  fi
  out="$(_mise_upg '' 0)"
  if [[ "$out" == LOG*"no runtimes installed"* && "$out" != *UPGRADE* ]]; then
    pass "maint: with no runtime installed, mise upgrade is not called (a bare one installs them all)"
  else
    fail "maint: an empty box must not reach a bare mise upgrade — got '$out'"
  fi
  out="$(_mise_upg '' 1)"
  if [[ "$out" == LOG*"✗ mise upgrade"* && "$out" != *UPGRADE* ]]; then
    pass "maint: a failed runtime listing is logged as ✗ and never becomes a bare mise upgrade"
  else
    fail "maint: a failed mise ls must be logged and skip the upgrade — got '$out'"
  fi
  # A runtime the box compiles (ruby.compile = true) is reported, never upgraded.
  out="$(OUTDATED='ruby 4.0 4.0.7 4.0.10' _mise_upg $'node 24.1.0\nruby 4.0.7\n' 0)"
  if [[ "$out" == "UPGRADE --yes node"$'\n'*"ruby has an update, NOT applied"*"mise upgrade ruby"*"4.0.10" ]]; then
    pass "maint: a runtime that compiles from source is reported, not upgraded"
  else
    fail "maint: a compiled runtime must be left out of the upgrade and reported — got '$out'"
  fi
  out="$(_mise_upg $'ruby 4.0.10\n' 0)"
  if [[ -z "$out" ]]; then
    pass "maint: a current compiled runtime, alone on the box, says nothing and upgrades nothing"
  else
    fail "maint: a current compiled runtime must be silent — got '$out'"
  fi
  out="$(OUT_RC=1 _mise_upg $'ruby 4.0.7\n' 0)"
  if [[ "$out" == LOG*"ruby update check UNAVAILABLE"* && "$out" != *UPGRADE* ]]; then
    pass "maint: a failed check on a compiled runtime is logged, not read as up to date"
  else
    fail "maint: a failed check on a compiled runtime must say UNAVAILABLE — got '$out'"
  fi
else
  fail "maint: could not extract _mise_upgrade_installed from ${_MAINT_SH##*/}"
fi

# ── every unbounded call in the runner is unbounded ON PURPOSE (#899, out of #820) ────
# Two findings from #820's read, and one test, because they have one repair: a ceiling.
#
# F1 said `:334` claimed the mise probe was "the one command in the run that inherits the
# caller's stdin". It was not — the zsh-plugin loop is not a step() call either, and its git
# fetch/pull put stdout AND stderr into $LOG, which this file's own comments call the worst
# shape available: invisible and blocking. F4 said the tty arm's `| tee` returns only when
# every writer closes the pipe, so a step leaving a background process on stdout blocks
# `maint-run` after its own work is done — in the very command the tty arm exists to make
# less likely to look wedged.
#
# NEITHER IS REPRODUCIBLE IN THIS SUITE, and that is why the assertions below are textual.
# F1's live case needs a plugin remote that demands credentials; F4's needs a step that
# actually leaks the fd, which #820's author could not produce and neither could #899. A test
# that pretended to exercise either would be theatre. What CAN be pinned is that the ceilings
# and the no-prompt policy are still in the shipped file, since both are one refactor away
# from being dropped with nothing else noticing — the same argument the three redirect cases
# above make for themselves.
#
# THE INVENTORY IS ASSERTED IN BOTH DIRECTIONS, not spot-checked. A list of "these three must
# be wrapped" goes stale the moment a fourth network step is added unwrapped. So the check
# derives the set of step() calls that have NO ceiling and compares it to the set that is
# ALLOWED not to have one — a new unwrapped step fails, and wrapping a listed one fails too,
# which is the nudge to come back here and say why it changed.
hdr "maint runner: ceilings on the calls that reach the network (#899)"

# The policy that answers a git credential prompt. step()'s `</dev/null` cannot: git asks on
# /dev/tty, not stdin. Asserted on the EXPORT, because a bare assignment would not reach TPM's
# own git invocations, which are the ones nobody here writes.
if grep -qxF 'export GIT_TERMINAL_PROMPT=0' "$_MAINT_SH"; then
  pass "maint: the runner exports GIT_TERMINAL_PROMPT=0 (no git call may ask a question)"
else
  fail "maint: the runner no longer exports GIT_TERMINAL_PROMPT=0 — step()'s </dev/null does not cover git, which prompts on /dev/tty, so a plugin remote wanting credentials blocks \`maint-run\` on the terminal (#899 F1)"
fi

# The zsh-plugin loop's two network calls. It is not a step() call, so it inherits neither
# step()'s EOF nor any ceiling; until #899 these were the only network calls in the file with
# no bound at all. Matched on the git subcommand, so a fetch or pull that loses its wrapper is
# what fails — not the presence of the word `_to` somewhere nearby.
_mr_bare="$(grep -nE '^[[:space:]]*(elif )?git -C "\$d" (fetch|pull)' "$_MAINT_SH" || true)"
if [[ -z "$_mr_bare" ]]; then
  pass "maint: the zsh-plugin loop's git fetch/pull are _to-wrapped (bounded network)"
else
  fail "maint: the zsh-plugin loop has an UNWRAPPED git network call — a stalled remote holds the whole run for as long as it likes (#899 F1): ${_mr_bare//$'\n'/; }"
fi

# The step() inventory. Continuation lines are joined first: the neovim step puts its `_to` on
# the second line, and a per-line reading would call the file's longest-bounded step unbounded.
_mr_unbounded="$(awk '
  /^[[:space:]]*step "/ {
    acc = $0
    while (acc ~ /\\$/) { sub(/\\$/, "", acc); if ((getline nxt) > 0) acc = acc nxt; else break }
    if (match(acc, /step "[^"]*"/)) {
      lbl = substr(acc, RSTART + 6, RLENGTH - 7)
      rest = substr(acc, RSTART + RLENGTH)
      sub(/^[[:space:]]+/, "", rest)
      if (rest !~ /^_to[[:space:]]/) print lbl
    }
  }' "$_MAINT_SH")"
# ALLOWED to be unbounded, each for a reason that is not "nobody got to it":
#   zsh: byte-compile …  local CPU over a fixed file set — no network, and nothing to stall on
#   dotfiles: newest release
#                        bounds each of its own steps; a ceiling over the whole could land
#                        between moving the checkout and relinking it
#   system: refresh/upgrade/cleanup
#                        a privileged package-manager TRANSACTION. dpkg and rpm interrupted
#                        mid-transaction leave a half-configured system, so a ceiling here
#                        would trade a slow run for a broken box. Unbounded is the safe answer,
#                        and it is the reason this is an inventory rather than a blanket rule.
_mr_allowed="dotfiles: newest release
system: cleanup
system: refresh
system: upgrade
zsh: byte-compile fragments + plugins"
_mr_got="$(printf '%s\n' "$_mr_unbounded" | grep -v '^$' | sort || true)"
if [[ "$_mr_got" == "$_mr_allowed" ]]; then
  pass "maint: every step() that reaches the network has a ceiling; the unbounded ones are the declared five"
else
  fail "maint: the set of step() calls with no _to ceiling changed (#899 F4) — got '${_mr_got//$'\n'/, }', declared '${_mr_allowed//$'\n'/, }'. A new entry is a step that can block \`maint-run\` forever, on the tty arm through a grandchild holding the tee pipe; a missing one means this inventory needs updating with the reason."
fi
unset _mr_bare _mr_unbounded _mr_allowed _mr_got

# ── a TPM that a package manager owns is not a failed plugin ──────────────────
# TPM lists itself as a plugin and calls one installed only when `git remote` works in its
# folder. NixOS links it in from the read-only store, with no .git, so it tried to clone
# itself over the link and the step was a ✗ every day. Any OTHER failure has to stay a ✗.
hdr "maint runner: tmux plugins when TPM is not a git checkout"
_tp="$(mktemp -d "$SANDBOX/tpm.XXXXXX")"
mkdir -p "$_tp/.config/tmux/plugins/tpm/bin"
sed -n '/^TPM="/,/^fi$/p' "$_MAINT_SH" >"$_tp/tpm.bash"
printf '#!/bin/sh\ncat "$HOME/says"\nexit "$(cat "$HOME/rc")"\n' >"$_tp/.config/tmux/plugins/tpm/bin/install_plugins"
printf '#!/bin/sh\nexit 0\n' >"$_tp/.config/tmux/plugins/tpm/bin/update_plugins"
chmod +x "$_tp/.config/tmux/plugins/tpm/bin/"*
_tp_run() { # _tp_run <rc> <installer output> — prints the install step's rc, then its output
  printf '%s\n' "$1" >"$_tp/rc"
  printf '%s\n' "$2" >"$_tp/says"
  HOME="$_tp" MAINT_TPM_TIMEOUT=30 bash -c '
    _to() { shift; "$@"; }
    step() { [ "$1" = "tmux: install new plugins" ] || return 0; shift; o="$("$@" 2>&1)"; echo "rc=$?"; echo "$o"; }
    . "$1"' _ "$_tp/tpm.bash"
}
_tp_self='Installing "tpm"
  "tpm" download fail
Already installed "tmux-yank"'
if out="$(_tp_run 1 "$_tp_self")" && [[ "$out" == rc=0$'\n'*'Already installed "tmux-yank"'* ]]; then
  pass "maint: TPM failing to clone only itself, with no .git of its own, is not a ✗"
else
  fail "maint: a TPM owned by a package manager fails the tmux step on every run (got: ${out//$'\n'/ | })"
fi
if out="$(_tp_run 1 "$_tp_self"$'\n  "tmux-yank" download fail')" && [[ "$out" == rc=1$'\n'* ]] &&
  out="$(_tp_run 1 'FATAL: Tmux Plugin Manager not configured in tmux.conf')" && [[ "$out" == rc=1$'\n'* ]] &&
  out="$(_tp_run 124 "$_tp_self")" && [[ "$out" == rc=124$'\n'* ]]; then
  pass "maint: any other plugin failure, a TPM abort or a timeout is still a ✗"
else
  fail "maint: a real tmux plugin failure was hidden (got: ${out//$'\n'/ | })"
fi
mkdir "$_tp/.config/tmux/plugins/tpm/.git"
if out="$(_tp_run 1 "$_tp_self")" && [[ "$out" == rc=1$'\n'* ]]; then
  pass "maint: a TPM that IS a git checkout and cannot be read is still a ✗"
else
  fail "maint: a broken TPM checkout was hidden (got: ${out//$'\n'/ | })"
fi
unset _tp _tp_self out
unset -f _tp_run

# ── a record starts its own line, whatever the previous writer left (#919) ────
# step() pipes each command's RAW output into $LOG, and `echo` in log() emits a trailing
# newline but no leading one — so a step ending WITHOUT a newline swallowed the front of the
# next record. Observed on a live box as
#   `Successfully updated 1 registry.2026-09-07 12:17:26  ✓ neovim: …`
# Harmless for a ✓. For a ✗ it moves the ONLY record that anything failed out of column 0,
# where a timestamp-anchored scan and an operator's eye both miss it — and step() continues
# past failures with the process still exiting 0, so that line is the whole error contract.
#
# THE FIXTURE IS THE FAILING CASE, not the passing one: a command that prints without a
# trailing newline AND exits non-zero, so the record at risk is the ✗ rather than a ✓ nobody
# would miss. Both log() and step() are extracted from the SHIPPED runner (same block-
# boundary rule as the cases above), so deleting the guard changes the extracted text and
# reds this rather than quietly passing.
hdr "maint log records start their own line (#919)"
if sed -n '/^log() {/,/^}/p' "$_MAINT_SH" >"$_MRT/log.bash" && [[ -s "$_MRT/log.bash" ]] &&
  [[ -s "$_MRT/step.bash" ]]; then
  _nl_log="$_MRT/newline.log"
  : >"$_nl_log"
  bash -c '
      LOG="'"$_nl_log"'"
      . "'"$_MRT/log.bash"'"
      . "'"$_MRT/step.bash"'"
      step "trailing" sh -c "printf NO_NEWLINE; exit 3"
    ' >/dev/null 2>&1
  # The ✗ record must be findable the way anything reads a log: anchored at line start.
  if grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}[[:space:]]+✗ trailing' "$_nl_log"; then
    pass "maint: a ✗ record after newline-less output still starts its own line"
  else
    fail "maint: a ✗ record after newline-less output was appended to the previous line — a timestamp-anchored scan cannot see it (#919): $(tr '\n' '|' <"$_nl_log" | tail -c 200)"
  fi
  # The corruption signature itself: the step's output and a log record sharing one line.
  if grep -q 'NO_NEWLINE.*✗' "$_nl_log"; then
    fail "maint: the step's output and the ✗ record share a line (#919)"
  else
    pass "maint: a step's newline-less output does not absorb the next record"
  fi
  # …and the guard must not fire on the healthy path, or every run doubles its blank lines
  # and MAINT_LOG_KEEP starts trimming whitespace instead of history.
  : >"$_nl_log"
  bash -c '
      LOG="'"$_nl_log"'"
      . "'"$_MRT/log.bash"'"
      log "one"; log "two"
    ' >/dev/null 2>&1
  if [[ "$(grep -c '^$' "$_nl_log" || true)" == 0 ]]; then
    pass "maint: consecutive records insert no blank line (the guard is conditional)"
  else
    fail "maint: the newline guard fired on already-terminated output — every run would gain blank lines"
  fi
  unset _nl_log
else
  fail "maint: could not extract log()/step() from ${_MAINT_SH##*/}"
fi
# ── step() on a TTY: mirrors to the terminal, and still reports the COMMAND's rc ──────
# The other arm of the same function. `maint-run` is a foreground run, and a step that
# prints nothing for the tens of minutes a musl source build takes is indistinguishable
# from a wedged one — so the operator interrupts it and the build is lost. The tty arm
# exists to make that visible, and it needs a REAL terminal to enter, hence the pty.
#
# Four assertions, because the arm has four ways to be wrong and only the first is obvious:
# it can fail to mirror; it can lose the command's rc entirely; it can double-write $LOG;
# and — the subtle one — it can report `tee`'s status instead of the command's.
#
# That last one needs its own case, and a specific one. Under `pipefail` a plain `rc=$?`
# after the pipeline returns 7 for a step that exited 7, so a failing-step fixture cannot
# tell `${PIPESTATUS[0]}` from `$?` at all — it passes either way and proves nothing. The
# two diverge only when TEE fails and the COMMAND succeeds, which is the real-world case
# (a full disk, an unwritable $LOG): PIPESTATUS[0] correctly reports the step's own 0, while
# `$?` under pipefail reports tee's failure and blames the step for it. So the fourth case
# points $LOG at a directory to make tee fail, and asserts the successful step still logs ✓.
if have python3; then
  cat >"$_MRT/tty-harness.sh" <<HARNESS
LOG="$_MRT/tty.log"; : >"\$LOG"
log() { printf '%s\n' "\$*" >>"\$LOG"; }
. "$_MRT/step.bash"
step "mirror" sh -c 'echo MIRRORED; exit 7'
HARNESS
  python3 - "$_MRT" <<'PYPTY' >/dev/null 2>&1
import os, pty, sys
mrt = sys.argv[1]
buf = []
def rd(fd):
    d = os.read(fd, 1024)
    buf.append(d)
    return d
pty.spawn(["bash", mrt + "/tty-harness.sh"], rd)
open(mrt + "/pty.out", "wb").write(b"".join(buf))
PYPTY
  _tty_seen="$(tr -d '\r' <"$_MRT/pty.out" 2>/dev/null | grep -c '^MIRRORED$' || true)"
  _tty_logged="$(grep -c '^MIRRORED$' "$_MRT/tty.log" 2>/dev/null || true)"
  _tty_rc="$(grep -c 'rc=7' "$_MRT/tty.log" 2>/dev/null || true)"
  if [[ "${_tty_seen:-0}" -ge 1 ]]; then
    pass "maint: step() mirrors to the terminal when stdout is a tty"
  else
    fail "maint: step() mirrors to the terminal when stdout is a tty — nothing reached the pty"
  fi
  if [[ "${_tty_rc:-0}" -ge 1 ]]; then
    pass "maint: step() reports the command's rc on a tty (a failing step is logged as failed)"
  else
    fail "maint: step() reports the command's rc on a tty — rc=7 never logged"
  fi
  if [[ "${_tty_logged:-0}" == 1 ]]; then
    pass "maint: step()'s tty arm writes \$LOG exactly once (tee, not a second append)"
  else
    fail "maint: step()'s tty arm writes \$LOG exactly once — got ${_tty_logged:-0} copies"
  fi

  # The PIPESTATUS case proper: tee fails (its target is a DIRECTORY), the step succeeds.
  # `pipefail` is set here deliberately — it is set in the real runner, and it is exactly
  # what turns a naive `rc=$?` into a wrong answer.
  mkdir -p "$_MRT/unwritable"
  cat >"$_MRT/tee-harness.sh" <<HARNESS
set -o pipefail
LOG="$_MRT/unwritable"
OBS="$_MRT/tee.obs"; : >"\$OBS"
log() { printf '%s\n' "\$*" >>"\$OBS"; }
. "$_MRT/step.bash"
step "tee-fails" sh -c 'echo X; exit 0'
HARNESS
  python3 -c "
import os, pty, sys
pty.spawn(['bash', sys.argv[1]], lambda fd: os.read(fd, 1024))" "$_MRT/tee-harness.sh" >/dev/null 2>&1
  if grep -q '✓ tee-fails' "$_MRT/tee.obs" 2>/dev/null; then
    pass "maint: a step that SUCCEEDS is not blamed for a failing tee (PIPESTATUS, not \$?)"
  else
    fail "maint: a step that SUCCEEDS is not blamed for a failing tee — got '$(tr '\n' ' ' <"$_MRT/tee.obs" 2>/dev/null)'"
  fi
else
  skip "maint: step() tty arm (python3 not available — no pty to allocate)"
fi

# ── the neovim step reports the SESSION's outcome, not nvim's exit status (#829) ──────
# `nvim --headless` exits 0 when a `-c` command FAILS: the error goes to stderr and the
# process still succeeds. step() is not at fault — PIPESTATUS[0] is the right status to read
# — but the status it reads carried no information about whether anything ran. A box whose
# config aborts at load logged a green ✓ over a session that did nothing, indefinitely, and
# under the systemd timer nothing would ever surface it. So the arms record their failures and
# a final -c turns a non-empty record into a real rc via `:cq`.
#
# The argv under test is the SHIPPED one — extracted by sourcing the real step invocation with
# step/_to/nvim stubbed, so the stub captures exactly the arguments the runner passes. Building
# a hand-written copy here would let the two drift and prove nothing about what actually runs.
#
# The session itself is hermetic: `--clean` plus --cmd-injected stand-ins for the three arms
# (a Lazy command, a preloaded nvim-treesitter, a mason module + its command). No config, no
# network, no plugin manager. The negative case removes ONE stand-in — the Lazy command — which
# is precisely the live failure from the report, where lazy.nvim never loaded and `:Lazy! sync`
# did not exist.
hdr "maint neovim step: a session in which nothing ran is not a ✓ (#829)"
if have nvim; then
  if sed -n '/^  step "neovim: Lazy sync/,/^    "+qa!"$/p' "$_MAINT_SH" >"$_MRT/nvimstep.bash" &&
    [[ -s "$_MRT/nvimstep.bash" ]]; then
    # Capture the shipped argv. NUL-delimited so an argument containing whitespace (every
    # -c lua arm does) survives the round trip intact.
    bash -c '
      step() { shift; "$@"; }
      _to()  { shift; "$@"; }
      MAINT_NVIM_TIMEOUT=1
      nvim() { printf "%s\0" "$@" >"'"$_MRT/nvim.argv"'"; }
      . "'"$_MRT/nvimstep.bash"'"
    ' >/dev/null 2>&1
    # A read loop, NOT `mapfile -d ''` — mapfile is bash 4+ and macOS ships 2007's bash 3.2,
    # which the audit matrix runs (PORTABILITY.md §1; every other script here says so too).
    # `read -d ''` splits on the NUL the stub wrote, so an argument containing whitespace —
    # every -c lua arm does — still arrives as exactly one element.
    _nvargv=()
    if [[ -s "$_MRT/nvim.argv" ]]; then
      while IFS= read -r -d '' _nvarg; do _nvargv+=("$_nvarg"); done <"$_MRT/nvim.argv"
    fi
    unset _nvarg
    # Drop the leading --headless; this harness supplies its own flags. `${a[@]+"${a[@]}"}`,
    # not a bare `"${a[@]}"`: under `set -u` (set at the top of test-core.sh) bash 3.2 counts
    # an EMPTY array's expansion as unset and dies — the same rule 85-escalation.sh pins.
    # An empty argv is the capture having failed, which the ((${#_nvarms[@]} == 0)) arm below
    # reports properly; it must not take the whole run down first.
    _nvarms=()
    for _a in ${_nvargv[@]+"${_nvargv[@]}"}; do [[ "$_a" == "--headless" ]] && continue; _nvarms+=("$_a"); done

    # The three stand-ins, as --cmd (they must exist BEFORE the -c arms run).
    _ts_stub='lua package.preload["nvim-treesitter"] = function() return { update = function() return { wait = function() end } end } end; package.preload["nvim-treesitter.config"] = function() return { get_installed = function() return {} end } end; package.preload["mason"] = function() return {} end'
    _lazy_stub='command! -bang -nargs=* Lazy echo ""'
    _mason_stub='command! MasonUpdate echo ""'

    if ((${#_nvarms[@]} == 0)); then
      fail "maint: could not capture the neovim step's argv from ${_MAINT_SH##*/}"
    else
      # Positive: every arm can run → the step must succeed, or the fix would red every
      # healthy box and get reverted.
      nvim --clean --headless \
        --cmd "$_ts_stub" --cmd "$_lazy_stub" --cmd "$_mason_stub" \
        "${_nvarms[@]}" >/dev/null 2>&1
      _nv_ok=$?
      # Negative: no :Lazy command — the reported failure exactly. nvim still exits 0 on its
      # own; only the sentinel makes this visible.
      nvim --clean --headless \
        --cmd "$_ts_stub" --cmd "$_mason_stub" \
        "${_nvarms[@]}" >/dev/null 2>&1
      _nv_bad=$?

      # Negative: a parser does not build. nvim-treesitter raises nothing; its task returns false.
      _ts_bad='lua package.preload["nvim-treesitter"] = function() return { update = function() return { wait = function() return false end } end } end; package.preload["nvim-treesitter.parsers"] = function() return { vimdoc = { install_info = {} } } end; package.preload["nvim-treesitter.config"] = function() return { get_installed = function() return { "vimdoc" } end, norm_languages = function(l) return l end, get_install_dir = function() return vim.env._MRT_INFO end } end; package.preload["mason"] = function() return {} end'
      mkdir -p "$_MRT/parser-info"
      : >"$_MRT/parser-info/vimdoc.revision"
      export _MRT_INFO="$_MRT/parser-info"
      nvim --clean --headless \
        --cmd "$_ts_bad" --cmd "$_lazy_stub" --cmd "$_mason_stub" \
        "${_nvarms[@]}" >"$_MRT/nvim-parser.out" 2>&1
      _nv_parser=$?
      if ((_nv_parser != 0)) && grep -q 'TSUpdate: a parser did not build' "$_MRT/nvim-parser.out"; then
        pass "maint: a parser that did not build fails the neovim step"
      else
        fail "maint: a parser that did not build is reported as a success (rc=$_nv_parser)"
      fi

      # A half-installed parser (no .revision file) makes the real update() throw, so it must be
      # reinstalled BEFORE the update — and only it, never the healthy ones. So must one it NEEDS
      # (c here), but not a language that is only rules (ecma), which never has that file.
      # sql is one the config adds itself, through User TSUpdate.
      _ts_half='lua local log = function(s) local f = io.open(vim.env._MRT_INFO .. "/calls", "a"); f:write(s .. "\n"); f:close() end; local task = { wait = function() return true end }; package.preload["nvim-treesitter"] = function() return { install = function(l, o) log("install " .. table.concat(l, ",") .. " " .. tostring(o.force)); return task end, update = function(l) log("update " .. table.concat(l, ",")); return task end } end; package.preload["nvim-treesitter.parsers"] = function() local p = { install_info = {} }; return { vimdoc = p, c = p, ecma = {} } end; vim.api.nvim_create_autocmd("User", { pattern = "TSUpdate", callback = function() require("nvim-treesitter.parsers").sql = { install_info = {} } end }); package.preload["nvim-treesitter.config"] = function() return { get_installed = function() return { "vimdoc", "sql" } end, norm_languages = function() return { "vimdoc", "sql", "c", "ecma" } end, get_install_dir = function() return vim.env._MRT_INFO end } end; package.preload["mason"] = function() return {} end'
      nvim --clean --headless \
        --cmd "$_ts_half" --cmd "$_lazy_stub" --cmd "$_mason_stub" \
        "${_nvarms[@]}" >/dev/null 2>&1
      _nv_half=$?
      if ((_nv_half == 0)) && [[ "$(cat "$_MRT/parser-info/calls" 2>/dev/null)" == $'install sql,c true\nupdate vimdoc,sql' ]]; then
        pass "maint: a half-installed parser, or one it needs, is reinstalled before the update"
      else
        fail "maint: a half-installed parser is not repaired first (rc=$_nv_half)"
      fi
      unset _MRT_INFO

      # A build NOBODY waits for (the editor config starts one per missing parser) must be over
      # before nvim quits, or its compiler outlives the run. The stub starts one the same way and
      # names it tree-sitter, since what a real child is called differs by OS.
      _ts_left='lua vim.api.nvim_get_proc = function() return { name = "tree-sitter" } end; package.preload["nvim-treesitter"] = function() vim.system({ "sh", "-c", vim.env._MRT_BUILD }); return {} end; package.preload["nvim-treesitter.config"] = function() return { get_installed = function() return {} end } end; package.preload["mason"] = function() return {} end'
      env -u CFLAGS _MRT_BUILD='sleep 1; printf %s "$CFLAGS" >"$_MRT_OUT"' _MRT_OUT="$_MRT/built" \
        nvim --clean --headless \
        --cmd "$_ts_left" --cmd "$_lazy_stub" --cmd "$_mason_stub" \
        "${_nvarms[@]}" >/dev/null 2>&1
      _nv_left=$?
      if ((_nv_left == 0)) && [[ "$(cat "$_MRT/built" 2>/dev/null)" == "-O2" ]]; then
        pass "maint: neovim waits for a parser build it was not told about, and builds without -Wall"
      else
        fail "maint: neovim quit over a running parser build, or built without CFLAGS (rc=$_nv_left)"
      fi

      # Out of time: the build is stopped, and so is what IT started (tree-sitter's compiler).
      MAINT_TS_TIMEOUT=1 _MRT_BUILD='sleep 60 & echo $! >"$_MRT_OUT"; wait' _MRT_OUT="$_MRT/cc.pid" \
        nvim --clean --headless \
        --cmd "$_ts_left" --cmd "$_lazy_stub" --cmd "$_mason_stub" \
        "${_nvarms[@]}" >"$_MRT/nvim-slow.out" 2>&1
      _nv_slow=$?
      _cc_pid="$(cat "$_MRT/cc.pid" 2>/dev/null)"
      if ((_nv_slow != 0)) && grep -q 'parser builds: still building after 1s, stopped' "$_MRT/nvim-slow.out" &&
        [[ -n "$_cc_pid" ]] && ! kill -0 "$_cc_pid" 2>/dev/null; then
        pass "maint: a parser build that runs out of time is stopped, with its compiler"
      else
        fail "maint: a slow parser build is left running or not reported (rc=$_nv_slow)"
        [[ -n "$_cc_pid" ]] && kill "$_cc_pid" 2>/dev/null
      fi

      if ((_nv_ok == 0)); then
        pass "maint: the neovim step still exits 0 when every arm runs"
      else
        fail "maint: the neovim step must exit 0 when every arm runs — got rc=$_nv_ok"
      fi
      if ((_nv_bad != 0)); then
        pass "maint: a neovim arm that FAILED exits non-zero (no ✓ over a session that did nothing)"
      else
        fail "maint: a failing neovim arm still exits 0 — the false ✓ of #829 is back"
      fi
    fi
  else
    fail "maint: could not extract the neovim step from ${_MAINT_SH##*/}"
  fi
else
  skip "maint: neovim step outcome (nvim not available)"
fi

# FreeBSD's timeout waits for everything the command left running unless told --foreground;
# every other userland must not get the flag (busybox has none, and GNU's changes who is
# killed). Both runners carry their own _to, so both are driven.
for _mf in "$_MAINT_SH" "${_MAINT_SH%/*}/dotfiles-release.sh"; do
  sed -n '/^_to() {/,/^}/p' "$_mf" >"$_MRT/to-os.bash"
  # shellcheck disable=SC2016  # the inner bash expands these
  _mf_got="$(bash -c '
    have() { command -v "$1" >/dev/null 2>&1; }
    timeout() { printf "%s;" "$*"; }
    . "$1"
    OSTYPE=freebsd15.2; _to 5 cmd arg
    OSTYPE=linux-gnu; _to 5 cmd arg' _ "$_MRT/to-os.bash" 2>&1)"
  if [[ "$_mf_got" == "--foreground 5 cmd arg;5 cmd arg;" ]]; then
    pass "maint: ${_mf##*/} waits for the command alone on FreeBSD (timeout --foreground)"
  else
    fail "maint: ${_mf##*/} _to called timeout as '$_mf_got'"
  fi
done
unset _mf _mf_got

# A package probe that TIMES OUT must leave the -1 "we don't know" sentinel, not 0.
# The old chain was `count=$(_to … <mgr> | grep -c …)`: when timeout SIGTERMs a stalled
# manager there is no output, grep prints 0, and grep's non-zero status — the pipeline's —
# is discarded by the assignment. So the daily log asserted "0 upgradable" (an up-to-date
# box) on exactly the failure the timeout was added to survive, and the sentinel two lines
# above the chain could never fire. This drives the REAL _to and _pkgcount_decl (only the
# declaration reader is stubbed — the point is the status `timeout` itself reports) against a
# manager that stalls forever,
# with the bound turned down to 1s so the case costs about a second.
#
# That status is NOT one number across the fleet, which is why the observed rc is carried
# into the failure message: GNU coreutils reports expiry as 124, while BUSYBOX reports its
# SIGTERM as 143. A 124-only gate passed everywhere except Alpine, where this case caught it
# reporting a stalled manager as 0 — so if a future userland picks a third spelling, the
# failure here names it instead of just saying "want -1".
#
# The stall stub is a REAL EXECUTABLE named `brew`, not a shell function: `timeout` execs its
# argument, so it cannot run a function (it would fail 127 and the case would pass for the
# wrong reason). `exec sleep` so the stub process IS the sleep and takes the SIGTERM directly
# instead of orphaning a 30s child. The declaration names it as the count verb, so this is
# the path a real box takes on any host.
if have timeout; then
  printf '#!/bin/sh\nexec sleep 30\n' >"$_MRT/bin/brew"
  chmod +x "$_MRT/bin/brew"
  sed -n '/^_to() {/,/^}/p' "$_MAINT_SH" >"$_MRT/to.bash"
  if [[ -s "$_MRT/to.bash" && -s "$_MRT/pkgcount.bash" && -s "$_MRT/count.bash" ]]; then
    if out="$(bash -c '
        PATH="'"$_MRT/bin"'":$PATH
        have() { command -v "$1" >/dev/null 2>&1; }
        cap_declared() { return 0; }
        cap() { [ "$1" = PKG_COUNT_PENDING ] && printf "brew outdated --quiet"; return 0; }
        . "'"$_MRT/to.bash"'"
        . "'"$_MRT/pkgcount.bash"'"
        MAINT_PKGCOUNT_TIMEOUT=1
        . "'"$_MRT/count.bash"'" >/dev/null 2>&1
        # The raw status too, so a userland whose timeout reports neither 124 nor 128+n is
        # named by the failure rather than merely disagreeing with it.
        _to 1 brew >/dev/null 2>&1
        printf "%s %s\n" "$count" "$?"
      ' 2>/dev/null)" && [[ "${out%% *}" == -1 ]]; then
      pass "maint: a timed-out package probe reports the -1 sentinel, not 0 upgradable (timeout rc=${out##* })"
    else
      fail "maint: a timed-out package probe reports count='${out%% *}' at timeout rc=${out##* } (want count -1 — 0 would log the box as up to date)"
    fi
  else
    fail "maint: could not extract _to/_pkgcount_decl from ${_MAINT_SH##*/}"
  fi
else
  skip "maint timed-out package probe (no \`timeout\` — _to runs the command unbounded)"
fi

# …and pin the BUSYBOX spelling on EVERY host, not just the Alpine leg of the matrix. The
# case above asserts whatever the local timeout happens to report, so on a GNU box it only
# ever proves the 124 arm — which is exactly how a 124-only gate reached CI green here and
# red on Alpine. A fake `timeout` that exits 143 (128+SIGTERM, busybox's spelling) makes the
# other arm deterministic and instant: no sleeping, and `brew` succeeds immediately, so the
# ONLY thing that can produce -1 is _pkgcount_decl reading the wrapper's status.
printf '#!/bin/sh\nexit 143\n' >"$_MRT/bin/timeout"
printf '#!/bin/sh\nexit 0\n' >"$_MRT/bin/brew"
chmod +x "$_MRT/bin/timeout" "$_MRT/bin/brew"
sed -n '/^_to() {/,/^}/p' "$_MAINT_SH" >"$_MRT/to.bash"
if [[ -s "$_MRT/to.bash" && -s "$_MRT/pkgcount.bash" && -s "$_MRT/count.bash" ]]; then
  if out="$(bash -c '
      PATH="'"$_MRT/bin"'":$PATH
      have() { command -v "$1" >/dev/null 2>&1; }
      cap_declared() { return 0; }
      cap() { [ "$1" = PKG_COUNT_PENDING ] && printf "brew outdated --quiet"; return 0; }
      . "'"$_MRT/to.bash"'"
      . "'"$_MRT/pkgcount.bash"'"
      MAINT_PKGCOUNT_TIMEOUT=1
      . "'"$_MRT/count.bash"'" >/dev/null 2>&1
      printf "%s\n" "$count"
    ' 2>/dev/null)" && [[ "$out" == -1 ]]; then
    pass "maint: a busybox-style timeout (143, not 124) also reports the -1 sentinel"
  else
    fail "maint: a busybox-style timeout (143) reports '${out:-}' (want -1 — this is the Alpine regression)"
  fi
else
  fail "maint: could not extract _to/_pkgcount_decl from ${_MAINT_SH##*/}"
fi
rm -f "$_MRT/bin/timeout" "$_MRT/bin/brew"

# ── the staged host: MAINT_UNATTENDED_UPGRADE under atomic is STAGE ONLY (#1049) ──
# docs/archive/NON-MUTABLE-HOST-PROPOSAL.md §4.2: on bootc the runner's unattended `rpm-ostree upgrade`
# stages a deployment and PKG_APPLY (a reboot) makes it live. The runner PRINTS that verb
# and never runs it, and the STAGED question (PKG_APPLY_PENDING, asked AFTER the apply so
# the deployment it just queued is seen) lands in the nudge cache as lines 3–4, the shape
# zsh/60-update.zsh writes. Both pieces are extracted from the shipped runner by the same
# block-boundary rule the count chain uses; `cap` is the fixture, `step` and `log` record.
hdr "maint runner: the staged host (#1049)"
sed -n '/^_pkg_apply_pending_write() {/,/^}/p' "$_MAINT_SH" >"$_MRT/apw.bash"
sed -n '/^if \[\[ "\$MAINT_SYSTEM_UPGRADE" == 1 \]\]/,/^fi$/p' "$_MAINT_SH" >"$_MRT/apply.bash"
sed -n '/^_priv_decl() {/,/^}/p' "$_MAINT_SH" >"$_MRT/priv.bash"
if [[ -s "$_MRT/apw.bash" && -s "$_MRT/apply.bash" && -s "$_MRT/priv.bash" ]]; then
  # _mr_stg <staged-rc> <cache-body> <cap-case-arms> → runs _pkg_apply_pending_write with a
  # rpm-ostree stub exiting <staged-rc>; prints the log lines, then `---`, then the cache.
  _mr_stg() {
    printf '#!/bin/sh\nexit %s\n' "$1" >"$_MRT/bin/rpm-ostree"
    chmod +x "$_MRT/bin/rpm-ostree"
    printf '%b' "$2" >"$_MRT/pkg-cache"
    bash -c '
      PATH="'"$_MRT/bin"'":$PATH
      PKG_CACHE="'"$_MRT/pkg-cache"'"; MAINT_PKGCOUNT_TIMEOUT=5
      _to() { shift; "$@"; }
      log() { printf "%s\n" "$*"; }
      cap() { case "$1" in '"$3"' esac; return 0; }
      . "'"$_MRT/apw.bash"'"
      _pkg_apply_pending_write
      echo ---
      cat "$PKG_CACHE"
    ' 2>/dev/null
  }
  _mr_atomic='PKG_APPLY_PENDING) printf "rpm-ostree status --pending-exit-77";; PKG_APPLY_PENDING_EXIT) printf 77;; PKG_APPLY) printf "sudo systemctl reboot";;'
  # Line 4 is the boot id, EMPTY on a host with no /proc (the macOS leg) — and `$(…)` strips
  # the trailing newlines, so the pattern ends at the verdict and must not demand a line 4.
  out="$(_mr_stg 77 '-1\n1700000000\n' "$_mr_atomic")"
  if [[ "$out" == *"update STAGED — reboot to apply (never run by this runner): sudo systemctl reboot"* &&
    "${out#*---}" == $'\n-1\n1700000000\nstaged'* ]]; then
    pass "maint: a staged deployment (rc 77 = PKG_APPLY_PENDING_EXIT) writes 'staged' as cache line 3 and logs the reboot verb"
  else
    fail "maint: staged verdict — got: ${out//$'\n'/ | }"
  fi
  out="$(_mr_stg 0 '-1\n1700000000\n' "$_mr_atomic")"
  if [[ "$out" == *"nothing staged"* && "${out#*---}" == $'\n-1\n1700000000\nidle'* ]]; then
    pass "maint: an idle host writes 'idle' as cache line 3, keeping the count and epoch"
  else
    fail "maint: idle verdict — got: ${out//$'\n'/ | }"
  fi
  # Undeclared = the nine mutable repos: the cache keeps its two lines, nothing is logged.
  out="$(_mr_stg 0 '3\n1700000000\n' 'PKG_COUNT_PENDING) printf "brew outdated";;')"
  if [[ "${out#*---}" == $'\n3\n1700000000' && "$out" != *staged* ]]; then
    pass "maint: no PKG_APPLY_PENDING declared → the two-line cache is untouched and nothing is logged"
  else
    fail "maint: undeclared staged probe changed the cache — got: ${out//$'\n'/ | }"
  fi
  # A probe the ceiling killed did not answer: no verdict is written (a stalled probe must
  # not assert idle), the two lines stay, and the log says UNAVAILABLE. Same busybox 143
  # spelling the count chain is pinned on.
  printf '#!/bin/sh\nexit 143\n' >"$_MRT/bin/timeout"
  chmod +x "$_MRT/bin/timeout"
  out="$(printf '#!/bin/sh\nexit 0\n' >"$_MRT/bin/rpm-ostree"; chmod +x "$_MRT/bin/rpm-ostree"; printf -- '-1\n1700000000\n' >"$_MRT/pkg-cache"; bash -c '
      PATH="'"$_MRT/bin"'":$PATH
      PKG_CACHE="'"$_MRT/pkg-cache"'"; MAINT_PKGCOUNT_TIMEOUT=1
      have() { command -v "$1" >/dev/null 2>&1; }
      log() { printf "%s\n" "$*"; }
      cap() { case "$1" in '"$_mr_atomic"' esac; return 0; }
      . "'"$_MRT/to.bash"'"
      . "'"$_MRT/apw.bash"'"
      _pkg_apply_pending_write
      echo ---
      cat "$PKG_CACHE"
    ' 2>/dev/null)"
  rm -f "$_MRT/bin/timeout"
  if [[ "$out" == *"staged-state probe UNAVAILABLE"* && "${out#*---}" == $'\n-1\n1700000000' ]]; then
    pass "maint: a timed-out staged probe (143) writes no verdict and logs UNAVAILABLE"
  else
    fail "maint: timed-out staged probe — got: ${out//$'\n'/ | }"
  fi
  # The apply block: under atomic the declared upgrade runs (through sudo -n, as ever) and the
  # log carries the stage-only line; the reboot verb is printed and never handed to step().
  _mr_apply() { # _mr_apply <cap-case-arms>
    bash -c '
      set -u
      MAINT_SYSTEM_UPGRADE=1
      log() { printf "LOG: %s\n" "$*"; }
      step() { printf "STEP: %s\n" "$*"; }
      cap_declared() { return 0; }
      cap() { case "$1" in '"$1"' esac; return 0; }
      . "'"$_MRT/priv.bash"'"
      . "'"$_MRT/apply.bash"'"
    ' 2>/dev/null
  }
  out="$(_mr_apply 'MAINT_UNATTENDED_UPGRADE) printf 1;; PKG_UPGRADE) printf "sudo rpm-ostree upgrade";; PROVISIONER) printf atomic;; PKG_APPLY) printf "sudo systemctl reboot";;')"
  # "Never a step" is asserted on the STEP lines alone — a glob over the whole transcript
  # would span from the upgrade step into the log line that names the reboot verb.
  _mr_steps="$(printf '%s\n' "$out" | grep '^STEP:' || true)"
  if [[ "$out" == *"STEP: system: upgrade sudo -n rpm-ostree upgrade"*"staged — reboot to apply (never run by this runner): sudo systemctl reboot"* &&
    "$_mr_steps" != *systemctl* ]]; then
    pass "maint: MAINT_UNATTENDED_UPGRADE under atomic stages only — the reboot verb is logged, never a step"
  else
    fail "maint: atomic apply — got: ${out//$'\n'/ | }"
  fi
  out="$(_mr_apply 'MAINT_UNATTENDED_UPGRADE) printf 1;; PKG_UPGRADE) printf "sudo nixos-rebuild switch --upgrade";; PROVISIONER) printf declarative;;')"
  if [[ "$out" == *"STEP: system: upgrade sudo -n nixos-rebuild switch --upgrade"* && "$out" != *staged* ]]; then
    pass "maint: MAINT_UNATTENDED_UPGRADE under declarative is the mutable path (nixos-rebuild activates; no staged line)"
  else
    fail "maint: declarative apply — got: ${out//$'\n'/ | }"
  fi
  # The order is a contract: the sudo rule (55-maint.zsh, _maint_sudo_rule) allows these words.
  out="$(_mr_apply 'MAINT_UNATTENDED_UPGRADE) printf 1;; PKG_UPGRADE) printf "sudo apt-get full-upgrade";; PKG_ASSUME_YES) printf -- -y;; PKG_UNATTENDED_ARGS) printf -- "-o A::B=c";;')"
  if [[ "$out" == *"STEP: system: upgrade sudo -n apt-get full-upgrade -o A::B=c -y"* ]]; then
    pass "maint: PKG_UNATTENDED_ARGS go between the upgrade verb and its assume-yes flag"
  else
    fail "maint: unattended arguments — got: ${out//$'\n'/ | }"
  fi
  unset _mr_atomic _mr_steps
else
  fail "maint: could not extract _pkg_apply_pending_write / the apply block / _priv_decl from ${_MAINT_SH##*/}"
fi

# update.zsh: the first-run welcome (U2 — the cheat-sheet discoverability hint) must
# greet EXACTLY ONCE per machine. Drive _core_welcome directly (the TTY gate lives at
# its call site, so a captured run can exercise the greet+sentinel logic): first call
# prints the `core` front-door pointer and persists the sentinel; a second call is silent.
# An isolated XDG_STATE_HOME keeps the sentinel out of the shared sandbox.
ucheck "update: _core_welcome greets once, then the sentinel silences it" \
  "source '$UPD'; o1=\$(_core_welcome); [[ \$o1 == *\"run 'core'\"* ]] || exit 1; [[ -e \$XDG_STATE_HOME/dotfiles-core/.welcomed ]] || exit 1; o2=\$(_core_welcome); [[ -z \$o2 ]]" \
  XDG_STATE_HOME="$SANDBOX/welcome-once" NO_COLOR=1 UPDATE_CHECK_ENABLED=0 CORE_WELCOME=0
# …and the startup hook stays SILENT without an interactive tty (captured/piped/CI):
# sourcing update.zsh prints no greet and writes no sentinel, so it never spams logs.
ucheck "update: welcome stays silent (no greet, no sentinel) without a tty" \
  "o=\$(source '$UPD'); [[ \$o != *'dotfiles Core loaded'* && ! -e \$XDG_STATE_HOME/dotfiles-core/.welcomed ]]" \
  XDG_STATE_HOME="$SANDBOX/welcome-notty" NO_COLOR=1 UPDATE_CHECK_ENABLED=0 CORE_WELCOME=1

# completions (U3 / DERIVED regression gate): every first-party PUBLIC verb must have a
# #compdef that compinit resolves off the vendored fpath dir — a missing/typo'd tag
# means no tab-completion for that command across all nine repos, with nothing else to
# catch it. The verb set is DERIVED from the source (top-level functions whose names
# don't start with `_`, Core's private-helper convention) minus an explicit allowlist
# of public-but-non-completable functions: the zsh-vi-mode init HOOK, the git-alias
# helpers, and the internal plugin updater — none are user verbs. So a NEW verb shipped
# WITHOUT a completion now FAILS here — the regression the OLD hardcoded list couldn't
# catch (it silently omitted update-check + opssh, which had no completion at all). This
# mirrors audit-core.sh's META_ALLOWLIST pattern: derive from the tree, exempt by name.
# `cheat` (alias → core-help) is appended so the aliased #compdef tag is exercised too.
COMP_ALLOWLIST=" git_main_branch git_current_branch zvm_after_init zplugin-update "
COMP_VERBS=()
while IFS= read -r _v; do
  case " $COMP_ALLOWLIST " in *" $_v "*) continue ;; esac
  COMP_VERBS+=("$_v")
done < <(grep -rhoE '^(function[[:space:]]+)?[A-Za-z][A-Za-z0-9_-]*\(\)|^function[[:space:]]+[A-Za-z][A-Za-z0-9_-]*[[:space:]]*\{' "$HERE"/zsh/*.zsh |
  sed -E 's/^function[[:space:]]+//; s/\(\).*//; s/[[:space:]]*\{.*//' |
  grep -vE '^_' | sort -u)
COMP_VERBS+=(cheat)
ucheck "completions: every first-party verb has a compinit-resolved completion (derived)" \
  "fpath=('$HERE/zsh/completions' \$fpath); autoload -Uz compinit && compinit -u -d '$SANDBOX/zcd-comp' >/dev/null 2>&1; for c in ${COMP_VERBS[*]}; do [[ -n \${_comps[\$c]:-} ]] || { print \"no completion registered for: \$c\"; exit 1; }; done"

# core-help coverage: the cheat sheet is a HAND-MAINTAINED rows=() array — so a new
# verb is trivially forgotten and the one discoverability surface silently drifts from
# reality, with nothing to catch it across nine repos. Derive the public-verb set from the
# source (same technique as the completion gate above), then assert each appears in the
# RENDERED core-help output (rows OR the footer line, where the op/health/front-door verbs
# live). `cheat` is the alias and `core` is the dispatcher whose own help IS the sheet —
# both exempt. A verb shipped without a sheet entry now FAILS here. ui.zsh + functions.zsh
# are sourced so core-help renders; NO_COLOR keeps the match on plain text.
HELP_ALLOWLIST=" $COMP_ALLOWLIST cheat core "
HELP_VERBS=()
for _v in "${COMP_VERBS[@]}"; do
  case "$HELP_ALLOWLIST" in *" $_v "*) continue ;; esac
  HELP_VERBS+=("$_v")
done
ucheck "core-help lists every first-party verb (derived coverage gate)" \
  "source '$UI'; source '$FN'; sheet=\$(COLUMNS=200 core-help 2>&1); for v in ${HELP_VERBS[*]}; do [[ \" \$sheet \" == *\" \$v \"* || \$sheet == *\"\$v \"* || \$sheet == *\" \$v\"* ]] || { print \"verb missing from core-help: \$v\"; exit 1; }; done" \
  NO_COLOR=1

# completion ↔ source flag drift: the coverage test above proves a completion EXISTS;
# this proves its FLAGS still match the verb. Every long flag a flag-bearing completion
# advertises must still be mentioned in the verb's zsh source — so removing `--dry-run`
# from `up` (or renaming `--local`) without updating its #compdef now FAILS here instead
# of silently shipping a completion that offers a flag the verb rejects to all nine repos.
# Pure sed+grep (busybox-safe); comment lines in the completion are stripped first.
