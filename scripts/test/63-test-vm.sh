# scripts/test/63-test-vm.sh
# The test-VM helper (scripts/test-vm.sh)
#
# A SOURCED FRAGMENT of scripts/test-core.sh — not a standalone script. It runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh. See the
# header of scripts/test-core.sh for the contract.
# shellcheck disable=SC2016

# It destroys a VM's disk when it is right and somebody else's when it is wrong, so the
# refusals matter more than the happy path. Hermetic: `ssh` is a stub that runs the command
# here, `qm` a stub that logs, and github.com is two local repos through git's insteadOf.
hdr "Test-VM helper (scripts/test-vm.sh)"
if ! have git; then
  skip "test-vm fixtures (git not installed)"
else
  TVM="$SANDBOX/test-vm"
  rm -rf "$TVM"
  export TVM # the stubs read it
  mkdir -p "$TVM/bin" "$TVM/home" "$TVM/hub/dotfiles-Demo/core" "$TVM/hub/dotfiles-core/scripts/lib"

  cat >"$TVM/bin/ssh" <<'SH'
#!/usr/bin/env bash
while [[ "$1" == -* ]]; do shift 2; done
shift
exec env HOME="$TVM/home" bash -c "$*"
SH
  cat >"$TVM/bin/qm" <<'SH'
#!/usr/bin/env bash
echo "$*" >>"$TVM/qm.log"
case "$1" in
config) printf 'cores: 2\nname: %s\n' "${TVM_NAME:-dot-demo}" ;;
status) echo "status: running" ;;
listsnapshot) printf '`-> clean    2026-10-08 10:00:00     bare\n `-> ready   2026-12-26 10:00:00     x\n  `-> current\n' ;;
esac
SH
  chmod +x "$TVM/bin/ssh" "$TVM/bin/qm"
  printf 'proxmox pve\nvm demo 192 tester@demo dotfiles-Demo\n' >"$TVM/list"

  _tvm_git() { git -C "$TVM/hub/$1" -c user.name=t -c user.email=t@t -c commit.gpgsign=false "${@:2}" >/dev/null 2>&1; }
  _tvm_demo() { # _tvm_demo <core version> <message>
    echo "core_version=$1" >"$TVM/hub/dotfiles-Demo/core.lock"
    echo "$1" >"$TVM/hub/dotfiles-Demo/core/core.version"
    echo "$2" >"$TVM/hub/dotfiles-Demo/note"
    _tvm_git dotfiles-Demo add -A
    _tvm_git dotfiles-Demo commit -m "$2"
  }
  # Core 1.0.0 stands for a version from before the shared desktop.
  printf '#!/usr/bin/env bash\nif [[ "$1" == --help ]]; then grep -qx 1.0.0 core/core.version || echo "  --desktop"; exit; fi\necho "$* $(cat note) core=$(cat core/core.version)" >"$HOME/ran"\n' >"$TVM/hub/dotfiles-Demo/bootstrap.sh"
  chmod +x "$TVM/hub/dotfiles-Demo/bootstrap.sh"
  git -C "$TVM/hub/dotfiles-Demo" init -q -b main 2>/dev/null
  _tvm_demo 1.0.0 one
  echo "fixed" >"$TVM/hub/dotfiles-Demo/note"
  _tvm_git dotfiles-Demo commit -am "fix after the sync"
  _tvm_demo 1.1.0 two
  # A Core branch, with a file the vendor filter must leave out.
  git -C "$TVM/hub/dotfiles-core" init -q -b main 2>/dev/null
  cp "$HERE/scripts/lib/core-vendor.sh" "$TVM/hub/dotfiles-core/scripts/lib/"
  echo 9.9.9 >"$TVM/hub/dotfiles-core/core.version"
  echo core.version >"$TVM/hub/dotfiles-core/core.manifest"
  echo core.manifest >"$TVM/hub/dotfiles-core/core.vendor"
  echo x >"$TVM/hub/dotfiles-core/zz-not-vendored"
  _tvm_git dotfiles-core add -A
  _tvm_git dotfiles-core commit -m core

  _tvm() { # _tvm <args…> — run it; output in $TVM/out, VM side effects in $TVM/{qm.log,home}
    : >"$TVM/qm.log"
    rm -f "$TVM/home/ran"
    PATH="$TVM/bin:$PATH" TEST_VMS_FILE="$TVM/list" TEST_VM_WAIT=2 \
      GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.file://$TVM/hub/.insteadOf" \
      GIT_CONFIG_VALUE_0="https://github.com/dotgibson/" \
      bash "$HERE/scripts/test-vm.sh" "$@" >"$TVM/out" 2>&1 </dev/null
  }
  _tvm_ran() { [[ "$(cat "$TVM/home/ran" 2>/dev/null)" == "$1" ]]; }
  _tvm_touched() { grep -Eq '^(stop|shutdown|rollback|delsnapshot|snapshot|start) ' "$TVM/qm.log"; }
  _tvm_ok() { # _tvm_ok <description> <condition…>
    local what="$1"
    shift
    if "$@"; then pass "test-vm: $what"; else
      fail "test-vm: $what"
      sed 's/^/      /' "$TVM/out"
    fi
  }

  _tvm try demo && _tvm_ran "--desktop two core=1.1.0"
  _tvm_ok "try installs main by default" test $? -eq 0
  _tvm_ok "try without --reset never touches the VM's power or disk" test ! -s "$TVM/qm.log"
  _tvm try demo v1.0.0 && _tvm_ran " fixed core=1.0.0"
  _tvm_ok "try <release> is the repo as it LAST stood on that Core, without --desktop if it has none" test $? -eq 0
  _tvm try demo main --core main && _tvm_ran "--desktop two core=9.9.9" &&
    [[ ! -e "$TVM/home/code/dotgibson/dotfiles-Demo/core/zz-not-vendored" ]]
  _tvm_ok "--core vendors a Core branch, filtered" test $? -eq 0
  _tvm try demo && _tvm_ran "--desktop two core=1.1.0"
  _tvm_ok "the next try undoes an earlier --core" test $? -eq 0
  ! _tvm try demo v8.8.8 && [[ ! -e "$TVM/home/ran" ]]
  _tvm_ok "an unknown release stops before the bootstrap" test $? -eq 0

  _tvm reset demo --yes && [[ "$(grep -E '^(stop|rollback|start)' "$TVM/qm.log" | tr '\n' ' ')" == "stop 192 rollback 192 ready start 192 " ]]
  _tvm_ok "reset stops, rolls back to ready and starts" test $? -eq 0
  ! _tvm reset demo && ! _tvm_touched
  _tvm_ok "reset without --yes or an answer changes nothing" test $? -eq 0
  ! _tvm reset demo nope --yes && ! _tvm_touched
  _tvm_ok "reset to a snapshot that is not there changes nothing" test $? -eq 0
  export TVM_NAME=pihole
  ! _tvm reset demo --yes && ! _tvm_touched
  _tvm_ok "a VM id that belongs to another machine is refused" test $? -eq 0
  unset TVM_NAME
  ! _tvm save demo clean --yes && ! _tvm_touched
  _tvm_ok "save never replaces clean" test $? -eq 0
  _tvm save demo --yes && [[ "$(grep -E '^(shutdown|delsnapshot|snapshot|start)' "$TVM/qm.log" | cut -d' ' -f1 | tr '\n' ' ')" == "shutdown delsnapshot snapshot start " ]]
  _tvm_ok "save shuts down, replaces the snapshot and starts" test $? -eq 0
  ! _tvm try demo 'main;reboot' && [[ ! -e "$TVM/home/ran" ]]
  _tvm_ok "a name with shell characters is refused" test $? -eq 0
  export -n TVM
fi
