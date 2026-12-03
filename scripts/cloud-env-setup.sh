#!/usr/bin/env bash
# scripts/cloud-env-setup.sh: the setup script of the fleet's Claude Code cloud environment.
# Nothing in this repo runs it. It is the versioned copy of what is pasted into the environment's
# Setup script box, kept here to be reviewed and shellchecked. Change it here, then paste it again.
# It runs as root once per fresh container, before Claude starts, from the directory holding every
# checkout, so one environment serves a session on any dotgibson repo. Pins come from whichever Core
# copy is checked out (this repo's, or an OS/role repo's vendored core/). .claude/hooks/
# session-start.sh installs the same gate tools where this environment is absent; here it no-ops.
# Best-effort: a failing setup script blocks the session, so nothing here exits non-zero.
set -uo pipefail
export DEBIAN_FRONTEND=noninteractive
log() { printf '[env-setup] %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
[ -d /opt/node22/bin ] && export PATH="/opt/node22/bin:$PATH"

# 1. apt base: zsh for every gate, lua 5.4 + luarocks for luacheck, unzip for stylua.
#    The egress proxy only carries HTTPS, and plain-http Ubuntu mirrors hang for minutes.
sed -i -e 's#http://archive.ubuntu.com#https://archive.ubuntu.com#' -e 's#http://security.ubuntu.com#https://security.ubuntu.com#' \
  /etc/apt/sources.list.d/ubuntu.sources /etc/apt/sources.list 2>/dev/null
apt-get update -qq >/dev/null 2>&1 || log "apt-get update had errors; continuing"
apt-get install -y -qq --no-install-recommends -o Dpkg::Options::=--force-confold zsh tmux hyperfine unzip \
  luarocks lua5.4 liblua5.4-dev >/dev/null 2>&1 || log "apt install incomplete"

# 2. Pins (version + SHA-256) come from Core's tool-versions.env; every OS/role repo vendors it in core/.
# shellcheck disable=SC1090
pins() { set -a; . "./$1"; set +a; log "pins: $1"; }
for f in dotfiles-core/scripts/tool-versions.env */core/scripts/tool-versions.env; do
  [ -r "$f" ] && { pins "$f"; break; }
done
# The editor repo adds stylua; take only that, so its nvim pin cannot split from Core's checksum.
[ -r dotfiles-nvim/scripts/tool-versions.env ] &&
  eval "$(grep -E '^STYLUA_(VERSION|SHA256)=[A-Za-z0-9.]+$' dotfiles-nvim/scripts/tool-versions.env)"

# fetch <bin> <url> <sha256>: download, verify, then install to /usr/local/bin
fetch() {
  local bin=$1 url=$2 sha=${3:-} tmp f
  have "$bin" && return 0
  [ -n "$sha" ] || { log "$bin: no pinned SHA-256, skipped"; return 0; }
  tmp=$(mktemp -d) f="$tmp/${url##*/}"
  if curl -fsSL -o "$f" "$url" && echo "$sha  $f" | sha256sum -c - >/dev/null 2>&1; then
    case "$f" in
    *.tar.xz) tar -xJf "$f" -C "$tmp" ;;
    *.tar.gz) tar -xzf "$f" -C "$tmp" ;;
    *.zip) unzip -oq "$f" -d "$tmp" ;;
    esac
    install -m755 "$(find "$tmp" -type f -name "$bin*" ! -name '*.t*z' ! -name '*.zip' | head -n1)" \
      "/usr/local/bin/$bin" 2>/dev/null || log "$bin: no binary in the download"
  else
    log "$bin: download or checksum failed"
  fi
  rm -rf "$tmp"
}

GH=https://github.com
[ -n "${SHELLCHECK_VERSION:-}" ] && fetch shellcheck "$GH/koalaman/shellcheck/releases/download/\
v$SHELLCHECK_VERSION/shellcheck-v$SHELLCHECK_VERSION.linux.x86_64.tar.xz" "${SHELLCHECK_SHA256:-}"
[ -n "${ACTIONLINT_VERSION:-}" ] && fetch actionlint "$GH/rhysd/actionlint/releases/download/\
v$ACTIONLINT_VERSION/actionlint_${ACTIONLINT_VERSION}_linux_amd64.tar.gz" "${ACTIONLINT_SHA256:-}"
[ -n "${GITLEAKS_VERSION:-}" ] && fetch gitleaks "$GH/gitleaks/gitleaks/releases/download/\
v$GITLEAKS_VERSION/gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz" "${GITLEAKS_SHA256:-}"
[ -n "${SHFMT_VERSION:-}" ] && fetch shfmt "$GH/mvdan/sh/releases/download/\
v$SHFMT_VERSION/shfmt_v${SHFMT_VERSION}_linux_amd64" "${SHFMT_SHA256:-}"
[ -n "${STYLUA_VERSION:-}" ] && fetch stylua "$GH/JohnnyMorganz/StyLua/releases/download/\
v$STYLUA_VERSION/stylua-linux-x86_64.zip" "${STYLUA_SHA256:-}"

# neovim: a whole tree, so it goes to /opt and is linked onto PATH
if [ -n "${NVIM_SHA256:-}" ] && ! have nvim; then
  f=$(mktemp)
  if curl -fsSL -o "$f" "$GH/neovim/neovim/releases/download/v$NVIM_VERSION/nvim-linux-x86_64.tar.gz" &&
    echo "$NVIM_SHA256  $f" | sha256sum -c - >/dev/null 2>&1 && tar -xzf "$f" -C /opt; then
    ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim
  else log "nvim: download or checksum failed"; fi
  rm -f "$f"
fi

[ -n "${LUACHECK_VERSION:-}" ] && ! have luacheck &&
  { luarocks --lua-version 5.4 install luacheck "$LUACHECK_VERSION" >/dev/null 2>&1 || log "luacheck failed"; }
if [ -n "${MARKDOWNLINT_VERSION:-}" ] && ! have markdownlint-cli2 && have npm; then
  if npm install -g --silent "markdownlint-cli2@$MARKDOWNLINT_VERSION" >/dev/null 2>&1; then
    ln -sf "$(npm prefix -g)/bin/markdownlint-cli2" /usr/local/bin/markdownlint-cli2
  else log "markdownlint-cli2: npm install failed"; fi
fi
python3 -c 'import yaml' 2>/dev/null || pip install -q --break-system-packages pyyaml >/dev/null 2>&1

have shellcheck || apt-get install -y -qq shellcheck >/dev/null 2>&1 # no Core checkout (htpx alone)

# 3. Per-repo extras, only for the checkouts this session actually has
if [ -f dotfiles-web/package-lock.json ]; then
  (cd dotfiles-web && npm ci --no-audit --no-fund >/dev/null 2>&1) || log "dotfiles-web: npm ci failed"
fi
if [ -f dotfiles-Defense/detections/requirements.txt ]; then
  pip install -q --break-system-packages --ignore-installed -r dotfiles-Defense/detections/requirements.txt >/dev/null 2>&1 ||
    log "dotfiles-Defense: sigma requirements failed"
fi

# 4. Report, so a session can see which gates will really run
for t in zsh shellcheck shfmt actionlint gitleaks nvim luacheck stylua markdownlint-cli2 hyperfine; do
  have "$t" && printf '  ok   %s\n' "$t" || printf '  MISS %s (its gate will skip)\n' "$t"
done
exit 0
