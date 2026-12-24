# shellcheck shell=bash
# lib/desktop-lib.sh — install and link the opt-in Linux desktop (linux-desktop/).
# ──────────────────────────────────────────────────────────────────────────────
# Sourced by lib/bootstrap-lib.sh :: blib_main, and only when a run asked for `--desktop`,
# so a headless bootstrap never reads it. The split of the work:
#
#   the OS repo   declares bootstrap_desktop(), which installs the packages: their names
#                 differ on every distro. Declaring it is what turns `--desktop` on.
#   this file     everything that is the same on every distro: the bar's font, xrdp and the
#                 SPICE agent as services, and the links under $CONFIG + ~/.xsession.
#
# A sourced library: no shebang, mode 100644, bash 3.2-safe, uses bootstrap-lib.sh's helpers.
# Nothing here aborts the run: a miss lands in the closing report (blib_note_fail).
# ──────────────────────────────────────────────────────────────────────────────

_BLIB_DESKTOP_SRC="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../linux-desktop" 2>/dev/null && pwd)"

# The bar and the terminal both name this family; without it every icon is a box. The hash
# is of the release asset, so bump the two together:
#   curl -fsSL <url> | sha256sum
_BLIB_NERDFONT_VERSION=3.4.0
_BLIB_NERDFONT_SHA256=804b3d311665a059140466fe142cc76cf14ef0695b7c4d3a174f7f8fba46b6e3

# blib_link_desktop <config_dir> — link the desktop's configs. Each directory is linked
# whole, as nvim/ is, so a file added upstream needs no relink.
blib_link_desktop() {
  local config="$1" d
  if [[ -z "$_BLIB_DESKTOP_SRC" ]]; then
    blib_note_fail "desktop: linux-desktop/ is missing from this Core — nothing linked"
    return 0
  fi
  blib_say "desktop: i3, polybar, picom, alacritty, ghostty, ~/.xsession"
  for d in i3 polybar picom alacritty ghostty; do
    blib_link "$_BLIB_DESKTOP_SRC/$d" "$config/$d"
  done
  blib_link "$_BLIB_DESKTOP_SRC/xsession" "$HOME/.xsession"
}

# blib_install_nerd_font — the patched CaskaydiaCove family into ~/.local/share/fonts.
# Presence is asked of fontconfig, so a distro package or an earlier run is a no-op.
blib_install_nerd_font() {
  local dest="$HOME/.local/share/fonts/CaskaydiaCoveNerdFont" tmp got rc=0
  local url="https://github.com/ryanoasis/nerd-fonts/releases/download/v${_BLIB_NERDFONT_VERSION}/CascadiaCode.tar.xz"
  # Captured, not piped into grep -q: under the caller's pipefail, grep closing the pipe
  # early fails fc-list with SIGPIPE and an installed font reads as missing.
  got="$(fc-list 2>/dev/null || true)"
  [[ "$got" == *"CaskaydiaCove Nerd Font"* ]] && return 0
  tmp="$(mktemp -d)" || return 0
  blib_say "CaskaydiaCove Nerd Font $_BLIB_NERDFONT_VERSION (pinned download, sha256-checked)"
  curl -fsSL --retry 3 --retry-delay 2 -o "$tmp/font.tar.xz" "$url" || rc=$?
  if ((rc != 0)); then
    blib_note_fail "nerd font: download failed (curl exit $rc) — the bar's icons will be boxes"
  elif got="$(sha256sum "$tmp/font.tar.xz" | cut -d' ' -f1)" && [[ "$got" != "$_BLIB_NERDFONT_SHA256" ]]; then
    blib_note_fail "nerd font: SHA-256 mismatch (expected $_BLIB_NERDFONT_SHA256, got $got) — refused to install"
  elif ! { mkdir -p "$tmp/x" "$dest" && tar -xf "$tmp/font.tar.xz" -C "$tmp/x" 2>/dev/null &&
    cp "$tmp/x/"*.ttf "$dest/"; }; then
    blib_note_fail "nerd font: could not unpack it (is xz installed?) — the bar's icons will be boxes"
  else
    if command -v fc-cache >/dev/null 2>&1; then fc-cache -f "$dest" >/dev/null 2>&1 || true; fi
    blib_ok "CaskaydiaCove Nerd Font → ~${dest#"$HOME"}"
  fi
  rm -rf "$tmp"
  return 0
}

# _blib_desktop_put <mode> <dst> — install stdin at a root-owned path. Returns 1 on failure.
_blib_desktop_put() {
  local tmp rc=0
  tmp="$(mktemp)" || return 1
  cat >"$tmp"
  _blib_priv mkdir -p "$(dirname "$2")" && _blib_priv cp "$tmp" "$2" && _blib_priv chmod "$1" "$2" || rc=1
  rm -f "$tmp"
  return "$rc"
}

# _blib_desktop_service <name>… — enable + start each service this box has, on systemd or
# OpenRC. A name with no unit is skipped; one that will not start is reported. Off a live
# init (a container, a chroot) there is nothing to start.
_blib_desktop_service() {
  local s
  for s in "$@"; do
    if [[ -d /run/systemd/system ]]; then
      systemctl cat "$s" >/dev/null 2>&1 || continue
      _blib_priv systemctl enable --now "$s" >/dev/null 2>&1 ||
        blib_note_fail "$s: could not enable the service — sudo systemctl status $s"
    elif [[ -d /run/openrc && -x "/etc/init.d/$s" ]]; then
      { _blib_priv rc-update add "$s" default && _blib_priv rc-service --ifstopped "$s" start; } >/dev/null 2>&1 ||
        blib_note_fail "$s: could not enable the service — rc-service $s status"
    fi
  done
}

# _blib_desktop_xrdp_session — make an RDP login run ~/.xsession.
# Debian's xrdp hands the session to /etc/X11/Xsession, which runs ~/.xsession already.
# Elsewhere xrdp's startwm.sh picks its own default (Arch and Alpine never look at the file),
# so point sesman at a small wrapper that does, and falls back to startwm.sh for a user who
# has no ~/.xsession.
_blib_desktop_xrdp_session() {
  local ini=/etc/xrdp/sesman.ini wm=/usr/local/libexec/dotgibson-startwm new
  [[ -e /etc/X11/Xsession ]] && return 0
  if [[ ! -r "$ini" ]] || ! grep -q '^DefaultWindowManager=' "$ini"; then
    blib_note_fail "xrdp: no DefaultWindowManager in $ini — RDP will open the distro's own session, not i3"
    return 0
  fi
  _blib_desktop_put 0755 "$wm" <<'WM' || { blib_note_fail "xrdp: could not write $wm"; return 0; }
#!/bin/sh
# written by dotfiles-core lib/desktop-lib.sh (./bootstrap.sh --desktop)
# An RDP session is not a login shell: read the system profile, find or start a session bus,
# then run the user's ~/.xsession, or xrdp's own default when there is none.
[ -r /etc/profile ] && . /etc/profile
if [ -z "$DBUS_SESSION_BUS_ADDRESS" ] && [ -S "${XDG_RUNTIME_DIR:-/nonexistent}/bus" ]; then
  export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
fi
start=/etc/xrdp/startwm.sh
[ -x "$HOME/.xsession" ] && start="$HOME/.xsession"
if [ -z "$DBUS_SESSION_BUS_ADDRESS" ] && command -v dbus-run-session >/dev/null 2>&1; then
  exec dbus-run-session -- "$start"
fi
exec "$start"
WM
  grep -qx "DefaultWindowManager=$wm" "$ini" && return 0
  new="$(sed "s|^DefaultWindowManager=.*|DefaultWindowManager=$wm|" "$ini")"
  blib_install_system_file "$new" "$ini"
}

# blib_desktop_services — the parts of the desktop that live outside $HOME: the SPICE agent
# daemon, lightdm's resolution hook, and xrdp with its firewall port.
blib_desktop_services() {
  # The session half (i3/spice-agent) refuses to run without the daemon, which stays idle on
  # a VM with no SPICE channel. Socket-activated on systemd, a plain service on OpenRC.
  # OpenRC would report a failed start without the channel, so ask for the device first there.
  if systemctl cat spice-vdagentd.socket >/dev/null 2>&1; then
    _blib_desktop_service spice-vdagentd.socket
  elif [[ -e /dev/virtio-ports/com.redhat.spice.0 ]]; then
    _blib_desktop_service spice-vdagentd spice-vdagent
  fi
  # A VM display boots at 1280x800 and the greeter has no agent to resize it. A copy, not a
  # link: lightdm runs it as root and must not depend on a home directory.
  if [[ -d /etc/lightdm && -n "$_BLIB_DESKTOP_SRC" ]]; then
    { _blib_desktop_put 0755 /usr/local/libexec/dotgibson-display-mode <"$_BLIB_DESKTOP_SRC/i3/display-mode" &&
      printf '%s\n' '# written by dotfiles-core lib/desktop-lib.sh (linux-desktop/i3/display-mode)' \
        '[Seat:*]' 'display-setup-script=/usr/local/libexec/dotgibson-display-mode' |
      _blib_desktop_put 0644 /etc/lightdm/lightdm.conf.d/60-dotgibson-display.conf; } ||
      blib_note_fail "lightdm: could not install the display-setup script — the login screen stays at 1280x800"
  fi
  if ! command -v xrdp >/dev/null 2>&1 && [[ ! -x /usr/sbin/xrdp ]]; then
    blib_note_fail "xrdp is not installed — the desktop works on the console, not over RDP"
    return 0
  fi
  # Debian's xrdp reads the snakeoil TLS key, which only ssl-cert can; without this the
  # client connects and then drops at the TLS handshake.
  if grep -q '^ssl-cert:' /etc/group && grep -q '^xrdp:' /etc/passwd; then
    _blib_priv usermod -aG ssl-cert xrdp >/dev/null 2>&1 || true
  fi
  _blib_desktop_xrdp_session
  # On OpenRC nothing pulls these in: the bar's lock and power menu need logind (elogind).
  if [[ -d /run/openrc ]]; then _blib_desktop_service dbus elogind; fi
  _blib_desktop_service xrdp-sesman xrdp
  # Fedora and openSUSE run firewalld, which drops 3389 until told otherwise. Announced,
  # because it opens a port: --desktop means "reachable over RDP".
  if command -v firewall-cmd >/dev/null 2>&1 && _blib_priv firewall-cmd --state >/dev/null 2>&1 &&
    ! _blib_priv firewall-cmd --query-port=3389/tcp >/dev/null 2>&1; then
    if _blib_priv firewall-cmd --permanent --add-port=3389/tcp >/dev/null 2>&1 &&
      _blib_priv firewall-cmd --reload >/dev/null 2>&1; then
      blib_ok "firewalld: opened 3389/tcp for RDP"
    else
      blib_note_fail "firewalld: could not open 3389/tcp — RDP will time out"
    fi
  fi
  blib_ok "xrdp: an RDP login to this box opens i3 (the account needs a password)"
}
