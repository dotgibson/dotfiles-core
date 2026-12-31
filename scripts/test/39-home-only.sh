# scripts/test/39-home-only.sh — the home-folder install: bootstrap.sh --home-only
# ──────────────────────────────────────────────────────────────────────────────
# A SOURCED FRAGMENT of scripts/test-core.sh, not a standalone script: it runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh.
#
# WHAT IT PINS. The promise is "nothing outside $HOME, and no password prompt, ever", so a
# fake sudo, doas and chsh stand first on PATH and log every call: the log must stay empty.
# Around it, the behaviour a second run depends on: it is remembered, it upgrades what it
# installed, and it leaves everybody else's copies alone. And --home-remove puts the home folder
# back as it was. Offline: file:// fixture tables.

# The single-quoted bodies are fixture text, expanded by the child.
# shellcheck disable=SC2016

hdr "home-tools table shape (lib/home-tools.tsv)"
_ho_bad="$(awk -F'\t' '
  FNR == 1 { file++ }
  /^#/ || NF == 0 { next }
  file == 1 && NF != 7 && NF != 8           { print FNR": expected 7 or 8 tab-separated fields, got "NF; next }
  file == 1 && $3 !~ /^(x86_64|aarch64)$/   { print FNR": arch "$3 }
  file == 1 && $4 !~ /^(any|gnu)$/          { print FNR": libc "$4 }
  file == 1 && $6 !~ /^[0-9a-f]{64}$/       { print FNR": sha256 is not 64 hex" }
  file == 1 && $7 !~ /^https:\/\/github\.com\// { print FNR": url is not a github.com release asset" }
  file == 1 && NF == 8 && $8 !~ /^[0-9]+(\.[0-9]+)+$/ { print FNR": min "$8 }
  { key = $1 "|" $3; if (key in seen) print FNR": second row for "$1" "$3; seen[key] = 1 }
' "$HERE/lib/home-tools.tsv" "$HERE/lib/tool-assets.tsv")"
if [[ -z "$_ho_bad" ]]; then
  pass "every row is well formed, and no tool is pinned in both tables"
else
  fail "lib/home-tools.tsv rows are malformed: $_ho_bad"
fi

hdr "bootstrap.sh --home-only (fixture OS repo, file:// tools)"
if [[ "$(uname -s)" != Linux ]]; then
  _ho_out="$(HOME="$SANDBOX" DOTFILES="$SANDBOX" BOOTSTRAP_OS=fixture bash -c '
    . "$1/lib/bootstrap-lib.sh"; blib_main --home-only' _ "$HERE" 2>&1)" && _ho_rc=0 || _ho_rc=$?
  if [[ $_ho_rc -eq 2 && "$_ho_out" == *"Linux builds"* ]]; then
    pass "--home-only is refused off Linux: its pinned tools are Linux builds"
  else
    fail "--home-only off Linux (rc=$_ho_rc): $_ho_out"
  fi
elif ! have git || ! have curl || ! have tar || ! have zsh; then
  skip "bootstrap.sh --home-only: needs git, curl, tar and zsh"
else
  HO="$SANDBOX/homeonly"
  mkdir -p "$HO/repo/core" "$HO/repo/os" "$HO/sys" "$HO/pkg"
  # Copied, as in 37-bootstrap-driver.sh: blib_link_core chmods what it links.
  for _ho_d in zsh nvim tmux vim git starship lazygit mise jujutsu atuin tealdeer sesh ssh bin lib; do
    [[ -e "$HERE/$_ho_d" ]] && cp -R "$HERE/$_ho_d" "$HO/repo/core/$_ho_d"
  done
  printf '# fixture OS layer\n' >"$HO/repo/os/fixture.zsh"
  printf 'PKG_UPGRADE=sudo fixture-upgrade\n' >"$HO/repo/os/fixture.capabilities"
  cat >"$HO/repo/bootstrap.sh" <<'FIX'
#!/usr/bin/env bash
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
source "$DOTFILES/core/lib/ux.sh"
source "$DOTFILES/core/lib/bootstrap-lib.sh"
BOOTSTRAP_NAME=Fixture
[[ "${FIX_ROLE:-0}" != 0 ]] && BOOTSTRAP_ROLE=defense || BOOTSTRAP_OS=fixture
bootstrap_provision() { echo PROVISIONED; sudo true; }
bootstrap_desktop() { echo DESKTOP; }
# A repo that picks its declaration in a hook, and one that forgets to ask about links-only.
bootstrap_wire_post_loader() {
  blib_link "$DOTFILES/os/fixture.capabilities" "$CONFIG/zsh/os.capabilities"
  _blib_priv tee /etc/fixture </dev/null || true
}
blib_main "$@"
FIX
  for _ho_d in sudo doas chsh; do
    printf '#!/bin/sh\necho "%s $*" >>"%s/priv.log"\n' "$_ho_d" "$HO" >"$HO/sys/$_ho_d"
    chmod +x "$HO/sys/$_ho_d"
  done
  _ho_arch="$(uname -m)"
  [[ "$_ho_arch" == arm64 ]] && _ho_arch=aarch64

  # _ho_asset <tool> <version> <body> — build an asset; prints "<sha>\t<url>".
  _ho_asset() {
    local d="$HO/pkg/$1-$2"
    mkdir -p "$d/bin"
    printf '#!/bin/sh\n%s\n' "$3" >"$d/bin/$1"
    tar -czf "$d.tar.gz" -C "$HO/pkg" "$1-$2"
    printf '%s\tfile://%s.tar.gz' "$( (sha256sum "$d.tar.gz" 2>/dev/null || shasum -a 256 "$d.tar.gz") | cut -d' ' -f1)" "$d"
  }
  # _ho_table <version> — the fixture table with every tool at <version>.
  _ho_table() {
    local n
    printf '# none\n' >"$HO/empty.tsv"
    {
      for n in hoflat hosys; do
        printf '%s\t%s\t%s\tany\t%s\t%s\n' "$n" "$1" "$_ho_arch" "$n" "$(_ho_asset "$n" "$1" "echo $n $1")"
      done
      printf 'hotree\t%s\t%s\tany\t@bin/hotree\t%s\n' "$1" "$_ho_arch" "$(_ho_asset hotree "$1" "echo hotree $1")"
      printf 'hoold\t%s\t%s\tany\thoold\t%s\t1.5.0\n' "$1" "$_ho_arch" "$(_ho_asset hoold "$1" "echo hoold $1")"
      printf 'hodead\t%s\t%s\tany\thodead\t%s\n' "$1" "$_ho_arch" \
        "$(_ho_asset hodead "$1" 'echo "libc.so.6: version GLIBC_9.9 not found" >&2; exit 1')"
    } >"$HO/tools.tsv"
  }
  # The system's own copies: hosys is fine as it is, hoold is older than the row's minimum.
  printf '#!/bin/sh\necho hosys 0.1.0\n' >"$HO/sys/hosys"
  printf '#!/bin/sh\necho hoold 1.4.9\n' >"$HO/sys/hoold"
  chmod +x "$HO/sys/hosys" "$HO/sys/hoold"

  _ho_fresh() { # <home> — tpm present, so no case clones anything
    rm -rf "${HO:?}/$1" && mkdir -p "$HO/$1/.config/tmux/plugins/tpm"
    printf '# mine\n' >"$HO/$1/.bashrc"
  }
  _ho_run() { # <home> <args…> — sets HO_OUT / HO_RC
    local home="$HO/$1"; shift
    HO_OUT="$(cd "$HO/repo" && env -u XDG_CONFIG_HOME -u XDG_STATE_HOME -u XDG_DATA_HOME -u BLIB_SU \
      -u GOBIN -u GOPATH -u CARGO_HOME -u MISE_DATA_DIR HOME="$home" PATH="$HO/sys:$PATH" \
      BLIB_HOME_TOOLS="$HO/tools.tsv" BLIB_TOOL_ASSETS="$HO/empty.tsv" FIX_ROLE="${FIX_ROLE:-0}" \
      bash ./bootstrap.sh "$@" 2>&1 </dev/null)" && HO_RC=0 || HO_RC=$?
  }
  _ho_ver() { "$HO/h/.local/bin/$1" 2>/dev/null || echo none; }

  _ho_table 1.6.0
  _ho_fresh h
  _ho_run h --home-only --dry-run
  if [[ $HO_RC -eq 0 && "$HO_OUT" == *"would install hoflat 1.6.0"* && ! -e "$HO/h/.local" && "$(<"$HO/h/.bashrc")" == "# mine" ]]; then
    pass "--dry-run names the tools it would install and writes nothing"
  else
    fail "--home-only --dry-run (rc=$HO_RC, .local: $(ls -A "$HO/h/.local" 2>&1)): $HO_OUT"
  fi

  _ho_run h --home-only
  if [[ $HO_RC -eq 0 && "$HO_OUT" != *PROVISIONED* && ! -e "$HO/priv.log" && "$HO_OUT" == *"it needs admin rights: tee /etc/fixture"* ]]; then
    pass "no provisioning, no sudo, doas or chsh, and a hook's own root step is refused out loud"
  else
    fail "--home-only reached for root (rc=$HO_RC, log: $(cat "$HO/priv.log" 2>/dev/null)): $HO_OUT"
  fi
  if [[ "$(_ho_ver hoflat)" == "hoflat 1.6.0" && "$(_ho_ver hotree)" == "hotree 1.6.0" && -d "$HO/h/.local/opt/hotree-1.6.0" ]]; then
    pass "a plain tool lands in ~/.local/bin and a folder tool in ~/.local/opt with a link"
  else
    fail "tools not installed: hoflat='$(_ho_ver hoflat)' hotree='$(_ho_ver hotree)': $HO_OUT"
  fi
  if [[ ! -e "$HO/h/.local/bin/hosys" && "$(_ho_ver hoold)" == "hoold 1.6.0" ]]; then
    pass "the system's copy is used where it is new enough, and passed over where it is too old"
  else
    fail "system copies: hosys='$(_ho_ver hosys)' hoold='$(_ho_ver hoold)'"
  fi
  if [[ ! -e "$HO/h/.local/bin/hodead" && "$HO_OUT" == *"hodead 1.6.0 does not start on this system"* ]]; then
    pass "a build that needs a newer libc is reported and never put on PATH"
  else
    fail "hodead was installed or not reported: $HO_OUT"
  fi
  if grep -qx 'PROVISIONER=home' "$HO/h/.config/zsh/os.capabilities" && ! grep -q '^PKG_' "$HO/h/.config/zsh/os.capabilities"; then
    pass "the OS repo's sudo verbs are replaced, even when a hook links them again"
  else
    fail "os.capabilities on a home-folder install: $(cat "$HO/h/.config/zsh/os.capabilities")"
  fi

  # ── remembered, and upgrading only its own ──────────────────────────────────
  _ho_rc1="$(<"$HO/h/.bashrc")"
  _ho_table 1.7.0
  mkdir -p "$HO/h/.local/opt/hotree-0.1-mine"
  _ho_run h --links-only
  if [[ "$(_ho_ver hoflat)" == "hoflat 1.6.0" && "$HO_OUT" == *"home-folder install"* ]] &&
    grep -qx 'PROVISIONER=home' "$HO/h/.config/zsh/os.capabilities"; then
    pass "a later --links-only (the daily update) stays home-only and downloads nothing"
  else
    fail "--links-only after --home-only (rc=$HO_RC): $HO_OUT"
  fi
  _ho_run h
  if [[ $HO_RC -eq 0 && "$HO_OUT" != *PROVISIONED* && ! -e "$HO/priv.log" && "$(_ho_ver hoflat)" == "hoflat 1.7.0" && "$(_ho_ver hotree)" == "hotree 1.7.0" ]]; then
    pass "a plain re-run stays home-only and moves its own tools to the new pin"
  else
    fail "plain re-run (rc=$HO_RC, hoflat='$(_ho_ver hoflat)' hotree='$(_ho_ver hotree)'): $HO_OUT"
  fi
  if [[ ! -e "$HO/h/.local/opt/hotree-1.6.0" && -d "$HO/h/.local/opt/hotree-0.1-mine" ]]; then
    pass "the folder it replaced is removed, and one it did not make is kept"
  else
    fail "the ~/.local/opt folder after the upgrade: $(ls "$HO/h/.local/opt")"
  fi
  if [[ "$(<"$HO/h/.bashrc")" == "$_ho_rc1" && "$_ho_rc1" == "# mine"* ]]; then
    pass "the user's ~/.bashrc keeps its own lines and gets the zsh block once"
  else
    fail "the ~/.bashrc after three runs: $(<"$HO/h/.bashrc")"
  fi

  # zsh-bin ships its terminal descriptions under names zsh does not look for. An install that
  # already has them wrong is put right by the daily --links-only too.
  mkdir -p "$HO/h/.local/opt/zsh-1.0/share/terminfo/74.zsh-bin" "$HO/h/.local/opt/zsh-mine/share/terminfo/74.zsh-bin"
  : >"$HO/h/.local/opt/zsh-1.0/share/terminfo/74.zsh-bin/tmux-256color"
  printf '1.0\n' >"$HO/h/.local/state/dotfiles-core/home-tools/zsh"
  _ho_run h --links-only
  if [[ $HO_RC -eq 0 && -f "$HO/h/.local/opt/zsh-1.0/share/terminfo/74/tmux-256color" &&
    ! -e "$HO/h/.local/opt/zsh-1.0/share/terminfo/74.zsh-bin" && -d "$HO/h/.local/opt/zsh-mine/share/terminfo/74.zsh-bin" ]]; then
    pass "zsh's terminal descriptions are put where it looks, in our copy only"
  else
    fail "zsh terminfo (rc=$HO_RC): $(find "$HO/h/.local/opt" -name '74*')"
  fi
  rm -rf "$HO/h/.local/opt/zsh-1.0" "$HO/h/.local/opt/zsh-mine" "$HO/h/.local/state/dotfiles-core/home-tools/zsh"

  # ── the hand-over to zsh ────────────────────────────────────────────────────
  # The block is pointed at a stand-in, so what is tested is who gets exec'd and when.
  _ho_zsh="$(sed -n 's/.* -x "\([^"]*\)".*/\1/p' "$HO/h/.bashrc")"
  mkdir -p "$HO/hand"
  printf '#!/bin/sh\necho "STARTED $*"\n' >"$HO/hand/zsh"
  chmod +x "$HO/hand/zsh"
  sed "s|$_ho_zsh|$HO/hand/zsh|g" "$HO/h/.bashrc" >"$HO/hand/rc"
  # A parent that is not called zsh, whatever runs the suite.
  _ho_bash() { env "$@" bash -c 'bash --rcfile "$1" -ic "echo IN-BASH"; :' _ "$HO/hand/rc" 2>/dev/null </dev/null; }
  _ho_a="$(_ho_bash X=1)"
  _ho_b="$(_ho_bash DOTFILES_NO_ZSH=1)"
  _ho_c="$(zsh -fc 'bash --rcfile "$1" -ic "echo IN-BASH"; :' _ "$HO/hand/rc" 2>/dev/null </dev/null)"
  if [[ -n "$_ho_zsh" && "$_ho_a" == "STARTED " && "$_ho_b" == IN-BASH && "$_ho_c" == IN-BASH ]]; then
    pass "an interactive bash starts zsh; DOTFILES_NO_ZSH=1 and a bash typed inside zsh stay bash"
  else
    fail "hand-over: plain='$_ho_a' opt-out='$_ho_b' inside zsh='$_ho_c' (zsh: $_ho_zsh)"
  fi

  # ── undo ────────────────────────────────────────────────────────────────────
  # The whole home is compared, path by path and byte by byte, with what it was before.
  _ho_snap() { (cd "$HO/$1" && find . -path ./.config/tmux/plugins -prune -o \( -type f -o -type l \) -print | LC_ALL=C sort |
    while IFS= read -r f; do printf '%s %s\n' "$f" "$(readlink "$f" || cksum <"$f")"; done); }
  _ho_fresh h3
  mkdir -p "$HO/h3/.local/bin" "$HO/h3/.local/opt/hotree-0.1-mine" "$HO/h3/.config/git" "$HO/h3/.ssh" "$HO/h3/.config/systemd/user"
  printf 'my zshrc\n' >"$HO/h3/.zshrc"
  printf 'my gitconfig\n' >"$HO/h3/.gitconfig"
  printf 'my key\n' >"$HO/h3/.ssh/id_test"
  printf 'my tool\n' | tee "$HO/h3/.local/bin/mytool" >"$HO/h3/.local/opt/hotree-0.1-mine/file"
  printf 'me\n' >"$HO/h3/.config/git/local.gitconfig"
  ln -s /elsewhere/vimrc "$HO/h3/.exrc"
  _ho_before="$(_ho_snap h3)"

  _ho_run h3 --home-remove
  if [[ $HO_RC -eq 2 && "$(_ho_snap h3)" == "$_ho_before" ]]; then
    pass "--home-remove is refused, exit 2, where there is no home-folder install"
  else
    fail "--home-remove without an install (rc=$HO_RC): $HO_OUT"
  fi
  _ho_run h3 --home-only
  printf 'ExecStart=%s/core/maint/dotfiles-maint.sh\n' "$HO/repo" >"$HO/h3/.config/systemd/user/dotfiles-maint.service"
  : >"$HO/h3/.config/systemd/user/dotfiles-maint.timer"
  : >"$HO/h3/.config/zsh/loader.zsh.zwc"
  _ho_mid="$(_ho_snap h3)"
  _ho_run h3 --home-remove --dry-run
  if [[ $HO_RC -eq 0 && "$_ho_mid" != "$_ho_before" && "$(_ho_snap h3)" == "$_ho_mid" &&
    "$HO_OUT" == *"would remove: $HO/h3/.local/bin/hoflat"* && "$HO_OUT" == *"would put back: $HO/h3/.gitconfig"* ]]; then
    pass "--home-remove --dry-run lists what goes and what comes back, and changes nothing"
  else
    fail "--home-remove --dry-run (rc=$HO_RC): $HO_OUT"
  fi
  _ho_run h3 --home-remove
  _ho_after="$(_ho_snap h3)"
  if [[ $HO_RC -eq 0 && "$_ho_after" == "$_ho_before" && ! -e "$HO/priv.log" ]]; then
    pass "--home-remove leaves the home folder exactly as it was before the install"
  else
    fail "--home-remove (rc=$HO_RC) left a difference:
$(diff <(printf '%s\n' "$_ho_before") <(printf '%s\n' "$_ho_after"))
$HO_OUT"
  fi

  # What other tools wrote is the user's: named, never removed.
  _ho_fresh h5
  _ho_run h5 --home-only
  mkdir -p "$HO/h5/.atuin" "$HO/h5/.local/state/gh"
  printf 'key\n' >"$HO/h5/.atuin/key"
  _ho_run h5 --home-remove
  if [[ $HO_RC -eq 0 && "$(<"$HO/h5/.atuin/key")" == key && "$HO_OUT" == *"kept"*"$HO/h5/.atuin"*"$HO/h5/.local/state/gh"* ]]; then
    pass "--home-remove keeps atuin's history folder and names it"
  else
    fail "--home-remove with ~/.atuin (rc=$HO_RC): $HO_OUT"
  fi

  # A file the user has changed since is theirs, and a run that failed can be run again.
  _ho_fresh h4
  _ho_run h4 --home-only
  printf '# mine too\n' >>"$HO/h4/.config/mise/config.toml"
  sed '/^# <<< dotfiles home-only/d' "$HO/h4/.bashrc" >"$HO/h4/rc" && mv "$HO/h4/rc" "$HO/h4/.bashrc"
  _ho_run h4 --home-remove
  _ho_r1=$HO_RC
  _ho_m1="$(ls "$HO/h4/.local/state/dotfiles-core/home-only" 2>&1)"
  printf '# mine\n' >"$HO/h4/.bashrc"
  _ho_run h4 --home-remove
  if [[ $_ho_r1 -eq 1 && "$_ho_m1" == *home-only && $HO_RC -eq 0 && ! -e "$HO/h4/.local/state/dotfiles-core" ]] &&
    grep -q 'mine too' "$HO/h4/.config/mise/config.toml"; then
    pass "a changed file is kept, and a run that could not finish says so and can be repeated"
  else
    fail "unfinished --home-remove: first rc=$_ho_r1 (marker: $_ho_m1), second rc=$HO_RC: $HO_OUT"
  fi

  # ── refusals ────────────────────────────────────────────────────────────────
  _ho_fresh h2
  FIX_ROLE=1 _ho_run h2 --home-only
  _ho_r1=$HO_RC
  _ho_run h2 --home-only --desktop
  if [[ $_ho_r1 -eq 2 && $HO_RC -eq 2 && "$HO_OUT" != *DESKTOP* && ! -e "$HO/h2/.local" && ! -e "$HO/priv.log" ]]; then
    pass "a role repo and --desktop are both refused, exit 2, before anything is written"
  else
    fail "refusals: role rc=$_ho_r1, --desktop rc=$HO_RC: $HO_OUT"
  fi
fi

hdr "up on a home-folder install (zsh/60-update.zsh)"
if ! have zsh; then
  skip "up on a home-folder install: needs zsh"
else
  _ho_up="$SANDBOX/homeup"
  mkdir -p "$_ho_up/bin"
  printf '#!/bin/sh\necho "RAN $0 $*"\n' | tee "$_ho_up/bin/pacman" "$_ho_up/bin/sudo" >/dev/null
  chmod +x "$_ho_up/bin/pacman" "$_ho_up/bin/sudo"
  _ho_out="$(HOME="$_ho_up" CORE_CAPABILITIES_FILE="$HERE/lib/home.capabilities" XDG_CACHE_HOME="$_ho_up/c" PATH="$_ho_up/bin:$PATH" \
    zsh -fic 'for m in 02-capabilities 05-ui 60-update; do . "$1/zsh/$m.zsh"; done; up -y' _ "$HERE" 2>&1)" && _ho_rc=0 || _ho_rc=$?
  if [[ $_ho_rc -eq 0 && "$_ho_out" == *"home-folder install"* && "$_ho_out" != *RAN* ]]; then
    pass "up says the system updates itself, and runs neither pacman nor sudo"
  else
    fail "up on a home-folder install (rc=$_ho_rc): $_ho_out"
  fi
fi

hdr "core-doctor and the prompt on a home-folder install"
if ! have zsh; then
  skip "core-doctor and the prompt on a home-folder install: needs zsh"
else
  # TOOLS_OPTIN is typed; what it must equal is the doctor's rows minus the two pinned tables.
  _ho_brings=" $(awk -F'\t' '!/^#/ && NF { sub(/^@/, "", $5); n = split($5, b, ","); for (i = 1; i <= n; i++) { sub(/.*\//, "", b[i]); print b[i] } }' \
    "$HERE/lib/home-tools.tsv" "$HERE/lib/tool-assets.tsv" | sort -u | tr '\n' ' ')"
  _ho_want=""
  for _ho_t in $(zsh -fc '. "$1/zsh/05-ui.zsh"; . "$1/zsh/30-functions.zsh"
    for ((i = 2; i <= ${#_CORE_DOCTOR_GROUPS}; i += 2)); do print -r -- "${_CORE_DOCTOR_GROUPS[i]}"; done' _ "$HERE" 2>/dev/null); do
    [[ "$_ho_brings" == *" $_ho_t "* ]] || _ho_want+="${_ho_want:+ }$_ho_t"
  done
  _ho_got="$(sed -n 's/^TOOLS_OPTIN=//p' "$HERE/lib/home.capabilities")"
  if [[ -n "$_ho_want" && "$_ho_got" == "$_ho_want" ]]; then
    pass "home.capabilities' TOOLS_OPTIN is exactly what core-doctor lists and --home-only never brings"
  else
    fail "lib/home.capabilities: TOOLS_OPTIN='$_ho_got', but the tables say '$_ho_want'"
  fi

  _ho_up="$SANDBOX/homedoc"
  mkdir -p "$_ho_up/bin" "$_ho_up/.config" "$_ho_up/.local/state/dotfiles-core"
  printf '#!/bin/sh\n' >"$_ho_up/bin/brew" && chmod +x "$_ho_up/bin/brew"
  _ho_out="$(HOME="$_ho_up" CORE_CAPABILITIES_FILE="$HERE/lib/home.capabilities" XDG_CACHE_HOME="$_ho_up/c" PATH="$_ho_up/bin:$PATH" \
    zsh -fic 'for m in 02-capabilities 05-ui 30-functions 60-update; do . "$1/zsh/$m.zsh"; done; core-doctor' _ "$HERE" 2>&1)"
  if [[ "$_ho_out" == *"package manager → none (home-folder install"* && "$_ho_out" != *"install missing"* && "$_ho_out" != *"✗ gron"* ]]; then
    pass "core-doctor names no package manager, even with a brew on PATH, and calls gron opt-in"
  else
    fail "core-doctor on a home-folder install: $_ho_out"
  fi

  # The theme really is Core's, so a reworded [sudo] table fails here rather than on the box.
  ln -s "$HERE/starship/starship.toml" "$_ho_up/.config/starship.toml"
  _ho_star() { # [VAR=value…] — the config starship would read
    env -u STARSHIP_CONFIG -u XDG_CONFIG_HOME -u XDG_STATE_HOME HOME="$_ho_up" XDG_CACHE_HOME="$_ho_up/c" "$@" \
      zsh -fic '. "$1/zsh/00-tools.zsh" >/dev/null 2>&1; print -r -- "${STARSHIP_CONFIG:-default}"' _ "$HERE" 2>/dev/null
  }
  _ho_a="$(_ho_star X=1)"
  : >"$_ho_up/.local/state/dotfiles-core/home-only"
  _ho_b="$(_ho_star X=1)"
  _ho_c="$(_ho_star STARSHIP_CONFIG=/mine.toml)"
  # What it must be: the theme with that one line changed. (No diff(1): Arch's base has none.)
  _ho_want="$(awk '$0 == "[sudo]" { s = 1 } s && /^disabled = false/ { sub(/false/, "true"); s = 0 } { print }' "$HERE/starship/starship.toml")"
  _ho_got="$(cat "$_ho_up/c/zsh/starship-home.toml" 2>/dev/null)"
  if [[ "$_ho_a" == default && "$_ho_b" == "$_ho_up/c/zsh/starship-home.toml" && "$_ho_c" == /mine.toml &&
    "$_ho_got" == "$_ho_want" && "$_ho_got" != "$(<"$HERE/starship/starship.toml")" ]]; then
    pass "the prompt's sudo marker is off on a home-folder install only, and nothing else in the theme changes"
  else
    fail "starship config: normal='$_ho_a' home-only='$_ho_b' own='$_ho_c', copy: ${#_ho_got} characters, wanted ${#_ho_want}"
  fi
fi
