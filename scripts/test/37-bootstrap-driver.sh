# scripts/test/37-bootstrap-driver.sh — blib_main, the bootstrap driver (#976), driven end to end
# ──────────────────────────────────────────────────────────────────────────────
# A SOURCED FRAGMENT of scripts/test-core.sh, not a standalone script: it runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh.
#
# WHAT IT PINS. The driver is the shared skeleton nine bootstraps hand-rolled, so the
# contract worth a test is the ORDER and the GATING: a hook that must not run under
# --links-only, provisioning that must never run under --dry-run, an escalator demanded
# only when there is something to install, misses that change the exit code only under
# --strict, and a repo flag the driver hands to the hook rather than rejecting. Proven by
# a fixture repo — the real Core tree copied in, a fake role layer, and a bootstrap.sh
# whose hooks write their name to a log — so the assertions are about behaviour, not text.
if have git; then
  hdr "bootstrap driver (blib_main against a fixture repo)"
  BD="$SANDBOX/driver"
  rm -rf "$BD"
  mkdir -p "$BD/home" "$BD/config/tmux/plugins/tpm" "$BD/dotfiles/core" "$BD/dotfiles/defense/templates"
  # Same copy-per-directory as 34-link-run.sh, for the same reason (chmod +x inside
  # blib_link_core must never touch the checkout the audit is reading concurrently).
  for _bd_d in zsh nvim tmux vim git starship lazygit mise jujutsu atuin tealdeer sesh ssh bin lib linux-desktop; do
    [[ -e "$HERE/$_bd_d" ]] && cp -R "$HERE/$_bd_d" "$BD/dotfiles/core/$_bd_d"
  done
  printf '# fixture role layer\n' >"$BD/dotfiles/defense/defense.zsh"
  printf 'fixture template\n' >"$BD/dotfiles/defense/templates/README"
  cat >"$BD/dotfiles/bootstrap.sh" <<'FIX'
#!/usr/bin/env bash
set -euo pipefail
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
source "$DOTFILES/core/lib/ux.sh"
source "$DOTFILES/core/lib/bootstrap-lib.sh"
BOOTSTRAP_NAME="Fixture"
BOOTSTRAP_ROLE=defense
BOOTSTRAP_LOGIN_SHELL=0
DO_CHECK=1
_log() { printf '%s\n' "$1" >>"${FIX_LOG:?}"; }
bootstrap_usage() { printf 'fixture bootstrap — wires a fake role layer\n  --no-check   skip the probe\n'; }
bootstrap_flag() {
  case "$1" in
  --no-check) DO_CHECK=0; return 0 ;;
  --fix-policy=*) BOOTSTRAP_STRICT_DEFAULT=1; BOOTSTRAP_FAIL_EXIT="${1#*=}"; return 0 ;;
  --fix-take) _log "flag:$2"; return 2 ;;
  esac
  return 1
}
bootstrap_guard() { _log guard; }
# `((BLIB_DRY))` BARE, on purpose: the fixture runs under set -u, so this line is the
# regression test for a driver that leaves the knob unset on a real run (Debian#78).
bootstrap_check() { ((DO_CHECK)) || return 0; ((BLIB_DRY)) && _log dry; _log check; }
[[ "${FIX_LAZY:-0}" != 0 ]] && BOOTSTRAP_SU=lazy
if [[ "${FIX_PROVISION:-0}" != 0 ]]; then
  bootstrap_provision() {
    _log provision
    # Under lazy the driver must have resolved nothing and primed nothing before us.
    [[ "${BOOTSTRAP_SU:-}" == lazy && -z "${BLIB_SU+x}" && -z "${BLIB_SUDO_KEEPALIVE_PID:-}" ]] && _log lazy-clean
    [[ "${FIX_FAIL:-0}" != 0 ]] && blib_note_fail "fixture step did not complete"
    return 0
  }
fi
# The desktop (--desktop): the hook is what makes the flag exist. The font is stubbed present
# and the services stood down, so the case needs no network and no root.
blib_is_wsl() { [[ "${FIX_WSL:-0}" != 0 ]]; }
if [[ "${FIX_DESKTOP:-0}" != 0 ]]; then
  BOOTSTRAP_DESKTOP_SERVICES=0
  bootstrap_desktop() { _log "desktop:$BLIB_DESKTOP"; }
  fc-list() { [[ "${FIX_FONT:-present}" != present ]] || printf 'CaskaydiaCove Nerd Font\nJetBrainsMono Nerd Font\n'; }
  curl() { while (($#)); do [[ "$1" == -o ]] && printf 'not the font\n' >"$2"; shift; done; }
fi
bootstrap_wire_pre_loader() { _log wire_pre; [[ -e "$HOME/.zshrc" ]] && _log "LOADER-ALREADY-WRITTEN"; return 0; }
# FIX_ABORT fails the last wire hook under set -e: the links above it are made, and the run
# still must not leave a fresh relink stamp (#1154).
bootstrap_wire_post_loader() {
  _log wire_post
  if [[ "${FIX_ABORT:-0}" != 0 ]]; then return 1; fi
  blib_link "$DOTFILES/defense/defense.zsh" "$CONFIG/fixture-extra.zsh"
}
bootstrap_closing() { _log "closing:$1"; BLIB_NEXT_HINT="then: exec zsh"; return 0; }
blib_main "$@"
FIX
  # A consumer's provenance record, so the driver has something to stamp against (#1154).
  printf 'core_version=9.9.9\ncore_sha=%s\ncore_tag=v9.9.9\n' 3ab9c385e4a6b411556cf3ed2efeeb71b038b536 >"$BD/dotfiles/core.lock"
  _bd_run() { # _bd_run <log-name> <args…> — sets BD_OUT / BD_RC; fresh HOME+config each time
    local log="$BD/$1.log"; shift
    rm -rf "${BD:?}/home" "${BD:?}/config"
    mkdir -p "$BD/home" "$BD/config/tmux/plugins/tpm"
    # BD_PRELINK=<checkout>: a Core loader already linked from ANOTHER checkout, as a box
    # carrying an OS and a role repo has after the other one's bootstrap (#1211).
    if [[ -n "${BD_PRELINK:-}" ]]; then
      mkdir -p "$BD/config/zsh"
      ln -s "$BD_PRELINK/core/zsh/loader.zsh" "$BD/config/zsh/loader.zsh"
    fi
    : >"$log"
    local -a _bd_env=(HOME="$BD/home" XDG_CONFIG_HOME="$BD/config" FIX_LOG="$log"
      FIX_PROVISION="${FIX_PROVISION:-0}" FIX_FAIL="${FIX_FAIL:-0}" FIX_LAZY="${FIX_LAZY:-0}"
      FIX_DESKTOP="${FIX_DESKTOP:-0}" FIX_FONT="${FIX_FONT:-present}" FIX_WSL="${FIX_WSL:-0}"
      FIX_ABORT="${FIX_ABORT:-0}" XDG_STATE_HOME="$BD/state"
      BLIB_ONLY="" BLIB_SKIP="")
    # BLIB_SU is set EMPTY (what CI does) unless a case needs the driver to see it unset.
    [[ "${BD_UNSET_SU:-0}" != 0 ]] || _bd_env+=(BLIB_SU='')
    BD_OUT="$(cd "$BD/dotfiles" && env -u BLIB_SU "${_bd_env[@]}" bash ./bootstrap.sh "$@" 2>&1)" && BD_RC=0 || BD_RC=$?
    BD_LOG="$(tr '\n' ' ' <"$log")"
    BD_LOG="${BD_LOG% }"
  }

  # ── help + usage errors ────────────────────────────────────────────────────
  _bd_run help --help
  if [[ $BD_RC -eq 0 && "$BD_OUT" == *"fixture bootstrap"*"--no-check"*"--links-only"*"--strict"* ]]; then
    pass "driver: --help prints the repo's banner and flags, then the shared flags, exit 0"
  else
    fail "driver: --help (rc=$BD_RC): $BD_OUT"
  fi
  _bd_run bogus --bogus
  if [[ $BD_RC -eq 2 && "$BD_OUT" == *"unknown flag: --bogus"* && -z "$BD_LOG" ]]; then
    pass "driver: an unknown flag exits 2 before any hook runs"
  else
    fail "driver: unknown flag (rc=$BD_RC, log='$BD_LOG'): $BD_OUT"
  fi
  _bd_run onlyval --only
  if [[ $BD_RC -eq 2 && "$BD_OUT" == *"--only requires module names"* ]]; then
    pass "driver: --only with no value is a usage error, not an empty selector"
  else
    fail "driver: bare --only (rc=$BD_RC): $BD_OUT"
  fi

  # ── --desktop: only where the repo declares bootstrap_desktop ───────────────
  _bd_run desk-nohook --desktop
  if [[ $BD_RC -eq 2 && "$BD_OUT" == *"unknown flag: --desktop"* && "$BD_OUT" != *"--desktop           also"* ]]; then
    pass "driver: --desktop is unknown, and absent from --help, in a repo without bootstrap_desktop"
  else
    fail "driver: --desktop without the hook (rc=$BD_RC): $BD_OUT"
  fi
  FIX_PROVISION=1 FIX_DESKTOP=1 _bd_run desk-full --desktop
  _bd_desk=ok
  for _bd_d in i3 polybar picom alacritty ghostty; do
    [[ -L "$BD/config/$_bd_d" && -d "$BD/config/$_bd_d/" ]] || _bd_desk="$_bd_d not linked"
  done
  [[ -L "$BD/home/.xsession" && -x "$BD/home/.xsession" ]] || _bd_desk="the .xsession link is missing"
  if [[ $BD_RC -eq 0 && "$BD_LOG" == *"provision desktop:1 wire_pre"* && $_bd_desk == ok ]]; then
    pass "driver: --desktop runs the repo's packages after provisioning, then links the configs and ~/.xsession"
  else
    fail "driver: --desktop ($_bd_desk, rc=$BD_RC, log='$BD_LOG'): $BD_OUT"
  fi
  FIX_PROVISION=1 FIX_DESKTOP=1 _bd_run desk-off
  if [[ $BD_RC -eq 0 && "$BD_LOG" != *desktop* && ! -e "$BD/config/i3" && ! -e "$BD/home/.xsession" ]]; then
    pass "driver: without the flag a repo that has the desktop installs and links none of it"
  else
    fail "driver: desktop leaked into a plain run (rc=$BD_RC, log='$BD_LOG')"
  fi
  FIX_PROVISION=1 FIX_DESKTOP=1 _bd_run desk-dry --desktop --dry-run
  if [[ $BD_RC -eq 0 && "$BD_LOG" != *desktop* && ! -e "$BD/config/i3" && "$BD_OUT" == *"(dry run) would install the desktop packages"* ]]; then
    pass "driver: --desktop --dry-run says what it would do and does none of it"
  else
    fail "driver: --desktop --dry-run (rc=$BD_RC, log='$BD_LOG'): $BD_OUT"
  fi
  FIX_PROVISION=1 FIX_DESKTOP=1 FIX_WSL=1 _bd_run desk-wsl --desktop
  if [[ $BD_RC -eq 0 && "$BD_LOG" != *desktop* && ! -e "$BD/config/i3" && "$BD_OUT" == *"--desktop under WSL"* ]]; then
    pass "driver: --desktop under WSL is skipped with a reason, and the rest of the run completes"
  else
    fail "driver: --desktop under WSL (rc=$BD_RC, log='$BD_LOG'): $BD_OUT"
  fi
  FIX_PROVISION=1 FIX_DESKTOP=1 FIX_FONT=absent _bd_run desk-font --desktop
  if [[ $BD_RC -eq 0 && "$BD_OUT" == *"nerd font CaskaydiaCove: SHA-256 mismatch"* && "$BD_OUT" == *"nerd font JetBrainsMono: SHA-256 mismatch"* && ! -d "$BD/home/.local/share/fonts" ]]; then
    pass "driver: a font download with the wrong SHA-256 is refused, reported, and installs nothing"
  else
    fail "driver: font hash gate (rc=$BD_RC): $BD_OUT"
  fi
  # blib_build_xrdp is for a distro with no package. git is stubbed to fail, so this never
  # touches the network: a packaged xrdp must not reach it, and a failed build is reported.
  mkdir -p "$BD/xrdp-bin" "$BD/nogit-bin"
  printf '#!/bin/sh\nexit 0\n' >"$BD/xrdp-bin/xrdp"
  printf '#!/bin/sh\necho git-called; exit 1\n' >"$BD/nogit-bin/git"
  chmod +x "$BD/xrdp-bin/xrdp" "$BD/nogit-bin/git"
  # shellcheck disable=SC2016  # expanded by the child bash
  _bd_desk='source "$1/lib/ux.sh"; source "$1/lib/bootstrap-lib.sh"; source "$1/lib/desktop-lib.sh"; blib_build_xrdp; blib_failed_count'
  BD_OUT="$(PATH="$BD/xrdp-bin:$BD/nogit-bin:$PATH" TMPDIR="$BD" bash -c "$_bd_desk" _ "$HERE" 2>&1)"
  if [[ "$BD_OUT" == 0 || -r /usr/local/share/xrdp/dotgibson-build ]]; then
    pass "desktop: an xrdp the distro packages is never replaced by the source build"
  else
    fail "desktop: blib_build_xrdp with xrdp on PATH: $BD_OUT"
  fi
  if command -v xrdp >/dev/null 2>&1 || [[ -x /usr/sbin/xrdp || -r /usr/local/share/xrdp/dotgibson-build ]]; then
    skip "desktop: the failed-build report (this host has a real xrdp)"
  else
    BD_OUT="$(PATH="$BD/nogit-bin:$PATH" TMPDIR="$BD" bash -c "$_bd_desk" _ "$HERE" 2>&1)"
    if [[ "$BD_OUT" == *"xrdp: the source build failed"* && "$BD_OUT" == *1 ]]; then
      pass "desktop: a source build that fails is reported, and the run goes on"
    else
      fail "desktop: blib_build_xrdp with a failing git: $BD_OUT"
    fi
  fi
  # A packaged xrdp can start with no certificate and no X server behind it (Alpine's did).
  mkdir -p "$BD/xrdp-etc"
  printf 'certificate=\nkey_file=\n' >"$BD/xrdp-etc/xrdp.ini"
  # Long enough that cutting the read short breaks the pipe, which `set -o pipefail` (every OS
  # bootstrap sets it) turns into the end of the run.
  {
    printf '[Xvnc]\nparam=Xvnc\n[Xorg]\nparam=/nonexistent-xorg\n'
    awk 'BEGIN { for (i = 0; i < 20000; i++) print "param=-filler" }'
  } >"$BD/xrdp-etc/sesman.ini"
  # shellcheck disable=SC2016  # expanded by the child bash
  _bd_desk='set -euo pipefail; source "$1/lib/ux.sh"; source "$1/lib/bootstrap-lib.sh"; source "$1/lib/desktop-lib.sh"; BLIB_SU=""; _blib_desktop_xrdp_ready "$2"; blib_failed_count'
  BD_OUT="$(TMPDIR="$BD" bash -c "$_bd_desk" _ "$HERE" "$BD/xrdp-etc" 2>&1)"
  if ! command -v openssl >/dev/null 2>&1; then
    skip "desktop: the missing xrdp certificate (no openssl here)"
  elif openssl x509 -noout -in "$BD/xrdp-etc/cert.pem" 2>/dev/null && [[ -s "$BD/xrdp-etc/key.pem" ]]; then
    pass "desktop: a missing xrdp certificate is made"
  else
    fail "desktop: no xrdp certificate was made: $BD_OUT"
  fi
  # The count at the end proves the run got there: 1, or 2 where openssl is missing too.
  if [[ "$BD_OUT" == *"starts '/nonexistent-xorg', which is not installed"*[12] ]]; then
    pass "desktop: an xrdp whose X server is missing is reported"
  else
    fail "desktop: xrdp with no X server went unreported: $BD_OUT"
  fi

  # The menu bar and the drawn wallpaper: what a distro that ships neither gets. The stubs
  # report one panel along the top edge and no running process, so host-panel ends at once.
  mkdir -p "$BD/desk-bin" "$BD/desk-home"
  printf '#!/bin/sh\nexit 0\n' >"$BD/desk-bin/xfce4-panel"
  printf '#!/bin/sh\nexit 1\n' >"$BD/desk-bin/pgrep"
  # shellcheck disable=SC2016  # expanded by the stub
  printf '#!/bin/sh\ncase "$1" in search) echo 1 ;; getwindowgeometry) printf "X=0\\nY=0\\nWIDTH=1440\\nHEIGHT=28\\n" ;; esac\n' >"$BD/desk-bin/xdotool"
  printf '#!/bin/sh\nexit 0\n' >"$BD/desk-bin/i3-msg"
  chmod +x "$BD/desk-bin/"*
  _bd_desk="$BD/desk-home/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
  _bd_panel() {
    BD_OUT="$(env -u XDG_CONFIG_HOME PATH="$BD/desk-bin:$PATH" HOME="$BD/desk-home" XDG_RUNTIME_DIR="$BD" DISPLAY=:97 \
      bash "$HERE/linux-desktop/i3/host-panel" 2>&1)"
  }
  if grep -q 'p=6;' /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml 2>/dev/null || command -v xfce4-session >/dev/null 2>&1; then
    skip "desktop: the menu bar's own layout (this host has an Xfce set-up)"
  else
    _bd_panel
    if [[ -z "$BD_OUT" && "$(grep -c '<property name="panel-[0-9]*"' "$_bd_desk" 2>/dev/null)" == 1 ]] &&
      grep -q 'value="p=6;x=0;y=0"' "$_bd_desk" && [[ "$(grep -o 'type="double" value="[01]\.[0-9]*"' "$_bd_desk" | wc -l)" -eq 4 ]]; then
      pass "desktop: a box with no panel set-up gets one bar along the top edge"
    else
      fail "desktop: host-panel wrote no usable layout: $BD_OUT $(cat "$_bd_desk" 2>/dev/null)"
    fi
    printf 'mine\n' >"$_bd_desk"
    _bd_panel
    if [[ "$(cat "$_bd_desk")" == mine ]]; then
      pass "desktop: a panel set-up that is already there is left alone"
    else
      fail "desktop: host-panel overwrote an existing panel set-up"
    fi
  fi
  unset -f _bd_panel
  unset _bd_desk

  # A checkout that moved leaves the bar's font link dead while fc-list still names the font.
  mkdir -p "$BD/desk-home/.local/share/fonts"
  _bd_caps="$BD/desk-home/.local/share/fonts/dotgibson-caps.otf"
  ln -sfn "$BD/gone/dotgibson-caps.otf" "$_bd_caps"
  for _bd_stub in polybar polybar-msg fc-cache; do printf '#!/bin/sh\nexit 0\n' >"$BD/desk-bin/$_bd_stub"; done
  printf '#!/bin/sh\necho "x.otf: dotgibson caps:style=Regular"\n' >"$BD/desk-bin/fc-list"
  chmod +x "$BD/desk-bin/"*
  PATH="$BD/desk-bin:$PATH" HOME="$BD/desk-home" bash "$HERE/linux-desktop/polybar/launch.sh" >/dev/null 2>&1
  if [[ -s "$_bd_caps" ]]; then
    pass "desktop: the bar's font link follows a checkout that moved"
  else
    fail "desktop: a dead font link stayed dead: $(readlink "$_bd_caps")"
  fi
  unset _bd_caps _bd_stub

  # FreeBSD has no /proc, /sys or logind. bash takes OSTYPE from the environment, so stubs of
  # its commands drive the same scripts here. Output is trimmed from a real 15.2 machine's shape.
  mkdir -p "$BD/fbsd-bin" "$BD/fbsd-rcd" "$BD/fbsd-run" "$BD/runit-bin"
  cat >"$BD/fbsd-bin/sysctl" <<'STUB'
#!/bin/sh
shift
for k; do
  case "$k" in
    kern.cp_time) echo "${CP_TIME:-100 0 100 0 800}" ;;
    vm.stats.vm.v_page_count) echo 1000 ;;
    hw.pagesize) echo 4096 ;;
    vm.stats.vm.v_free_count) echo 100 ;;
    vm.stats.vm.v_inactive_count) echo 80 ;;
    vm.stats.vm.v_laundry_count) echo 20 ;;
    kstat.zfs.misc.arcstats.size) [ -z "${ARC:-}" ] || echo "$ARC" ;;
    hw.acpi.battery.life) [ -z "${BAT:-}" ] || echo "${BAT% *}" ;;
    hw.acpi.battery.state) [ -z "${BAT:-}" ] || echo "${BAT#* }" ;;
  esac
done
STUB
  # shellcheck disable=SC2016  # expanded by the stubs
  {
    printf '#!/bin/sh\nprintf "   route to: default\\n  interface: em0\\n"\n' >"$BD/fbsd-bin/route"
    printf '#!/bin/sh\necho "Name Mtu Network Address Ipkts Ierrs Idrop Ibytes Opkts Oerrs Obytes Coll"\necho "$2 1500 <Link#1> ${MAC-58:9c:fc:00:00:01} 9 0 0 ${RX:-1000} 8 0 ${TX:-2000} 0"\n' >"$BD/fbsd-bin/netstat"
    printf '#!/bin/sh\necho "sysrc $*" >>"$FBSD_LOG"\n' >"$BD/fbsd-bin/sysrc"
    printf '#!/bin/sh\necho "service $*" >>"$FBSD_LOG"\n[ "$2" = start ] && : >"$FBSD_LOG.$1"\n[ -e "$FBSD_LOG.$1" ]\n' >"$BD/fbsd-bin/service"
    printf '#!/bin/sh\necho "shutdown $*" >>"$FBSD_LOG"\nexit "${SHUTDOWN_RC:-0}"\n' >"$BD/fbsd-bin/shutdown"
    printf '#!/bin/sh\necho "sudo $*" >>"$FBSD_LOG"\nexit 1\n' >"$BD/fbsd-bin/sudo"
    printf '#!/bin/sh\necho "alacritty $*" >>"$FBSD_LOG"\n' >"$BD/fbsd-bin/alacritty"
    printf '#!/bin/sh\nexit 0\n' >"$BD/fbsd-rcd/xrdp-sesman"
  }
  chmod +x "$BD/fbsd-bin/"* "$BD/fbsd-rcd/xrdp-sesman"
  _bd_fbsd() { # <script> [args…] — one bar script as FreeBSD would run it
    local s="$1"
    shift
    PATH="$BD/fbsd-bin:$PATH" OSTYPE=freebsd15.2 XDG_RUNTIME_DIR="$BD/fbsd-run" FBSD_LOG="$BD/fbsd.log" \
      bash "$HERE/linux-desktop/polybar/scripts/$s" "$@" 2>&1
  }
  _bd_fbsd load.sh cpu >/dev/null
  # +50 busy of +100 since the call before
  BD_OUT="$(CP_TIME="125 5 110 10 850" _bd_fbsd load.sh cpu)|$(_bd_fbsd load.sh memory)|$(ARC=1638400 _bd_fbsd load.sh memory)"
  BD_OUT="$BD_OUT|$(_bd_fbsd load.sh battery)|$(BAT="-1 7" _bd_fbsd load.sh battery)|$(BAT="55 1" _bd_fbsd load.sh battery)|$(BAT="90 2" _bd_fbsd load.sh battery)"
  if [[ "$BD_OUT" == *" 50"*"|"*" 80"*"|"*" 40"*"|||"*" 55"*"|"*" 90"* ]]; then
    pass "desktop: the bar's cpu, memory and battery readouts work on FreeBSD"
  else
    fail "desktop: FreeBSD load.sh: $BD_OUT"
  fi
  _bd_fbsd net.sh >/dev/null
  sleep 1
  BD_OUT="$(RX=99999000 TX=2000 _bd_fbsd net.sh)|$(MAC='' RX=99999000 TX=2000 _bd_fbsd net.sh)"
  # shellcheck disable=SC2016  # expanded by the child bash
  if ! bash -c '[ -n "${EPOCHREALTIME:-}" ]'; then
    skip "desktop: FreeBSD's network readout (it needs bash 5, and this one is older)"
  elif [[ "$BD_OUT" == *↓[0-9]*M\ ↑0B\|*↓0B\ ↑0B ]]; then
    pass "desktop: the bar's network readout works on FreeBSD, with or without a hardware address"
  else
    fail "desktop: FreeBSD net.sh: $BD_OUT"
  fi
  : >"$BD/fbsd.log"
  _bd_fbsd power-menu.sh poweroff
  SHUTDOWN_RC=1 _bd_fbsd power-menu.sh reboot
  if [[ "$(tr '\n' '|' <"$BD/fbsd.log")" == "shutdown -p now|shutdown -r now|sudo -n shutdown -r now|alacritty -T reboot -e sudo shutdown -r now|" ]]; then
    pass "desktop: FreeBSD's power menu shuts down directly, or asks for the password in a terminal"
  else
    fail "desktop: FreeBSD power-menu.sh ran: $(cat "$BD/fbsd.log")"
  fi
  # On Linux logind refuses the same to someone signed in over RDP.
  # shellcheck disable=SC2016  # expanded by the stub
  printf '#!/bin/sh\necho "systemctl $*" >>"$FBSD_LOG"\nexit "${SYSTEMCTL_RC:-0}"\n' >"$BD/runit-bin/systemctl"
  chmod +x "$BD/runit-bin/systemctl"
  : >"$BD/fbsd.log"
  for BD_OUT in 0 1; do
    PATH="$BD/runit-bin:$BD/fbsd-bin:$PATH" OSTYPE=linux-gnu XDG_RUNTIME_DIR="$BD/fbsd-run" FBSD_LOG="$BD/fbsd.log" \
      SYSTEMCTL_RC="$BD_OUT" bash "$HERE/linux-desktop/polybar/scripts/power-menu.sh" poweroff
  done
  if [[ "$(tr '\n' '|' <"$BD/fbsd.log")" == "systemctl --no-ask-password poweroff|systemctl --no-ask-password poweroff|sudo -n systemctl --no-ask-password poweroff|alacritty -T poweroff -e sudo systemctl --no-ask-password poweroff|" ]]; then
    pass "desktop: the power menu asks for the password when logind refuses, as it does over RDP"
  else
    fail "desktop: power-menu.sh with a refusing logind ran: $(cat "$BD/fbsd.log")"
  fi
  # The RDP session's language: one that is not installed falls back to a UTF-8 one.
  mkdir -p "$BD/wm-home"
  # shellcheck disable=SC2016 # $LANG is for the script being written
  printf '#!/bin/sh\necho "LANG=$LANG"\n' >"$BD/wm-home/.xsession"
  chmod +x "$BD/wm-home/.xsession"
  sed -n "/<<'WM'/,/^WM\$/p" "$HERE/lib/desktop-lib.sh" | sed -e '1d;$d' -e '/\/etc\/profile/d' >"$BD/startwm"
  BD_OUT="$(env -u LC_ALL -u LC_CTYPE HOME="$BD/wm-home" LANG=xx_XX.UTF-8 DBUS_SESSION_BUS_ADDRESS=none sh "$BD/startwm" 2>&1)"
  if [[ "$BD_OUT" == LANG=C.UTF-8 || "$BD_OUT" == LANG=xx_XX.UTF-8 && -z "$(command -v locale)" ]]; then
    pass "desktop: an RDP session with a missing language falls back to C.UTF-8"
  else
    fail "desktop: an RDP session with a missing language got: $BD_OUT"
  fi
  : >"$BD/fbsd.log"
  # shellcheck disable=SC2016  # expanded by the child bash
  BD_OUT="$(PATH="$BD/fbsd-bin:$PATH" FBSD_LOG="$BD/fbsd.log" _BLIB_RCD="$BD/fbsd-rcd" bash -c \
    'source "$1/lib/ux.sh"; source "$1/lib/bootstrap-lib.sh"; source "$1/lib/desktop-lib.sh"; BLIB_SU=""; _blib_desktop_service xrdp-sesman absent; blib_failed_count' _ "$HERE" 2>&1)"
  if [[ -d /run/systemd/system || -d /run/openrc ]]; then
    skip "desktop: FreeBSD's services (this host has its own service manager)"
  elif [[ "$BD_OUT" == 0 && "$(tr '\n' '|' <"$BD/fbsd.log")" == "sysrc xrdp_sesman_enable=YES|service xrdp-sesman status|service xrdp-sesman start|service xrdp-sesman status|" ]]; then
    pass "desktop: FreeBSD services are enabled in rc.conf and started; an absent one is skipped"
  else
    fail "desktop: FreeBSD services ($BD_OUT): $(cat "$BD/fbsd.log")"
  fi
  unset -f _bd_fbsd

  # Void's runit: written for a source-built xrdp, linked into the default runlevel, started
  # only while runit runs. A second run changes nothing.
  mkdir -p "$BD/runit-bin" "$BD/runit/etc/runit/runsvdir/default"
  # shellcheck disable=SC2016  # expanded by the stub
  printf '#!/bin/sh\necho "sv $1 ${2##*/}" >>"$SV_LOG"\n[ "$1" = start ] || echo "${SV_SAYS:-run}: $2: (pid 1) 1s"\n' >"$BD/runit-bin/sv"
  chmod +x "$BD/runit-bin/sv"
  _bd_runit() {
    : >"$BD/sv.log"
    # shellcheck disable=SC2016  # expanded by the child bash
    BD_OUT="$(PATH="$BD/runit-bin:$PATH" SV_LOG="$BD/sv.log" SV_SAYS="${1:-run}" _BLIB_RUNIT="$BD/runit" bash -c \
      'source "$1/lib/ux.sh"; source "$1/lib/bootstrap-lib.sh"; source "$1/lib/desktop-lib.sh"; BLIB_SU=""; _blib_xrdp_runit; _blib_desktop_service xrdp absent; blib_failed_count' _ "$HERE" 2>&1)"
  }
  if [[ -d /run/systemd/system || -d /run/openrc ]]; then
    skip "desktop: runit's services (this host has its own service manager)"
  else
    _bd_runit
    if [[ "$BD_OUT" == 0 && ! -s "$BD/sv.log" && -x "$BD/runit/etc/sv/xrdp-sesman/run" && "$(readlink "$BD/runit/etc/runit/runsvdir/default/xrdp")" == /etc/sv/xrdp && ! -L "$BD/runit/etc/runit/runsvdir/default/absent" ]]; then
      pass "desktop: runit services are written and enabled, and not started while runit is not running"
    else
      fail "desktop: runit services, runit not running ($BD_OUT): $(cat "$BD/sv.log")"
    fi
    mkdir -p "$BD/runit/run/runit/runsvdir/current"
    _bd_runit
    if [[ "$BD_OUT" == 0 && "$(tr '\n' '|' <"$BD/sv.log")" == "sv start xrdp|sv status xrdp|" ]]; then
      pass "desktop: a running runit starts the service, and a second run keeps the link"
    else
      fail "desktop: runit services, runit running ($BD_OUT): $(cat "$BD/sv.log")"
    fi
    _bd_runit down
    if [[ "$BD_OUT" == *"xrdp: could not enable the service"* ]]; then
      pass "desktop: a runit service that does not stay up is reported"
    else
      fail "desktop: a runit service that is down was not reported: $BD_OUT"
    fi
  fi
  unset -f _bd_runit

  # ── links-only: wiring, no probe, no provisioning, no escalator demanded ───
  FIX_PROVISION=1 _bd_run links --links-only
  if [[ $BD_RC -eq 0 && "$BD_LOG" == "guard wire_pre wire_post closing:0" ]]; then
    pass "driver: --links-only runs guard → wire_pre → loader → wire_post → closing and skips the probe and provisioning"
  else
    fail "driver: --links-only order (rc=$BD_RC, log='$BD_LOG'): $BD_OUT"
  fi
  if [[ -L "$BD/config/zsh/85-defense.zsh" && -L "$BD/config/defense/templates" && -L "$BD/config/fixture-extra.zsh" && -L "$BD/config/zsh/loader.zsh" ]]; then
    pass "driver: Core, the band-85 role layer, its templates and the repo's extra link are wired"
  else
    fail "driver: links missing after --links-only under $BD/config"
  fi
  if grep -q 'dotfiles-managed v4' "$BD/home/.zshrc" 2>/dev/null; then
    pass "driver: the managed ~/.zshrc loader is written"
  else
    fail "driver: ~/.zshrc is not the managed loader"
  fi
  if [[ "$BD_OUT" == *"Fixture bootstrap complete — then: exec zsh"* ]]; then
    pass "driver: the closing line names the repo and honours BLIB_NEXT_HINT from the closing hook"
  else
    fail "driver: closing line not as expected: $(printf '%s' "$BD_OUT" | tail -2)"
  fi

  # ── full run: guard → check → provision → wire_extra → closing ─────────────
  FIX_PROVISION=1 _bd_run full
  if [[ $BD_RC -eq 0 && "$BD_LOG" == "guard check provision wire_pre wire_post closing:0" ]]; then
    pass "driver: a full run orders guard → check → provision → wire_pre → wire_post → closing (pre-loader before the loader is written)"
  else
    fail "driver: full-run order (rc=$BD_RC, log='$BD_LOG'): $(printf '%s' "$BD_OUT" | tail -3)"
  fi
  FIX_PROVISION=1 _bd_run nocheck --no-check
  if [[ $BD_RC -eq 0 && "$BD_LOG" == "guard provision wire_pre wire_post closing:0" ]]; then
    pass "driver: a repo flag (--no-check) is consumed by bootstrap_flag and honoured"
  else
    fail "driver: --no-check via the flag hook (rc=$BD_RC, log='$BD_LOG')"
  fi

  # ── dry-run: probe yes, provisioning never, nothing written ────────────────
  FIX_PROVISION=1 _bd_run dry --dry-run
  if [[ $BD_RC -eq 0 && "$BD_LOG" == "guard dry check wire_pre wire_post closing:0" && ! -e "$BD/config/zsh/85-defense.zsh" && ! -e "$BD/home/.zshrc" ]]; then
    pass "driver: --dry-run runs the probe, skips provisioning, and writes nothing"
  else
    fail "driver: --dry-run (rc=$BD_RC, log='$BD_LOG', wrote something under $BD/config/zsh)"
  fi
  if [[ "$BD_OUT" == *"dry run complete"* ]]; then
    pass "driver: a dry run closes as a dry run, not as a completed bootstrap"
  else
    fail "driver: dry-run closing line: $(printf '%s' "$BD_OUT" | tail -1)"
  fi

  # ── the failure tally and --strict ─────────────────────────────────────────
  FIX_PROVISION=1 FIX_FAIL=1 _bd_run miss
  if [[ $BD_RC -eq 0 && "$BD_LOG" == *"closing:1" && "$BD_OUT" == *"1 step(s) did not complete"* && "$BD_OUT" == *"finished WITH the misses above"* ]]; then
    pass "driver: a recorded miss is reported, hands degraded=1 to the closing hook, and still exits 0"
  else
    fail "driver: miss without --strict (rc=$BD_RC, log='$BD_LOG'): $(printf '%s' "$BD_OUT" | tail -3)"
  fi
  FIX_PROVISION=1 FIX_FAIL=1 _bd_run strict --strict
  if [[ $BD_RC -eq 1 && "$BD_OUT" == *"exiting non-zero (--strict)"* ]]; then
    pass "driver: the same miss under --strict exits 1"
  else
    fail "driver: miss under --strict (rc=$BD_RC): $(printf '%s' "$BD_OUT" | tail -2)"
  fi

  # ── declared exit policy: BOOTSTRAP_STRICT_DEFAULT / BOOTSTRAP_FAIL_EXIT ───
  FIX_PROVISION=1 FIX_FAIL=1 _bd_run policy2 --fix-policy=2
  if [[ $BD_RC -eq 2 && "$BD_OUT" == *"exiting non-zero"* ]]; then
    pass "driver: BOOTSTRAP_STRICT_DEFAULT=1 + BOOTSTRAP_FAIL_EXIT=2 make a miss exit 2 with no --strict (openSUSE's contract)"
  else
    fail "driver: declared exit policy (rc=$BD_RC): $(printf '%s' "$BD_OUT" | tail -2)"
  fi
  FIX_PROVISION=1 _bd_run flagval --fix-take next-value
  if [[ $BD_RC -eq 0 && "$BD_LOG" == "flag:next-value guard check provision wire_pre wire_post closing:0" ]]; then
    pass "driver: a bootstrap_flag that returns 2 consumes the value after it (the driver shifts twice)"
  else
    fail "driver: flag with value (rc=$BD_RC, log='$BD_LOG'): $(printf '%s' "$BD_OUT" | tail -2)"
  fi

  # ── BOOTSTRAP_SU=lazy: the hook owns escalation and the keepalive ──────────
  # BLIB_SU is deliberately UNSET here (the harness sets it empty for every other case):
  # an unset BLIB_SU is what lets blib_resolve_su probe, and the point is that the driver
  # must not probe, resolve or prime anything before a lazy hook decides it needs to.
  FIX_PROVISION=1 FIX_LAZY=1 BD_UNSET_SU=1 _bd_run lazy
  if [[ $BD_RC -eq 0 && "$BD_LOG" == "guard check provision lazy-clean wire_pre wire_post closing:0" ]]; then
    pass "driver: BOOTSTRAP_SU=lazy runs the provision hook with no escalator resolved and no keepalive primed"
  else
    fail "driver: lazy escalation (rc=$BD_RC, log='$BD_LOG'): $(printf '%s' "$BD_OUT" | tail -2)"
  fi

  # ── module selection reaches blib_select ───────────────────────────────────
  _bd_run skip --links-only --skip=zsh
  if [[ $BD_RC -eq 0 && ! -e "$BD/config/zsh/85-defense.zsh" && -L "$BD/config/starship.toml" ]]; then
    pass "driver: --skip=zsh drops the zsh group (and the role stage that rides it) while the rest wires"
  else
    fail "driver: --skip=zsh (rc=$BD_RC): 85-defense present=$([[ -e "$BD/config/zsh/85-defense.zsh" ]] && echo yes || echo no)"
  fi
  _bd_run badsel --links-only --only=nope
  if [[ $BD_RC -ne 0 && -z "$BD_LOG" ]]; then
    pass "driver: a malformed --only aborts before any hook runs (blib_select's own exit)"
  else
    fail "driver: --only=nope (rc=$BD_RC, log='$BD_LOG')"
  fi

  # ── the host's relink stamp (#1154) ────────────────────────────────────────
  # $BD/state survives _bd_run's HOME reset on purpose: "an aborted run leaves the OLD stamp"
  # is only provable with an old stamp in place. Seeded with a sentinel sha that no run writes.
  _bd_stamp="$BD/state/dotfiles-core/bootstrap.lock"
  _bd_seed() { mkdir -p "${_bd_stamp%/*}"; printf 'core_sha=%040d\nmode=seed\n' 0 >"$_bd_stamp"; }
  rm -rf "$BD/state"
  _bd_run stamp-full
  if [[ $BD_RC -eq 0 ]] && grep -qx 'core_sha=3ab9c385e4a6b411556cf3ed2efeeb71b038b536' "$_bd_stamp" 2>/dev/null &&
    grep -qx 'mode=full' "$_bd_stamp" && grep -qx 'core_tag=v9.9.9' "$_bd_stamp" && grep -q '^linked_at=....-..-..T' "$_bd_stamp"; then
    pass "stamp: a full run records core.lock's sha and tag, mode=full and a UTC linked_at"
  else
    fail "stamp: full run (rc=$BD_RC): $(cat "$_bd_stamp" 2>&1)"
  fi
  _bd_run stamp-links --links-only
  if [[ $BD_RC -eq 0 ]] && grep -qx 'mode=links-only' "$_bd_stamp" 2>/dev/null && [[ ! -e "$_bd_stamp.tmp.$$" ]]; then
    pass "stamp: a --links-only run records mode=links-only"
  else
    fail "stamp: --links-only (rc=$BD_RC): $(cat "$_bd_stamp" 2>&1)"
  fi
  if [[ "$(grep -h '^dotfiles=' "$_bd_stamp")" == "dotfiles=$(cd "$BD/dotfiles" && pwd -P)" ]]; then
    pass "stamp: records the checkout's physical path (what the zsh reader derives via :A)"
  else
    fail "stamp: dotfiles= is $(grep -h '^dotfiles=' "$_bd_stamp")"
  fi
  rm -rf "$BD/state"
  _bd_run stamp-dry --dry-run
  if [[ $BD_RC -eq 0 && ! -e "$_bd_stamp" && "$BD_OUT" != *"relink stamped"* ]]; then
    pass "stamp: a --dry-run writes no stamp"
  else
    fail "stamp: --dry-run left $(cat "$_bd_stamp" 2>&1)"
  fi
  _bd_seed
  _bd_run stamp-only --links-only --only=zsh
  if [[ $BD_RC -eq 0 ]] && grep -qx 'mode=seed' "$_bd_stamp" && [[ "$BD_OUT" == *"relink stamp is left as it was"* ]]; then
    pass "stamp: a --only partial wiring leaves the previous stamp untouched, and says so"
  else
    fail "stamp: --only=zsh (rc=$BD_RC): $(cat "$_bd_stamp" 2>&1)"
  fi
  _bd_seed
  FIX_ABORT=1 _bd_run stamp-abort --links-only
  if [[ $BD_RC -ne 0 ]] && grep -qx 'mode=seed' "$_bd_stamp" && [[ "$BD_OUT" != *"relink stamped"* ]]; then
    pass "stamp: a run that aborts mid-wire leaves the previous stamp, never a fresh one"
  else
    fail "stamp: aborted run (rc=$BD_RC): $(cat "$_bd_stamp" 2>&1)"
  fi

  # ── newest Core wins on a box with two checkouts (#1211) ───────────────────
  # A second checkout whose vendored Core is linked right now. The fixture's own Core says
  # 9.9.9; the other one is set newer, then older. Only the loader link is prelinked, since
  # it is the one the guard reads.
  _bd_other="$BD/other"
  mkdir -p "$_bd_other/core/zsh"
  printf '# other checkout loader\n' >"$_bd_other/core/zsh/loader.zsh"
  printf '9.9.9\n' >"$BD/dotfiles/core/core.version"
  _bd_other_p="$(cd "$_bd_other" && pwd -P)"
  # The driver's DOTFILES is `cd … && pwd`, so the links it writes carry the NORMALIZED path.
  # $BD does not always: macOS's $TMPDIR ends in `/`, which puts a `//` in $SANDBOX, and a
  # string compare against the raw path then fails on a correct link. Normalize the same way.
  _bd_own_loader="$(cd "$BD/dotfiles" && pwd)/core/zsh/loader.zsh"

  printf '9.10.0\n' >"$_bd_other/core/core.version"
  _bd_seed
  BD_PRELINK="$_bd_other" _bd_run dg-keep --links-only
  if [[ $BD_RC -eq 0 && "$(readlink "$BD/config/zsh/loader.zsh")" == "$_bd_other/core/zsh/loader.zsh" &&
    ! -e "$BD/config/zsh/30-functions.zsh" && -L "$BD/config/zsh/85-defense.zsh" &&
    "$BD_OUT" == *"Core 9.10.0 is linked from $_bd_other_p, newer than this checkout's 9.9.9 — leaving every Core link"* &&
    "$BD_OUT" != *"(dry run)"* ]]; then
    pass "downgrade: a NEWER Core linked from another checkout is kept, the role layer is still wired, and it says why"
  else
    fail "downgrade: newer Core not kept (rc=$BD_RC, loader -> $(readlink "$BD/config/zsh/loader.zsh")): $BD_OUT"
  fi
  if grep -qx 'mode=seed' "$_bd_stamp" && [[ "$BD_OUT" == *"Core stayed linked from"*"relink stamp is left as it was"* ]]; then
    pass "downgrade: a kept Core leaves the relink stamp as it was, and says so"
  else
    fail "downgrade: stamp rewritten after keeping the other Core: $(cat "$_bd_stamp" 2>&1)"
  fi
  BD_PRELINK="$_bd_other" _bd_run dg-force --links-only --force-core
  if [[ $BD_RC -eq 0 && "$(readlink "$BD/config/zsh/loader.zsh")" == "$_bd_own_loader" &&
    "$BD_OUT" == *"--force-core: relinking Core 9.9.9"* ]] && grep -qx 'mode=links-only' "$_bd_stamp"; then
    pass "downgrade: --force-core relinks Core from this checkout anyway and stamps it"
  else
    fail "downgrade: --force-core (rc=$BD_RC, loader -> $(readlink "$BD/config/zsh/loader.zsh")): $BD_OUT"
  fi
  BD_PRELINK="$_bd_other" _bd_run dg-dry --dry-run
  if [[ $BD_RC -eq 0 && "$(readlink "$BD/config/zsh/loader.zsh")" == "$_bd_other/core/zsh/loader.zsh" &&
    "$BD_OUT" == *"(dry run) Core 9.10.0"*"newer than this checkout's 9.9.9 — would leave every Core link"* &&
    "$BD_OUT" == *"(dry run) this repo's own layers would still be wired"* &&
    "$BD_OUT" != *"would relink: $BD/config/zsh/loader.zsh"* ]]; then
    pass "downgrade: --dry-run previews keeping the newer Core as a plan (\"would leave\") and plans no Core relink"
  else
    fail "downgrade: --dry-run (rc=$BD_RC): $BD_OUT"
  fi
  printf '9.8.0\n' >"$_bd_other/core/core.version"
  BD_PRELINK="$_bd_other" _bd_run dg-older --links-only
  if [[ $BD_RC -eq 0 && "$(readlink "$BD/config/zsh/loader.zsh")" == "$_bd_own_loader" && "$BD_OUT" != *"newer than this checkout"* ]]; then
    pass "downgrade: an OLDER Core linked from another checkout is replaced as before"
  else
    fail "downgrade: older Core not replaced (rc=$BD_RC): $BD_OUT"
  fi
  printf '9.9.9\n' >"$_bd_other/core/core.version"
  BD_PRELINK="$_bd_other" _bd_run dg-equal --links-only
  if [[ $BD_RC -eq 0 && "$(readlink "$BD/config/zsh/loader.zsh")" == "$_bd_own_loader" ]]; then
    pass "downgrade: the SAME Core version from another checkout is relinked (no downgrade to refuse)"
  else
    fail "downgrade: equal version refused (rc=$BD_RC): $BD_OUT"
  fi
  rm -f "$_bd_other/core/core.version"
  BD_PRELINK="$_bd_other" _bd_run dg-unknown --links-only
  if [[ $BD_RC -eq 0 && "$(readlink "$BD/config/zsh/loader.zsh")" == "$_bd_own_loader" ]]; then
    pass "downgrade: an unreadable other core.version cannot prove a downgrade, so Core is relinked"
  else
    fail "downgrade: missing core.version refused (rc=$BD_RC): $BD_OUT"
  fi
  rm -f "$BD/dotfiles/core/core.version"
  unset _bd_other _bd_other_p _bd_own_loader

  unset -f _bd_seed
  unset _bd_stamp

  unset -f _bd_run
  unset BD BD_OUT BD_RC BD_LOG _bd_d
else
  skip "bootstrap driver: git not available (fixture copies the tree with git-aware tooling absent)"
fi
