# scripts/test/76-release-update.sh
# maint-install --auto: installing a dotfiles release, putting one back, the sudo rule
#
# A SOURCED FRAGMENT of scripts/test-core.sh — not a standalone script. It runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh. See the
# header of scripts/test-core.sh for the contract.
#
# Real git against a local origin, with a stand-in bootstrap.sh and a stand-in zsh: what is
# under test is which commit the checkout ends on, and that nobody's work is ever moved.

# shellcheck disable=SC2016  # the embedded $… belongs to the scripts written here

hdr "automatic dotfiles releases (maint/dotfiles-release.sh, hermetic)"

_RU="$SANDBOX/release-update"
rm -rf "$_RU"
mkdir -p "$_RU/bin" "$_RU/home/.config/zsh" "$_RU/run"
# The physical path, as the script itself records it: a macOS temp dir is behind a symlink.
_RU="$(cd "$_RU" && pwd -P)"
_rug() { git -C "$1" -c user.name=t -c user.email=t@example.invalid -c commit.gpgsign=false -c tag.gpgsign=false "${@:2}"; }
_ru_run() {
  env HOME="$_RU/home" XDG_CONFIG_HOME="$_RU/home/.config" XDG_STATE_HOME="$_RU/state" \
    XDG_RUNTIME_DIR="$_RU/run" PATH="$_RU/bin:$PATH" bash "$HERE/maint/dotfiles-release.sh" "$@" 2>&1
}
_ru_at() { git -C "$_RU/box" describe --tags --always; }
# _ru_release <tag> [file] — publish one more commit on origin's main, tagged.
_ru_release() {
  printf '%s\n' "$1" >"$_RU/work/version"
  if [[ -n "${2:-}" ]]; then
    mkdir -p "$_RU/work/$(dirname "$2")"
    printf '%s\n' "$1" >"$_RU/work/$2"
  fi
  _rug "$_RU/work" add -A && _rug "$_RU/work" commit -qm "$1" && _rug "$_RU/work" tag "$1" &&
    _rug "$_RU/work" push -q origin main "$1" 2>/dev/null
}
# The stand-in shell starts unless the checked-out release says it is broken.
printf '#!/bin/sh\n! grep -qx v0.3.0 "%s/box/version"\n' "$_RU" >"$_RU/bin/zsh"
chmod +x "$_RU/bin/zsh"

git init -q --bare -b main "$_RU/origin" && git init -q -b main "$_RU/work" &&
  git -C "$_RU/work" remote add origin "$_RU/origin"
mkdir -p "$_RU/work/core/zsh"
: >"$_RU/work/core/zsh/loader.zsh"
printf '#!/bin/sh\necho "$@" >>"%s/linked"\n' "$_RU" >"$_RU/work/bootstrap.sh"
chmod +x "$_RU/work/bootstrap.sh"
_ru_release v0.1.0
git clone -q "$_RU/origin" "$_RU/box"
ln -s "$_RU/box/core/zsh/loader.zsh" "$_RU/home/.config/zsh/loader.zsh"

_ru_ok() { # <label> <expected tag> <expected text> <output>
  if [[ "$(_ru_at)" == "$2" && "$4" == *"$3"* ]]; then
    pass "$1"
  else
    fail "$1 (at $(_ru_at), said: $4)"
  fi
}

out="$(_ru_run update)"
_ru_ok "release: nothing newer is a no-op" v0.1.0 "already on the newest release" "$out"

# v0.10.0 sorts after v0.9.0 only when compared as a version, and a pre-release is not one.
_ru_release v0.2.0 install/packages.txt
_rug "$_RU/work" tag v0.9.0-rc1 && _rug "$_RU/work" push -q origin v0.9.0-rc1
printf 'unreleased\n' >"$_RU/work/version"
_rug "$_RU/work" commit -qam unreleased && _rug "$_RU/work" push -q origin main
out="$(_ru_run update)"
_ru_ok "release: installs the newest release, never what is merged after it" v0.2.0 "updated to v0.2.0" "$out"
if [[ "$(git -C "$_RU/box" symbolic-ref --short HEAD)" == main && "$(cat "$_RU/linked")" == --links-only ]]; then
  pass "release: stays on main and relinks"
else
  fail "release: left main, or did not relink"
fi
if grep -qxF "$_RU/box/bootstrap.sh" "$_RU/state/dotfiles-maint/bootstrap-pending" 2>/dev/null; then
  pass "release: a changed package list asks for a full bootstrap"
else
  fail "release: a changed package list left no note"
fi

mkdir "$_RU/run/dotfiles-maint.lock"
out="$(_ru_run undo)"
_ru_ok "undo: refuses during a daily run" v0.2.0 "going right now" "$out"
rmdir "$_RU/run/dotfiles-maint.lock"
out="$(_ru_run undo)"
_ru_ok "undo: puts the previous release back" v0.1.0 "back on v0.1.0" "$out"
out="$(_ru_run update)"
_ru_ok "undo: the release it removed is not installed again the next day" v0.1.0 "put back before" "$out"

_ru_release v0.3.0
out="$(_ru_run update)"
_ru_ok "release: one that breaks the shell is put back by itself" v0.1.0 "did not start cleanly" "$out"
if [[ -z "$(git -C "$_RU/box" status --porcelain)" ]]; then
  pass "release: the checkout is clean after that"
else
  fail "release: the checkout was left dirty"
fi

_ru_release v0.10.0
printf 'mine\n' >"$_RU/box/version"
out="$(_ru_run update)"
_ru_ok "release: refuses over edited files" v0.1.0 "has edited files" "$out"
[[ "$(cat "$_RU/box/version")" == mine ]] || fail "release: an edited file was overwritten"
_rug "$_RU/box" commit -qam mine
out="$(_ru_run update)"
if [[ "$out" == *"has commits that v0.10.0 does not"* && "$(cat "$_RU/box/version")" == mine ]]; then
  pass "release: refuses over local commits"
else
  fail "release: moved a checkout with local commits: $out"
fi
git -C "$_RU/box" reset -q --hard HEAD~1
git -C "$_RU/box" checkout -q -b topic
out="$(_ru_run update)"
_ru_ok "release: refuses off main" v0.1.0 "not on main" "$out"
git -C "$_RU/box" checkout -q main
out="$(_ru_run update)"
_ru_ok "release: a later one is tried after a bad one" v0.10.0 "updated to v0.10.0" "$out"

# A second checkout that did not move this time keeps no undo from an older run.
git clone -q "$_RU/origin" "$_RU/role" && git -C "$_RU/role" reset -q --hard v0.10.0
ln -s "$_RU/role/core/zsh/loader.zsh" "$_RU/home/.config/zsh/85-role.zsh"
git -C "$_RU/role" update-ref refs/dotfiles/before-update v0.2.0
git -C "$_RU/role" update-ref refs/dotfiles/after-update v0.10.0
out="$(_ru_run update)"
if git -C "$_RU/role" rev-parse -q --verify refs/dotfiles/before-update >/dev/null; then
  pass "undo: a run that updates nothing leaves the last update undoable"
else
  fail "undo: a run that updated nothing dropped the undo"
fi
_rug "$_RU/role" remote set-url origin "$_RU/role-origin"
git clone -q --bare "$_RU/origin" "$_RU/role-origin"
_ru_release v0.11.0
out="$(_ru_run update)"
_ru_ok "undo: one checkout updates while the other has nothing newer" v0.11.0 "role: already on the newest release" "$out"
out="$(_ru_run undo)"
if [[ "$(_ru_at)" == v0.10.0 && "$(git -C "$_RU/role" describe --tags)" == v0.10.0 && "$out" == *"role: no automatic update to undo"* ]]; then
  pass "undo: takes back only the last run's updates, not an older one"
else
  fail "undo: reached past the last run: $out"
fi

# A bad release that cannot be put back, because its own relink left an edited file. The refs
# are the way out, so neither this run nor a later one may drop them when box updates.
printf '#!/bin/sh\ncase "$0" in */role/*) echo edit >>"%s/role/version"; exit 1 ;; esac\n' "$_RU" >"$_RU/work/bootstrap.sh"
_ru_release v0.12.0
_rug "$_RU/work" push -q "$_RU/role-origin" main v0.12.0 2>/dev/null
_ru_stuck="$(git -C "$_RU/role" rev-parse HEAD)"
out="$(_ru_run update)"
_ru_ok "undo: one checkout updates while the other cannot be put back" v0.12.0 "role: could NOT go back" "$out"
_ru_release v0.13.0
out="$out$(_ru_run update)"
if [[ "$(_ru_at)" == v0.13.0 && "$(git -C "$_RU/role" rev-parse -q --verify refs/dotfiles/before-update)" == "$_ru_stuck" ]]; then
  pass "undo: a checkout that could not go back keeps the ref its message names"
else
  fail "undo: a checkout that could not go back lost its ref: $out"
fi
git -C "$_RU/role" checkout -q -- version
out="$(_ru_run undo)"
if [[ "$(git -C "$_RU/role" rev-parse HEAD)" == "$_ru_stuck" ]] && ! git -C "$_RU/role" config --local --get dotfiles.stuckAt >/dev/null; then
  pass "undo: and undo works there once the edit is gone"
else
  fail "undo: did not recover the stuck checkout: $out"
fi

# A scheduler reads no zsh startup file, so the runner asks the shell for DOTFILES_OFFLINE.
if have zsh && sed -n '/^_ask_offline() {/,/^}/p' "$HERE/maint/dotfiles-maint.sh" >"$_RU/ask.bash" && [[ -s "$_RU/ask.bash" ]]; then
  mkdir -p "$_RU/zd"
  printf 'echo noise\nexport DOTFILES_OFFLINE=1\n' >"$_RU/zd/.zshrc"
  _ru_ask() { # [VAR=value] — what the runner ends up with
    env -u DOTFILES_OFFLINE ZDOTDIR="$_RU/zd" HOME="$_RU/home" "$@" bash -c '
      have() { command -v "$1" >/dev/null 2>&1; }
      _to() { shift; "$@"; }
      . "$0"; _ask_offline; printf "%s" "${DOTFILES_OFFLINE:-unset}"' "$_RU/ask.bash"
  }
  if [[ "$(_ru_ask)" == 1 && "$(_ru_ask DOTFILES_OFFLINE=0)" == 0 ]]; then
    pass "offline: a scheduled run finds the setting a zsh startup file exports"
  else
    fail "offline: a scheduled run missed it (got $(_ru_ask), and $(_ru_ask DOTFILES_OFFLINE=0) where 0 was set)"
  fi
  printf 'echo previous offline=1\necho 1\nexport DOTFILES_OFFLINE=0\n' >"$_RU/zd/.zshrc"
  if [[ "$(_ru_ask)" == unset ]]; then
    pass "offline: what a startup file prints is not taken for the setting"
  else
    fail "offline: a startup file's output was read as the setting"
  fi
  : >"$_RU/zd/.zshrc"
  for _ru_f in .zprofile .zlogin; do
    printf 'export DOTFILES_OFFLINE=1\n' >"$_RU/zd/$_ru_f"
    if [[ "$(_ru_ask)" == 1 ]]; then
      pass "offline: a scheduled run finds it in $_ru_f"
    else
      fail "offline: a scheduled run missed it in $_ru_f"
    fi
    rm -f "$_RU/zd/$_ru_f"
  done
  if [[ "$(_ru_ask)" == unset ]]; then
    pass "offline: a box that does not set it is not offline"
  else
    fail "offline: a box that does not set it came out as $(_ru_ask)"
  fi
  unset -f _ru_ask
elif have zsh; then
  fail "offline: could not extract _ask_offline from the runner"
else
  skip "offline setting in a scheduled run (zsh not installed)"
fi

# ── the switch and the sudo rule ─────────────────────────────────────────────
hdr "maint-install --auto (the switch and its sudo rule)"
_RUZ="source '$HERE/zsh/05-ui.zsh'; source '$HERE/zsh/55-maint.zsh'"
# A command every box has stands in for the package manager.
_RUC='_core_cap() { case $1 in MAINT_UNATTENDED_UPGRADE) print 1;; PKG_UPGRADE_PRE) print "sudo env update";; PKG_UPGRADE) print "sudo env full-upgrade";; PKG_CLEANUP) print "sudo env autoremove";; PKG_ASSUME_YES) print -- -y;; PKG_UNATTENDED_ARGS) print -- "-o Dpkg::Options::=--force-confold";; esac }'
ucheck "auto: the sudo rule names whole commands, escaped for sudoers" \
  "$_RUZ; $_RUC; _maint_sudo_rule || exit 1
   l=(\"\${(@f)\${REPLY%\$'\\n'}}\"); b=\$(path=(/usr/sbin /usr/bin /sbin /bin); whence -p env)
   (( \${#l} == 3 )) && [[ \$l[1] == \"#\$UID ALL=(root) NOPASSWD: \$b update\" ]] \\
     && [[ \$l[2] == *\"\$b full-upgrade -o Dpkg\\\\:\\\\:Options\\\\:\\\\:\\\\=--force-confold -y\" ]] \\
     && [[ \$l[3] == *\"\$b autoremove -y\" ]]" \
  XDG_CONFIG_HOME="$SANDBOX/auto-cfg"
ucheck "auto: no rule where the OS repo refuses unattended upgrades" \
  "$_RUZ; _core_cap() { [[ \$1 == PKG_UPGRADE ]] && print 'sudo env upgrade' }; _maint_sudo_rule && [[ -z \$REPLY ]]" \
  XDG_CONFIG_HOME="$SANDBOX/auto-cfg"
for _ru_bad in 'sudo env' 'sudo env up*' 'sudo no-such-manager-xyz upgrade'; do
  ucheck "auto: refuses to write a rule for '$_ru_bad'" \
    "$_RUZ; _core_cap() { case \$1 in MAINT_UNATTENDED_UPGRADE) print 1;; PKG_UPGRADE) print -r -- '$_ru_bad';; esac }; ! _maint_sudo_rule && [[ -n \$REPLY ]]" \
    XDG_CONFIG_HOME="$SANDBOX/auto-cfg"
done
ucheck "auto: refuses where the package manager runs through doas" \
  "$_RUZ; _core_cap() { case \$1 in MAINT_UNATTENDED_UPGRADE) print 1;; PKG_UPGRADE) print 'doas env upgrade';; esac }; ! _maint_sudo_rule && [[ \$REPLY == *doas* ]]" \
  XDG_CONFIG_HOME="$SANDBOX/auto-cfg"
ucheck "auto: --auto after the time is refused, not dropped" \
  "$_RUZ; _maint_scheduler() { echo none }; out=\$(maint-install 07:00 --auto 2>&1); rc=\$?; (( rc == 1 )) && [[ \$out == *'maint-install ['* ]]" \
  XDG_CONFIG_HOME="$SANDBOX/auto-cfg3"
ucheck "auto: on writes the switch, maint-status says so, --no-auto removes it" \
  "$_RUZ; _core_cap() { : }; _maint_scheduler() { echo none }; _maint_auto_on >/dev/null 2>&1 || exit 1
   [[ -f \$XDG_CONFIG_HOME/dotfiles/auto-update && \$(maint-status) == *'automatic updates: on'* ]] || exit 1
   maint-install --no-auto >/dev/null 2>&1; [[ ! -e \$XDG_CONFIG_HOME/dotfiles/auto-update ]]" \
  XDG_CONFIG_HOME="$SANDBOX/auto-cfg"
ucheck "auto: maint-status says when the sudo rule no longer matches the declared commands" \
  "$_RUZ; $_RUC; _maint_scheduler() { echo none }; _maint_sudo_rule; mkdir -p \"\${_MAINT_AUTO:h}\"
   print -r -- \"sudoers=x\"\$'\\n'\"\$REPLY\" >\"\$_MAINT_AUTO\"; [[ \$(maint-status 2>&1) != *'have changed'* ]] || exit 1
   functions[_core_cap]=\${functions[_core_cap]//autoremove/purge}; [[ \$(maint-status 2>&1) == *'have changed'* ]]" \
  XDG_CONFIG_HOME="$SANDBOX/auto-cfg2"
unset _RU _RUZ _RUC _ru_bad
unset -f _rug _ru_run _ru_at _ru_release _ru_ok
