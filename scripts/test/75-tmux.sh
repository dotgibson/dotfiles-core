# scripts/test/75-tmux.sh
# tmux status/popup scripts, tmux-claude routing, serve IP discovery
#
# A SOURCED FRAGMENT of scripts/test-core.sh — not a standalone script. It runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh. See the
# header of scripts/test-core.sh for the contract.

# Fragments embed zsh code as single-quoted literals on purpose: the `$…` inside them
# must be expanded by the zsh CHILD, not by this bash parent. SC2016 is therefore a
# false positive file-wide, exactly as it is in the dispatcher.
# shellcheck disable=SC2016

# ── tmux status/popup scripts ─────────────────────────────────────────────────
# The tmux helper scripts fan out to fifteen repos and were covered only by bash -n + shellcheck
# (static). Their PORTABILITY CONTRACT — "emit a styled pill when there's something to show,
# emit NOTHING (segment vanishes) otherwise" — is pure logic that a bad edit could break
# silently (a status helper that errors blanks the whole bar). Drive the two data-driven
# ones hermetically against a stubbed PATH (same technique as the clip ladder): a fake
# `pmset`/`ip` pins the environment so the output is deterministic on every box.
# ── vim-tmux-navigator must not keep C-\ (#652-adjacent; see tmux/tmux.conf) ──
# The plugin binds FIVE keys at the tmux ROOT table, and the fifth (C-\ → select-pane -l)
# collides head-on with zsh's `Ctrl+\ → autosuggest-toggle` (zsh/40-bindings.zsh), which
# tmux/scripts/tmux-cheat.sh advertises by name. tmux wins that race in every shell pane,
# so the documented key was dead fleet-wide. tmux.conf disables just that mapping with an
# EMPTY @vim_navigator_mapping_prev.
#
# Two halves, and BOTH are load-bearing:
#   • the option is set, and set to EMPTY — any non-empty value re-binds a key
#   • it is set ABOVE the `run '…/tpm'` line — tpm sources the plugin's .tmux script, which
#     reads the option at that instant, so setting it afterwards is a silent no-op
# Neither half is visible to `tmux -f … source-file` in CI (no plugin checkout, no server),
# which is exactly why it is pinned here as text, like the gh/carapace order in 45-plugins.
hdr "tmux: vim-tmux-navigator's C-\\ mapping stays disabled (Ctrl+\\ belongs to zsh)"
TMUXCONF="$HERE/tmux/tmux.conf"
_vtn_line="$(grep -n "^[[:space:]]*set -g @vim_navigator_mapping_prev" "$TMUXCONF" | head -1)"
_tpm_line="$(grep -n "^[[:space:]]*run .*tpm/tpm" "$TMUXCONF" | head -1)"
if [[ -n "$_vtn_line" ]]; then
  pass "tmux.conf sets @vim_navigator_mapping_prev"
else fail "tmux.conf no longer sets @vim_navigator_mapping_prev — C-\\ is back on select-pane -l"; fi
if [[ "${_vtn_line#*:}" == *"''"* || "${_vtn_line#*:}" == *'""'* ]]; then
  pass "@vim_navigator_mapping_prev is EMPTY (the plugin's off switch)"
else fail "@vim_navigator_mapping_prev is non-empty — that binds a key: ${_vtn_line#*:}"; fi
if [[ -n "$_vtn_line" && -n "$_tpm_line" ]] && ((${_vtn_line%%:*} < ${_tpm_line%%:*})); then
  pass "@vim_navigator_mapping_prev is set BEFORE tpm runs (or it is a no-op)"
else fail "@vim_navigator_mapping_prev must precede the tpm run line (${_vtn_line%%:*} vs ${_tpm_line%%:*})"; fi
# The keys the plugin exists FOR must still be declared — this guard must never become a
# licence to drop the plugin's navigation along with its fifth key.
if grep -q "christoomey/vim-tmux-navigator" "$TMUXCONF"; then
  pass "vim-tmux-navigator is still loaded (C-h/j/k/l navigation intact)"
else fail "vim-tmux-navigator is gone — C-h/j/k/l no longer cross into nvim"; fi

hdr "tmux status/popup scripts (battery / netinfo, hermetic)"
TMUXBIN="$SANDBOX/tmuxbin"
BATTERY="$HERE/tmux/scripts/tmux-battery.sh"
NETINFO="$HERE/tmux/scripts/tmux-netinfo.sh"
_tmux_stub() { # _tmux_stub <name> <sh-body>
  rm -rf "$TMUXBIN"
  mkdir -p "$TMUXBIN"
  printf '#!/bin/sh\n%s\n' "$2" >"$TMUXBIN/$1"
  chmod +x "$TMUXBIN/$1"
}
# battery: a stubbed macOS `pmset` (87%, discharging) must yield a pill carrying "87%" —
# guarding the awk %-extraction the script's header explains (tmux mangles a literal '%').
_tmux_stub pmset 'printf -- "-InternalBattery-0 (id=1)\t87%%; discharging; 4:32 remaining present: true\n"'
out="$(PATH="$TMUXBIN:$PATH" bash "$BATTERY" 2>/dev/null)"
if [[ "$out" == *"87%"* && "$out" == *"#[fg="* ]]; then
  pass "tmux-battery renders a pill from pmset (87%)"
else fail "tmux-battery did not render the expected 87% pill (got: $out)"; fi
# netinfo: a tunnel iface up → an ORANGE pill naming the iface + addr.
_tmux_stub ip 'case "$*" in *"addr show tun0"*) echo "2: tun0 inet 10.8.0.2/24 scope global tun0" ;; esac'
out="$(PATH="$TMUXBIN:$PATH" bash "$NETINFO" 2>/dev/null)"
if [[ "$out" == *"tun0"* && "$out" == *"10.8.0.2"* ]]; then
  pass "tmux-netinfo renders the tunnel pill when a tun iface is up"
else fail "tmux-netinfo tunnel pill missing (got: $out)"; fi
# netinfo: no tunnel but a routable LAN → a GREEN pill with the LAN IP.
_tmux_stub ip 'case "$*" in *"route get"*) echo "1.1.1.1 via 192.168.1.1 dev en0 src 192.168.1.50 uid 0" ;; esac'
out="$(PATH="$TMUXBIN:$PATH" bash "$NETINFO" 2>/dev/null)"
if [[ "$out" == *"192.168.1.50"* ]]; then
  pass "tmux-netinfo falls back to the LAN pill"
else fail "tmux-netinfo LAN pill missing (got: $out)"; fi
# netinfo on FreeBSD: neither `ip` nor `ipconfig`, only route + ifconfig. PATH is the stubs
# alone, or this host's own `ip` would answer.
_tmux_stub ifconfig 'case "$1" in "$NI_UP") printf "%s: flags=8843<UP>\n\tinet %s netmask 0xffffff00\n" "$1" "$NI_ADDR" ;; *) exit 1 ;; esac'
printf '#!/bin/sh\nprintf "   route to: default\\n  interface: vtnet0\\n"\n' >"$TMUXBIN/route"
chmod +x "$TMUXBIN/route"
ln -s "$(command -v awk)" "$TMUXBIN/awk"
_ni_bash="$(command -v bash)"
out="$(NI_UP=vtnet0 NI_ADDR=10.0.2.15 PATH="$TMUXBIN" "$_ni_bash" "$NETINFO" 2>/dev/null)"
out2="$(NI_UP=wg0 NI_ADDR=10.9.0.3 PATH="$TMUXBIN" "$_ni_bash" "$NETINFO" 2>/dev/null)"
if [[ "$out" == *"10.0.2.15"* && "$out2" == *"wg0 10.9.0.3"* ]]; then
  pass "tmux-netinfo reads ifconfig where there is no ip or ipconfig (FreeBSD)"
else fail "tmux-netinfo on FreeBSD (LAN: $out, tunnel: $out2)"; fi
out="$(NI_UP=vtnet0 NI_ADDR=10.0.2.15/24 PATH="$TMUXBIN" "$_ni_bash" "$NETINFO" 2>/dev/null)"
if [[ "$out" == *"10.0.2.15"* && "$out" != */24* ]]; then
  pass "tmux-netinfo drops the /24 NetBSD's ifconfig adds"
else fail "tmux-netinfo on NetBSD: $out"; fi
# netinfo: nothing reachable → NOTHING printed (the segment vanishes — the portability
# contract that keeps it safe to ship to every repo). A non-empty output here is the bug.
_tmux_stub ip ':'
out="$(PATH="$TMUXBIN:$PATH" bash "$NETINFO" 2>/dev/null)"
if [[ -z "$out" ]]; then
  pass "tmux-netinfo emits nothing when no tunnel/LAN (segment vanishes)"
else fail "tmux-netinfo should be silent with no net, printed: $out"; fi

# ── tmux-claude.sh session routing (hermetic) ─────────────────────────────────
# Same reasoning as the block above, and the same technique: this script decides WHICH
# conversation you get, and every branch of that decision is invisible to the static
# gates (bash -n, lint). Getting it wrong is not a blank status bar but a lost thread —
# attaching to another repo's Claude, or spraying tmux errors instead of opening one. The
# `tmux` stub logs its argv and is programmable: TMUX_HAS_ON says from which has-session
# call onward the session "exists" (0 = never), TMUX_NEW_FAILS makes new-session fail.
# `cksum` is deliberately NOT stubbed — the duplicate-basename test is only meaningful if
# it exercises the real hash.
hdr "tmux-claude.sh session routing (hermetic)"
CLAUDESH="$HERE/tmux/scripts/tmux-claude.sh"
CBIN="$SANDBOX/claudebin"
_claude_env() { # _claude_env <cwd> [extra env assignments...]
  rm -f "$SANDBOX/tmux.log" "$SANDBOX/tmux.state"
  mkdir -p "$CBIN"
  cat >"$CBIN/tmux" <<'STUB'
#!/bin/sh
printf '%s\n' "$*" >>"$TMUX_LOG"
case "$1" in
  has-session)
    n=$(cat "$TMUX_STATE" 2>/dev/null || echo 0); n=$((n + 1)); printf '%s' "$n" >"$TMUX_STATE"
    [ "${TMUX_HAS_ON:-0}" -ne 0 ] && [ "$n" -ge "${TMUX_HAS_ON:-0}" ] && exit 0
    exit 1 ;;
  new-session) [ -n "${TMUX_NEW_FAILS:-}" ] && exit 1; printf '%s\n' '$42' ;;
  show-option) printf '%s\n' tmux-256color ;;
esac
exit 0
STUB
  cat >"$CBIN/git" <<'STUB'
#!/bin/sh
[ -n "${GIT_ROOT:-}" ] || exit 128
printf '%s\n' "$GIT_ROOT"
STUB
  printf '#!/bin/sh\nexit 0\n' >"$CBIN/claude"
  chmod +x "$CBIN/tmux" "$CBIN/git" "$CBIN/claude"
}
_claude_run() { # _claude_run <cwd> ; env comes from the caller
  ( cd "$1" && PATH="$CBIN:$PATH" TERM=xterm \
    TMUX_LOG="$SANDBOX/tmux.log" TMUX_STATE="$SANDBOX/tmux.state" \
    bash "$CLAUDESH" >/dev/null 2>&1 )
}

# 1. No `claude` on PATH → the gate fires: a status-line message, and NO session created.
#    PATH is the STUB DIR ALONE here, not stub-dir-first: deleting the stub is not enough when
#    the box running the suite has a real `claude` installed (this very repo's CI does), and the
#    gate is the first thing the script does, so it needs nothing else on PATH to reach it.
_claude_env
rm -f "$CBIN/claude"
#    bash by ABSOLUTE path: a `PATH=… bash …` prefix sets PATH before the command is looked
#    up too, so a bare `bash` would not be found in the stub dir and nothing would run.
( cd /tmp && PATH="$CBIN" TERM=xterm GIT_ROOT=/tmp/repo-a TMUX_HAS_ON=0 \
  TMUX_LOG="$SANDBOX/tmux.log" TMUX_STATE="$SANDBOX/tmux.state" \
  "$(command -v bash)" "$CLAUDESH" >/dev/null 2>&1 )
if grep -q '^display-message' "$SANDBOX/tmux.log" && ! grep -q '^new-session' "$SANDBOX/tmux.log"; then
  pass "tmux-claude: absent \`claude\` gates out (message, no session)"
else fail "tmux-claude: absent-binary gate wrong: $(tr '\n' '|' <"$SANDBOX/tmux.log")"; fi

# 2. Inside a git repo → the session is named + rooted from the GIT ROOT, not the cwd.
_claude_env
GIT_ROOT=/tmp/repo-a TMUX_HAS_ON=0 _claude_run /tmp
if grep -q 'new-session .*-s _popup_claude_repo-a_[0-9]* -c /tmp/repo-a' "$SANDBOX/tmux.log"; then
  pass "tmux-claude: session is keyed and rooted on the git root"
else fail "tmux-claude: git-root routing wrong: $(grep '^new-session' "$SANDBOX/tmux.log")"; fi

# 3. Outside a repo (git fails) → fall back to the cwd rather than erroring out.
_claude_env
GIT_ROOT='' TMUX_HAS_ON=0 _claude_run /tmp
if grep -q 'new-session .*-s _popup_claude_tmp_[0-9]* -c /tmp' "$SANDBOX/tmux.log"; then
  pass "tmux-claude: falls back to cwd outside a git repo"
else fail "tmux-claude: non-repo fallback wrong: $(grep '^new-session' "$SANDBOX/tmux.log")"; fi

# 4. Session already exists → REUSE. A second new-session would fork the conversation.
_claude_env
GIT_ROOT=/tmp/repo-a TMUX_HAS_ON=1 _claude_run /tmp
if ! grep -q '^new-session' "$SANDBOX/tmux.log" && grep -q '^attach' "$SANDBOX/tmux.log"; then
  pass "tmux-claude: reuses an existing session instead of forking one"
else fail "tmux-claude: reuse path wrong: $(tr '\n' '|' <"$SANDBOX/tmux.log")"; fi

# 5. Two repos sharing a basename must NOT collide onto one conversation — the path hash is
#    the only thing separating them, so this is the test that keeps `docs/` from being shared.
_claude_env
GIT_ROOT=/tmp/one/docs TMUX_HAS_ON=0 _claude_run /tmp
n1="$(grep -o '_popup_claude_docs_[0-9]*' "$SANDBOX/tmux.log" | head -1)"
_claude_env
GIT_ROOT=/tmp/two/docs TMUX_HAS_ON=0 _claude_run /tmp
n2="$(grep -o '_popup_claude_docs_[0-9]*' "$SANDBOX/tmux.log" | head -1)"
if [[ -n "$n1" && -n "$n2" && "$n1" != "$n2" ]]; then
  pass "tmux-claude: same-basename repos get distinct sessions ($n1 vs $n2)"
else fail "tmux-claude: duplicate-basename collision ($n1 vs $n2)"; fi

# 6. The created session is made inert to tmux, or keystrokes never reach Claude's TUI.
_claude_env
GIT_ROOT=/tmp/repo-a TMUX_HAS_ON=0 _claude_run /tmp
missing=""
for o in "key-table popup" "status off" "prefix None" "detach-on-destroy on"; do
  grep -q "set-option .*$o" "$SANDBOX/tmux.log" || missing="$missing [$o]"
done
if [[ -z "$missing" ]]; then
  pass "tmux-claude: sets key-table/status/prefix/detach-on-destroy on the session"
else fail "tmux-claude: session options missing:$missing"; fi

# 7. RACE: new-session loses to a sibling client, but the session now exists. The loser must
#    attach to it, not carry an empty target into every command below (there is no `set -e`).
_claude_env
GIT_ROOT=/tmp/repo-a TMUX_HAS_ON=2 TMUX_NEW_FAILS=1 _claude_run /tmp
if grep -q '^attach -t _popup_claude_repo-a_[0-9]*$' "$SANDBOX/tmux.log"; then
  pass "tmux-claude: a lost create race still attaches to the winner's session"
else fail "tmux-claude: race path did not attach by name: $(tr '\n' '|' <"$SANDBOX/tmux.log")"; fi

# 8. Genuine creation failure (nothing exists afterwards) → report it, and do NOT attach to an
#    empty target, which is what produces the confusing bare tmux error.
_claude_env
GIT_ROOT=/tmp/repo-a TMUX_HAS_ON=0 TMUX_NEW_FAILS=1 _claude_run /tmp
if grep -q '^display-message could not start' "$SANDBOX/tmux.log" && ! grep -q '^attach' "$SANDBOX/tmux.log"; then
  pass "tmux-claude: a real creation failure reports instead of attaching to nothing"
else fail "tmux-claude: creation-failure path wrong: $(tr '\n' '|' <"$SANDBOX/tmux.log")"; fi

# ── serve macOS IP discovery (_serve_advertise, hermetic) ─────────────────────
# serve()'s tunnel/LAN URL discovery is split into _serve_advertise so this
# platform-specific path is testable without the blocking http.server. macOS ships
# no ip(8), so we isolate PATH to a stub bin WITHOUT `ip` (forcing the route+ipconfig
# branch), stub ipconfig/route to canned answers, and assert the advertised URLs —
# mirroring the tmux-netinfo hermetic tests above. ui.zsh/30-functions.zsh are pure
# definitions (no source-time forks), so they source cleanly under the isolated PATH.
hdr "serve macOS IP discovery (_serve_advertise, hermetic)"
SRVBIN="$SANDBOX/srvbin"
_serve_net() { # _serve_net <ipconfig-sh-body> <route-sh-body>
  rm -rf "$SRVBIN"
  mkdir -p "$SRVBIN"
  printf '#!/bin/sh\n%s\n' "$1" >"$SRVBIN/ipconfig"
  printf '#!/bin/sh\n%s\n' "$2" >"$SRVBIN/route"
  chmod +x "$SRVBIN/ipconfig" "$SRVBIN/route"
  local t
  for t in awk cut head; do
    [[ -e "$SRVBIN/$t" ]] || ln -s "$(command -v "$t")" "$SRVBIN/$t" 2>/dev/null
  done
}
# 1) a tunnel iface up → the tunnel URL is advertised first, naming the iface.
_serve_net 'case "$2" in tun0) echo 10.8.0.2 ;; esac' ':'
ucheck "serve: macOS discovery advertises the tunnel addr first (no ip(8))" \
  "source '$UI' || exit 1; source '$FN' || exit 1; out=\$(_serve_advertise 8000); [[ \$out == *'(tun0)'* && \$out == *'10.8.0.2'* ]]" \
  PATH="$SRVBIN"
# 2) no tunnel, default route present → the LAN addr from route(8)+ipconfig.
_serve_net 'case "$2" in en0) echo 192.168.1.50 ;; esac' 'printf "   interface: en0\n"'
ucheck "serve: macOS discovery falls back to the default-route LAN addr" \
  "source '$UI' || exit 1; source '$FN' || exit 1; out=\$(_serve_advertise 8000); [[ \$out == *'(lan)'* && \$out == *'192.168.1.50'* ]]" \
  PATH="$SRVBIN"
# 3) tunnel up but NO default route → must NOT reprint the tunnel addr as (lan)
#    (guards the stale-$ip reuse the Copilot review flagged).
_serve_net 'case "$2" in tun0) echo 10.8.0.2 ;; esac' ':'
ucheck "serve: a failed default route does not reprint the tunnel addr as (lan)" \
  "source '$UI' || exit 1; source '$FN' || exit 1; out=\$(_serve_advertise 8000); [[ \$out == *'(tun0)'* && \$out != *'(lan)'* ]]" \
  PATH="$SRVBIN"
# 4) the BSDs: no ipconfig either, only ifconfig, and NetBSD's adds the prefix length.
_serve_net ':' 'printf "  interface: vioif0\n"'
rm -f "$SRVBIN/ipconfig"
printf '#!/bin/sh\n[ "$1" = vioif0 ] && printf "vioif0: flags=8843<UP>\n\tinet 10.0.2.15/24 broadcast 10.0.2.255\n"\n' >"$SRVBIN/ifconfig"
chmod +x "$SRVBIN/ifconfig"
ucheck "serve: reads ifconfig where there is no ip or ipconfig (the BSDs)" \
  "source '$UI' || exit 1; source '$FN' || exit 1; out=\$(_serve_advertise 8000); [[ \$out == *'(lan)'* && \$out == *'10.0.2.15:8000'* ]]" \
  PATH="$SRVBIN"

# ── ssh from tmux (tmux-nest.sh, the zsh ssh wrapper, keep) ───────────────────────
# The wrapper decides from ssh's argv whether a connection is an interactive login, and
# names the host for the status bar. A wrong "yes" labels a one-shot command's pane, a wrong
# "no" leaves you with no sign that the pane is on a server.
hdr "ssh + tmux: _core_ssh_interactive classifies ssh argv"
_nest_cases='
t() { REPLY=""; _core_ssh_interactive "$@" && r=yes || r=no; [[ $r == $exp ]] || { print -u2 "want $exp: ssh $*"; bad=1; }
      [[ $exp == no || $REPLY == *host* ]] || { print -u2 "host not named ($REPLY): ssh $*"; bad=1; }; }
bad=0
exp=yes; t host; t user@host; t -p 22 host; t -p22 host; t -A -i k host; t -J jump host
         t -t host tmux a; t -- host; t -o Port=2 host; t -L 8080:localhost:80 host
exp=no;  t host uptime; t -N -L 1:a:2 host; t -T host; t -f host; t -W h:22 jump
         t -O check host; t -G host; t -V; t; t -p 22
exit $bad'
if have zsh; then
  if out="$(zsh -fc "source '$HERE/zsh/30-functions.zsh' 2>/dev/null; $_nest_cases" 2>&1)"; then
    pass "ssh wrapper: logins are named, remote commands/-N/-f/-T/-W/-O are left alone"
  else fail "ssh wrapper misclassified: $out"; fi

  # An ssh login must not auto-attach tmux: Core sets the opt-out every OS layer reads.
  _autotmux() { # env assignments → what an OS layer would see
    env -u TMUX -u SSH_CONNECTION -u SSH_TTY -u DOTFILES_SSH_TMUX -u DOTFILES_NO_AUTOTMUX "$@" \
      zsh -fc "source '$HERE/zsh/30-functions.zsh' 2>/dev/null; print -r -- \"\${DOTFILES_NO_AUTOTMUX:-}\""
  }
  _ssh="SSH_CONNECTION=1.2.3.4 5 6.7.8.9 22"
  if [[ "$(_autotmux A=1)|$(_autotmux "$_ssh")|$(_autotmux "$_ssh" DOTFILES_SSH_TMUX=1)" == "|1|" ]]; then
    pass "auto-tmux: off for an ssh login, on locally and with DOTFILES_SSH_TMUX=1"
  else fail "auto-tmux opt-out is wrong for a local shell, an ssh login or DOTFILES_SSH_TMUX=1"; fi
else skip "zsh not installed"; fi

# Against a REAL private tmux server: during an ssh the local session's prefix, key table
# and bar are untouched (hiding them is what v7.20-v7.22 did), and only the pane is labelled.
hdr "ssh + tmux: tmux-nest.sh keeps the local tmux in charge (live tmux -S)"
NEST="$HERE/tmux/scripts/tmux-nest.sh"
if have tmux; then
  _nsock="$SANDBOX/nest.sock"
  _nt() { tmux -S "$_nsock" "$@" 2>/dev/null; }
  _nest() { TMUX="$_nsock,0,0" bash "$NEST" "$@"; }
  _nopts() { printf '%s/%s/%s' "$(_nt show -qv -t main prefix)" "$(_nt show -qv -t main key-table)" "$(_nt show -qv -t main status)"; }
  tmux -S "$_nsock" -f /dev/null new-session -d -s main -x 80 -y 20 2>/dev/null
  _nt set -g prefix C-a
  _p1="$(_nt display -p -t main '#{pane_id}')"
  _nest mark "$_p1" 'b#(x)ox.lan'
  if [[ "$(_nopts)" == "//" && "$(_nt show -pqv -t "$_p1" @dot_ssh)" == "bxox.lan" ]]; then
    pass "mark: names the server on the pane, sanitised; prefix, keys and bar untouched"
  else fail "mark: session=$(_nopts) host=$(_nt show -pqv -t "$_p1" @dot_ssh)"; fi
  _nest on "$_p1"
  if [[ "$(_nopts)" == "None/off/" ]]; then
    pass "F12 hands over the keys and leaves the bar up"
  else fail "F12 hand-over: $(_nopts), want None/off/"; fi
  _nest unmark "$_p1"
  if [[ "$(_nopts)" == "//" && -z "$(_nt show -pqv -t "$_p1" @dot_ssh)" ]]; then
    pass "unmark clears the label and a hand-over left on"
  else fail "unmark left: $(_nopts)"; fi
  # A session the old config left hidden comes back when the new one loads.
  _nt set -t main prefix None \; set -t main key-table off \; set -t main status off \; set -t main @dot_nest on
  _nest depth
  if [[ "$(_nopts)" == "//" ]]; then pass "a bar hidden by v7.20-v7.22 is restored on reload"
  else fail "old hidden bar not restored: $(_nopts)"; fi
  # A session that hides its own bar (the scratch and Claude pop-ups) is not ours to touch.
  _nt set -t main status off
  _nest depth
  if [[ "$(_nopts)" == "//off" ]]; then pass "a session's own hidden bar is left alone"
  else fail "depth changed a session's own status: $(_nopts)"; fi
  _nt set -u -t main status
  # Inside another tmux: C-b, and no bar until there is a second window. The values an
  # attaching ssh client would bring are put in by hand (-f /dev/null has no
  # LC_DOTFILES_DEPTH in update-environment). Twice, because writing the depth back into the
  # environment would count up on every attach.
  _nt set-environment -t main LC_DOTFILES_DEPTH 1
  _nt set-environment -t main SSH_CONNECTION "1.2.3.4 5 6.7.8.9 22"
  _nest depth
  _nest depth
  if [[ "$(_nt show -qv -t main @dot_depth)/$(_nt show -qv -t main @dot_remote)/$(_nopts)" == "2/1/C-b//off" ]]; then
    pass "a tmux inside a tmux reads L2, takes C-b and hides its bar, stable across recomputes"
  else fail "nested: $(_nt show -qv -t main @dot_depth)/$(_nt show -qv -t main @dot_remote)/$(_nopts)"; fi
  _nt new-window -d -t main
  _nest depth
  if [[ "$(_nopts)" == "C-b//" ]]; then pass "a second window brings the nested bar back"
  else fail "nested with two windows: $(_nopts)"; fi
  _nt set-environment -r -t main LC_DOTFILES_DEPTH
  _nest depth
  if [[ "$(_nopts)" == "//" ]]; then pass "attached at the console again, it is an ordinary session"
  else fail "un-nested session kept: $(_nopts)"; fi
  # F12 must not take the mouse away: an unbound wheel is dropped, so a server with no tmux
  # of its own could not be scrolled. Load tmux.conf's own `bind -T off` lines.
  _offbinds="$SANDBOX/off-binds.conf"
  grep -E '^bind -T off ' "$HERE/tmux/tmux.conf" >"$_offbinds"
  _nt source-file "$_offbinds"
  _miss=""
  for _k in F12 C-b WheelUpPane MouseDrag1Pane MouseDown1Pane; do
    _nt list-keys -T off "$_k" >/dev/null || _miss="$_miss $_k"
  done
  if [[ -z "$_miss" ]]; then
    pass "F12 keeps the mouse and a way back: F12/C-b/wheel/drag/click in the off table"
  else fail "off table is missing:$_miss"; fi
  _nt kill-server

  # A tmux without floating panes must start without an error. The old probe trusted
  # `list-commands new-pane`'s exit status, which is 0 either way, so every server start on
  # tmux < 3.7 opened on "unknown command: new-pane".
  _ksock="$SANDBOX/keys.sock"
  tmux -S "$_ksock" -f "$HERE/tmux/tmux.reset.conf" new-session -d -x 80 -y 20 2>/dev/null
  sleep 1
  if out="$(tmux -S "$_ksock" show-messages 2>/dev/null; tmux -S "$_ksock" capture-pane -p 2>/dev/null)" \
    && [[ "$out" != *"unknown command"* ]]; then
    pass "tmux.reset.conf loads with no unknown command on $(tmux -V)"
  else fail "tmux.reset.conf: $(grep 'unknown command' <<<"$out" | head -1)"; fi
  tmux -S "$_ksock" kill-server 2>/dev/null
else skip "tmux not installed"; fi

# A prompt must never be drawn on the ALTERNATE screen: output there never reaches tmux's
# history, and tmux 3.8 forwards the wheel instead of entering copy mode. Lift
# _core_altscreen_guard out of zsh/00-tools.zsh, leave a pane stuck on the alternate screen
# the way a killed TUI does, and check the next prompt brings it back with history intact.
hdr "alt-screen guard: a stuck alternate screen is left at the next prompt (live tmux -L)"
if have tmux && have zsh; then
  _azd="$SANDBOX/altzdot"
  mkdir -p "$_azd"
  { sed -n '/^  _core_altscreen_guard() {/,/^  }/p' "$HERE/zsh/00-tools.zsh"
    printf '%s\n' 'precmd_functions=(_core_altscreen_guard)' "PROMPT='%% '"
  } >"$_azd/.zshrc"
  _asock="$SANDBOX/alt.sock"
  _at() { tmux -S "$_asock" "$@" 2>/dev/null; }
  tmux -S "$_asock" -f /dev/null new-session -d -x 80 -y 10 "ZDOTDIR='$_azd' zsh -i" 2>/dev/null
  sleep 1
  _at send-keys 'printf "\033[?1049h"' Enter
  sleep 0.5
  _at send-keys 'seq 1 30' Enter
  sleep 0.5
  if [[ "$(_at display -p '#{alternate_on}')" == 0 && "$(_at display -p '#{history_size}')" -gt 0 ]]; then
    pass "a prompt after a stuck alternate screen is back on the main screen, history kept"
  else fail "alt-screen guard: alternate_on=$(_at display -p '#{alternate_on}') history=$(_at display -p '#{history_size}')"; fi
  _at kill-server
else skip "tmux or zsh not installed"; fi
