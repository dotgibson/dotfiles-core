#!/usr/bin/env bash
# scripts/test-vm.sh — put a release on a test VM, from a known starting point
# ──────────────────────────────────────────────────────────────────────────────
# For an OS nobody here has a physical machine for: a Proxmox VM that can be reset, given
# any release or branch, and then used over SSH or RDP.
#
# Usage:
#   ./scripts/test-vm.sh list
#   ./scripts/test-vm.sh try <vm> [what] [--core <ref>] [--reset [snapshot]] [--yes]
#   ./scripts/test-vm.sh reset <vm> [snapshot] [--yes]
#   ./scripts/test-vm.sh save <vm> [snapshot] [--yes]
#
#   try     install on the VM and run its bootstrap, desktop included. <what> is `main` (the
#           default), a Core release such as v7.22.1 (that repo as it last stood on it), or
#           a branch of the OS repo. The VM keeps it in ~/code/dotgibson/. --core replaces
#           core/ with a dotfiles-core branch or tag, to test Core before it is released.
#   reset   roll the VM back to a snapshot (default: ready) and start it. EVERYTHING on the
#           VM since that snapshot is lost.
#   save    shut the VM down, take the snapshot (default: ready; an old one of that name is
#           replaced) and start it again. `clean` is never written.
#
# The VMs are listed in ~/.config/dotfiles/test-vms (or $TEST_VMS_FILE), never here:
#   proxmox saruman                                  # ssh name of the Proxmox host, as root
#   vm fedora 192 tester@192.0.2.10 dotfiles-Fedora  # name, VM id, ssh target, repo
#
# reset and save act only when Proxmox's own name for that id is <name> or ends in -<name>,
# so a wrong id in the list cannot touch another machine. bash 3.2-safe; needs only ssh.
set -uo pipefail

LIST="${TEST_VMS_FILE:-${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/test-vms}"
WAIT_SECS="${TEST_VM_WAIT:-180}"

die() {
  echo "test-vm: $*" >&2
  exit 1
}
usage() { sed -n '7,27p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

# Every value below ends up in a command line on another machine, so each has a strict shape.
word() { [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*$ && "$1" != *..* ]]; }

PVE="" NAME="" VMID="" TARGET="" REPO=""
load() { # load <vm> — set PVE and the VM's fields, or stop
  local kind a b c d _
  [[ -r "$LIST" ]] || die "no VM list at $LIST (see --help for the format)"
  while read -r kind a b c d _ || [[ -n "$kind" ]]; do
    case "$kind" in
    proxmox) PVE="$a" ;;
    vm) [[ "$a" == "$1" ]] && NAME="$a" VMID="$b" TARGET="$c" REPO="$d" ;;
    esac
    kind=""
  done <"$LIST"
  [[ -n "$NAME" ]] || die "no VM called '$1' in $LIST"
  [[ "$VMID" =~ ^[0-9]+$ ]] || die "$NAME: '$VMID' is not a VM id"
  [[ "$TARGET" =~ ^[A-Za-z0-9][A-Za-z0-9._@-]*$ ]] || die "$NAME: bad ssh target '$TARGET'"
  word "$REPO" || die "$NAME: bad repo '$REPO'"
}

pve() { ssh -o BatchMode=yes "$PVE" "$@" </dev/null; }

check_id() { # Proxmox must agree about which machine this id is
  local got
  [[ -n "$PVE" ]] || die "no 'proxmox' line in $LIST"
  got="$(pve "qm config $VMID" | tr -d '\r' | sed -n 's/^name: *//p')" || got=""
  [[ -n "$got" ]] || die "could not read VM $VMID on $PVE"
  [[ "$got" == "$NAME" || "$got" == *-"$NAME" ]] ||
    die "VM $VMID on $PVE is '$got', not '$NAME' — fix $LIST; nothing was changed"
}

# Read whole, not piped into grep -q: under pipefail an early match can fail the pipe.
has_snapshot() { grep -Eq -- "-> $1([[:space:]]|\$)" <<<"$(pve "qm listsnapshot $VMID")"; }

confirm() { # confirm <text>
  local answer=""
  ((YES)) && return 0
  printf '%s\nType %s to go on: ' "$1" "$NAME" >&2
  read -r answer || true
  [[ "$answer" == "$NAME" ]] || die "stopped, nothing was changed"
}

running() { [[ "$(pve "qm status $VMID")" == *"status: running"* ]]; }

power_off() { # a clean shutdown, so what is saved is not mid-write
  ! running || pve "qm shutdown $VMID --timeout 120" || die "$NAME did not shut down; nothing was saved"
}

start_vm() {
  local end=$((SECONDS + WAIT_SECS))
  pve "qm start $VMID" || die "$NAME did not start"
  echo "waiting for $NAME to answer over ssh"
  until ssh -o BatchMode=yes -o ConnectTimeout=5 "$TARGET" true </dev/null 2>/dev/null; do
    ((SECONDS < end)) ||
      die "$NAME is running but ssh did not let this machine in — a snapshot older than your ssh key needs the key added again"
    sleep 3
  done
}

do_reset() { # do_reset <snapshot>
  check_id
  has_snapshot "$1" || die "$NAME has no snapshot called '$1' (make it with: $0 save $NAME $1)"
  confirm "$NAME (VM $VMID) goes back to '$1'. Everything on it since then is lost."
  ! running || pve "qm stop $VMID" || die "$NAME did not stop"
  pve "qm rollback $VMID $1" || die "$NAME: the rollback failed"
  start_vm
  echo "$NAME is back at '$1'"
}

do_save() { # do_save <snapshot>
  local old=0
  [[ "$1" != clean ]] || die "'clean' is the bare install and is never replaced — pick another name"
  check_id
  if has_snapshot "$1"; then
    confirm "$NAME (VM $VMID) restarts, and its snapshot '$1' is replaced by its state now."
    old=1
  else
    confirm "$NAME (VM $VMID) restarts, and its state now is saved as '$1'."
  fi
  power_off
  # A failure past this point still turns the VM back on.
  if ((old)) && ! pve "qm delsnapshot $VMID $1"; then
    pve "qm start $VMID"
    die "$NAME: could not remove the old '$1'"
  fi
  if ! pve "qm snapshot $VMID $1"; then
    pve "qm start $VMID"
    die "$NAME: the snapshot failed"
  fi
  start_vm
  echo "$NAME saved as '$1'"
}

# What runs on the VM. core/ is vendored and never edited there, so an earlier --core is
# undone first; any other local edit stays, and git refuses the switch if one is in the way.
remote_try() {
  cat <<'REMOTE'
set -euo pipefail
repo="$1" what="$2" core="$3" dir="$HOME/code/dotgibson/$1" url=https://github.com/dotgibson
mkdir -p "${dir%/*}"
[ -d "$dir/.git" ] || git clone -q "$url/$repo" "$dir"
cd "$dir"
git fetch -q --prune "$url/$repo" '+refs/heads/*:refs/remotes/origin/*'
git reset -q -- core && git checkout -q -- core && git clean -fdq -- core
case "$what" in
v[0-9]*.[0-9]*.[0-9]*)
  to="" newer=""
  for c in $(git rev-list --first-parent origin/main -- core.lock); do
    if grep -qx "core_version=${what#v}" <<<"$(git show "$c:core.lock" 2>/dev/null)"; then
      to="${newer:+$newer^}"
      to="${to:-origin/main}"
      break
    fi
    newer="$c"
  done
  [ -n "$to" ] || { echo "test-vm: $repo never carried Core $what" >&2; exit 1; }
  ;;
*)
  to="refs/remotes/origin/$what"
  git rev-parse -q --verify "$to^{commit}" >/dev/null || { echo "test-vm: $repo has no branch $what" >&2; exit 1; }
  ;;
esac
if [ "$what" = main ]; then
  # Stay on main, so pullall keeps working on the VM afterwards.
  git checkout -q main
  git merge -q --ff-only origin/main
else
  git checkout -q --detach "$to"
fi
if [ -n "$core" ]; then
  git fetch -q --depth 1 "$url/dotfiles-core" "$core"
  sha="$(git rev-parse FETCH_HEAD)"
  lib="$(mktemp)"
  git show "$sha:scripts/lib/core-vendor.sh" >"$lib"
  . "$lib"
  set +o pipefail # the library's filter loop ends non-zero when the last path is not vendored
  core_vendor_materialize "$dir" "$sha" || { echo "test-vm: could not vendor Core $core" >&2; exit 1; }
  set -o pipefail
  rm -f "$lib"
fi
echo "$repo at $(git log -1 --format='%h %s'), Core $(cat core/core.version)${core:+ from $core}"
# A version from before the shared desktop refuses the flag, so ask it first.
flag=--desktop
case "$(./bootstrap.sh --help 2>/dev/null || true)" in
*--desktop*) ;;
*)
  flag=""
  echo "test-vm: this version has no --desktop, so it is installed without one; the VM's desktop is broken until the next try of a newer version"
  ;;
esac
./bootstrap.sh ${flag:+"$flag"}
# NixOS takes its packages from the system configuration, not from the bootstrap.
if command -v nixos-rebuild >/dev/null 2>&1; then sudo nixos-rebuild switch; fi
REMOTE
}

do_try() { # do_try <what> <core-ref>
  # bash -s reads the script from stdin; an empty last argument has to survive the remote shell.
  remote_try | ssh -o BatchMode=yes -o ServerAliveInterval=15 "$TARGET" \
    "f=\$(mktemp) && cat >\"\$f\" && { bash \"\$f\" '$REPO' '$1' '$2' </dev/null; rc=\$?; rm -f \"\$f\"; exit \$rc; }" ||
    die "$NAME: the install failed — the output above says where"
  echo "$NAME is ready: ssh $TARGET, or RDP to ${TARGET#*@}"
}

YES=0 RESET="" CORE="" ARGS=()
while (($#)); do
  case "$1" in
  -h | --help)
    usage
    exit 0
    ;;
  --yes) YES=1 ;;
  --core)
    CORE="${2:-}"
    word "$CORE" || die "--core needs a dotfiles-core branch or tag"
    shift
    ;;
  --reset)
    RESET=ready
    # An optional value: the next word, unless it is another flag.
    if [[ -n "${2:-}" && "$2" != -* ]]; then
      RESET="$2"
      shift
    fi
    ;;
  -*) die "unknown flag: $1" ;;
  *) ARGS+=("$1") ;;
  esac
  shift
done
cmd="${ARGS[0]:-}" vm="${ARGS[1]:-}" third="${ARGS[2]:-}"
((${#ARGS[@]} <= 3)) || die "too many arguments (see --help)"
[[ -z "$third" ]] || word "$third" || die "bad name: $third"
[[ -z "$RESET" ]] || word "$RESET" || die "bad snapshot name: $RESET"
case "$cmd" in
try) ;;
*) [[ -z "$RESET$CORE" ]] || die "--reset and --core go with try" ;;
esac

case "$cmd" in
list)
  [[ -r "$LIST" ]] || die "no VM list at $LIST (see --help for the format)"
  awk '$1 == "vm" { printf "%-10s %-5s %-26s %s\n", $2, $3, $4, $5 }' "$LIST"
  ;;
try | reset | save)
  [[ -n "$vm" ]] || die "$cmd needs a VM name ($0 list)"
  load "$vm"
  case "$cmd" in
  reset) do_reset "${third:-ready}" ;;
  save) do_save "${third:-ready}" ;;
  try)
    if [[ -n "$RESET" ]]; then do_reset "$RESET"; fi
    do_try "${third:-main}" "$CORE"
    ;;
  esac
  ;;
"")
  usage
  exit 2
  ;;
*) die "unknown command: $cmd (see --help)" ;;
esac
