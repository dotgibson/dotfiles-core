# shellcheck shell=bash
# core/lib/home-lib.sh — the home-folder install: `./bootstrap.sh --home-only`
# ──────────────────────────────────────────────────────────────────────────────
# For a box whose system is not yours to change: SteamOS and Bazzite, where the system is a
# read-only image, and a work or school machine where you have no admin rights. Everything
# lands under $HOME and nothing here can ask for a password:
#
#   ~/.local/bin                    the tools
#   ~/.local/opt/<name>-<version>   Neovim and zsh, which need files beside the binary
#   ~/.local/state/dotfiles-core/   home-only (the marker) and home-tools/ (what we installed)
#   ~/.bashrc                       one marked block that starts zsh
#
# To undo it: delete that block, the marker, and those folders.
#
# SOURCED by blib_main (lib/bootstrap-lib.sh) on that flag, or on the marker a run with it
# left behind. Never executed.

_BLIB_HOME_TOOLS_DEFAULT="${_BLIB_TOOL_ASSETS_DEFAULT%/*}/home-tools.tsv"
_BLIB_HOME_RECORDS="${_BLIB_HOME_MARKER%/*}/home-tools"

# Every privileged helper in bootstrap-lib.sh goes through this one function, so replacing it
# is the guarantee: a step that wants root is refused out loud, never prompted for.
_blib_priv() {
  blib_warn "skipped, it needs admin rights: $*"
  return 1
}

# _blib_home_version <binary> — the first dotted number its --version prints, or nothing.
_blib_home_version() {
  "$1" --version 2>/dev/null </dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -n 1
}

# _blib_home_wanted <name> <version> <binary> <min> — does this tool still need installing?
# A copy WE installed (it has a record) follows the pin, so a re-run upgrades it. Any other
# copy belongs to the system or to you and is left alone, unless it is older than <min>.
_blib_home_wanted() {
  local name="$1" ver="$2" bin="$3" min="$4" rec="" have path
  if [[ -r "$_BLIB_HOME_RECORDS/$name" && -x "$HOME/.local/bin/$bin" ]]; then
    IFS= read -r rec <"$_BLIB_HOME_RECORDS/$name" || true
    [[ "$rec" != "$ver" ]] || return 1
    return 0
  fi
  path="$(command -v "$bin" 2>/dev/null)" || return 0
  [[ -n "$min" ]] || return 1
  have="$(_blib_home_version "$path" || true)"
  if [[ -n "$have" ]] && ! _blib_ver_gt "$min" "$have"; then return 1; fi
  if [[ "$path" == "$HOME/.local/bin/$bin" ]]; then
    blib_note_fail "$name: your own ~/.local/bin/$bin is older than $min — move it away and re-run"
    return 1
  fi
  blib_say "$name: the system's ${have:-copy} is older than $min — installing $ver beside it"
  return 0
}

# _blib_home_install <name> <version> <bins> <sha256> <url> — fetch, verify, prove it starts
# on this box, and only then put it in place and record it.
_blib_home_install() {
  local name="$1" ver="$2" bins="$3" sha="$4" url="$5" tmp first tree="" root b found opt old=""
  url="${url//\{V\}/$ver}"
  if [[ "$bins" == @* ]]; then tree=1 bins="${bins#@}"; fi
  first="${bins%%,*}"
  if _blib_dry; then
    blib_say "(dry run) would install $name $ver from $url"
    return 0
  fi
  tmp="$(mktemp -d)" || return 0
  if ! _blib_tool_asset_fetch "$name" "$ver" "$sha" "$url" "$tmp" "$first"; then
    rm -rf "$tmp"
    return 0
  fi
  if [[ -n "$tree" ]]; then
    found="$(find "$tmp/x" -type f -path "*/$first" -print 2>/dev/null | head -n 1)"
  else
    found="$(find "$tmp/x" -type f -name "$first" -print 2>/dev/null | head -n 1)"
  fi
  if [[ -z "$found" ]]; then
    blib_note_fail "$name: no '$first' inside the asset — skipped"
    rm -rf "$tmp"
    return 0
  fi
  chmod +x "$found"
  # A prebuilt binary can need a newer libc than an old system has. 126/127 is "could not
  # start"; a tool that merely dislikes the flag has started, which is all this asks. The
  # loader's own failure is exit 1, so its message is what tells that one apart.
  local out rc=0
  out="$("$found" --version 2>&1 </dev/null)" || rc=$?
  if ((rc == 126 || rc == 127)) || [[ $rc -ne 0 && "$out" == *GLIBC_* ]]; then
    blib_note_fail "$name $ver does not start on this system (it is too old for this build) — skipped"
    rm -rf "$tmp"
    return 0
  fi
  mkdir -p "$HOME/.local/bin" "$_BLIB_HOME_RECORDS"
  if [[ -n "$tree" ]]; then
    root="${found%/"$first"}"
    opt="$HOME/.local/opt/$name-$ver"
    mkdir -p "${opt%/*}"
    # zsh-bin has its folder paths compiled in, and ships the script that rewrites them.
    for b in "$root"/share/zsh/*/scripts/relocate; do
      [[ -e "$b" ]] || continue
      if ! sh "$b" -s "$root" -d "$opt" >/dev/null 2>&1; then
        blib_note_fail "$name: could not set its folder to $opt — skipped"
        rm -rf "$tmp"
        return 0
      fi
    done
    rm -rf "$opt"
    mv "$root" "$opt"
    ln -sfn "$opt/$first" "$HOME/.local/bin/${first##*/}"
    # The version it replaces, by our own record. A folder you put there yourself stays.
    if [[ -r "$_BLIB_HOME_RECORDS/$name" ]]; then
      IFS= read -r old <"$_BLIB_HOME_RECORDS/$name" || true
      [[ ! "$old" =~ ^[0-9][0-9A-Za-z.]*$ || "$old" == "$ver" ]] || rm -rf "$HOME/.local/opt/$name-$old"
    fi
  else
    local IFS=,
    for b in $bins; do
      found="$(find "$tmp/x" -type f -name "$b" -print 2>/dev/null | head -n 1)"
      [[ -n "$found" ]] || continue
      # Beside, then renamed over: the old copy may be running (tmux, the shell itself).
      install -m 0755 "$found" "$HOME/.local/bin/.$b.new" &&
        mv -f "$HOME/.local/bin/.$b.new" "$HOME/.local/bin/$b"
    done
  fi
  printf '%s\n' "$ver" >"$_BLIB_HOME_RECORDS/$name"
  blib_ok "$name $ver"
  rm -rf "$tmp"
  return 0
}

# blib_home_remember — leave the marker later runs read.
blib_home_remember() {
  if _blib_dry || [[ -e "$_BLIB_HOME_MARKER" ]]; then return 0; fi
  mkdir -p "${_BLIB_HOME_MARKER%/*}"
  printf 'made by bootstrap.sh --home-only; delete this file to go back to a normal install\n' >"$_BLIB_HOME_MARKER"
}

# blib_install_home_tools — every tool in lib/home-tools.tsv and lib/tool-assets.tsv that
# this box lacks. BLIB_HOME_TOOLS and BLIB_TOOL_ASSETS override the tables (the test suite).
blib_install_home_tools() {
  local arch musl=0 pass table name ver row_arch libc bins sha url min bin
  if ! command -v curl >/dev/null 2>&1; then
    blib_note_fail "the tools need curl to download, and this box has none — only the settings are linked"
    return 0
  fi
  arch="$(uname -m)"
  [[ "$arch" == arm64 ]] && arch=aarch64
  _blib_is_musl && musl=1
  blib_say "tools for this home folder (~/.local/bin; no admin rights)"
  _blib_dry || mkdir -p "$HOME/.local/bin" # first: only a directory that exists goes on PATH
  blib_user_bindirs_on_path
  # ouch first: it unpacks the .zip and .xz downloads on a box with no unzip or xz.
  for pass in ouch rest; do
    for table in "${BLIB_HOME_TOOLS:-$_BLIB_HOME_TOOLS_DEFAULT}" "${BLIB_TOOL_ASSETS:-$_BLIB_TOOL_ASSETS_DEFAULT}"; do
      while IFS=$'\t' read -r name ver row_arch libc bins sha url min <&3; do
        case "$name" in '' | '#'*) continue ;; esac
        if [[ "$pass" == ouch ]]; then [[ "$name" == ouch ]] || continue; else [[ "$name" != ouch ]] || continue; fi
        [[ "$row_arch" == "$arch" ]] || continue
        bin="${bins#@}" bin="${bin%%,*}" bin="${bin##*/}"
        _blib_home_wanted "$name" "$ver" "$bin" "$min" || continue
        if [[ "$libc" == gnu ]] && ((musl)); then
          blib_note_fail "$name: only a glibc build is pinned for $arch, and this box is musl"
          continue
        fi
        _blib_home_install "$name" "$ver" "$bins" "$sha" "$url"
      done 3<"$table"
    done
  done
  hash -r
  blib_user_bindirs_on_path
  return 0
}

_BLIB_HOME_RC_BEGIN='# >>> dotfiles home-only: start zsh >>>'
_BLIB_HOME_RC_END='# <<< dotfiles home-only: start zsh <<<'

# blib_home_start_zsh — open zsh from bash. The login shell lives in /etc/passwd, and chsh
# only accepts a shell listed in /etc/shells, so a zsh in $HOME can never be one. An
# interactive bash hands over instead. bash typed INSIDE zsh stays bash (the parent check),
# and a zsh that cannot start leaves you in bash (execfail) rather than locked out.
blib_home_start_zsh() {
  blib_want zsh || return 0
  local rc="$HOME/.bashrc" zsh_path login="" block old
  zsh_path="$(command -v zsh || true)"
  if [[ -z "$zsh_path" ]]; then
    _blib_dry || blib_note_fail "zsh is not installed, so the settings are linked but nothing reads them"
    return 0
  fi
  if command -v getent >/dev/null 2>&1; then
    login="$(getent passwd "$(id -un)" 2>/dev/null | cut -d: -f7 || true)"
  fi
  if [[ "${login##*/}" == zsh ]]; then return 0; fi
  if [[ -n "$login" && "${login##*/}" != bash && "${login##*/}" != sh ]]; then
    blib_warn "your login shell is $login — start zsh from it by hand: $zsh_path -l"
    return 0
  fi
  block="$_BLIB_HOME_RC_BEGIN
# Start a bash without it: DOTFILES_NO_ZSH=1 bash
if [[ \$- == *i* && -z \"\${DOTFILES_NO_ZSH:-}\" && -x \"$zsh_path\" ]] &&
  [[ \"\$(cat /proc/\$PPID/comm 2>/dev/null)\" != zsh ]]; then
  shopt -s execfail
  if shopt -q login_shell; then SHELL=\"$zsh_path\" exec \"$zsh_path\" -l; else SHELL=\"$zsh_path\" exec \"$zsh_path\"; fi
fi
$_BLIB_HOME_RC_END"
  if [[ -r "$rc" ]]; then
    old="$(<"$rc")"
    if [[ "$old" == *"$block"* ]]; then return 0; fi
  fi
  if _blib_dry; then
    blib_say "(dry run) would add a block to ~/.bashrc that starts zsh"
    return 0
  fi
  if [[ -r "$rc" ]] && grep -qxF "$_BLIB_HOME_RC_BEGIN" "$rc" && grep -qxF "$_BLIB_HOME_RC_END" "$rc"; then
    # Written through, not moved over, so a ~/.bashrc that is a link stays one.
    old="$(awk -v b="$_BLIB_HOME_RC_BEGIN" -v e="$_BLIB_HOME_RC_END" \
      '$0 == b { skip = 1 } !skip { print } $0 == e { skip = 0 }' "$rc")"
    printf '%s\n' "$old" >"$rc"
  fi
  printf '\n%s\n' "$block" >>"$rc"
  blib_ok "bash starts zsh from now on (undo: delete the marked block at the end of ~/.bashrc)"
  if [[ ! -e "$HOME/.bash_profile" && ! -e "$HOME/.bash_login" && ! -e "$HOME/.profile" ]]; then
    printf '%s\n' '[[ -f ~/.bashrc ]] && . ~/.bashrc' >"$HOME/.bash_profile"
    blib_ok "created ~/.bash_profile, so a login bash reads ~/.bashrc"
  fi
  return 0
}
