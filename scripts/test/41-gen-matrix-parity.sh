# scripts/test/41-gen-matrix-parity.sh
# porting-matrix + desktop-bar parity generation (gen-porting-matrix.sh, gen-desktop-parity.sh)
#
# A SOURCED FRAGMENT of scripts/test-core.sh — not a standalone script. It runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh. See the
# header of scripts/test-core.sh for the contract.

# Fragments embed zsh code as single-quoted literals on purpose: the `$…` inside them
# must be expanded by the zsh CHILD, not by this bash parent. SC2016 is therefore a
# false positive file-wide, exactly as it is in the dispatcher.
# shellcheck disable=SC2016

# ── porting-matrix generation (scripts/gen-porting-matrix.sh) ────────────────
# PORTING-MATRIX.md's generated blocks — two data tables rendered from the sibling OS
# repos, plus one fleet-version enumeration per tool from this repo's own TSV, all
# registered in BLOCKS — are gated by audit-core.sh
# §9h. The fleet-fed half is an ENVIRONMENT skip when the siblings are not checked out,
# which is what CI's lone checkout looks like, so nothing in the real gate ever exercises
# a red there. Everything worth pinning therefore lives here: the drift direction (1), the
# cannot-answer direction (2), and the uncovered direction (3), told apart on purpose
# because the audit maps each to a different verdict — plus the --local seam (#1046),
# which is the in-repo blocks' gate and the one direction a lone clone CAN red.
#
# The fixture is a stub Core tree (one marker pair per BLOCKS id, hand-authored lines either
# side) and a fake FLEET: seven sibling directories, each with a .git so it resolves
# like a checkout, minimal os/*.capabilities, and install/packages.txt files
# SYNTHESISED FROM THE SCRIPT'S OWN PKG_ROWS — the first candidate of every derived cell,
# so the registry is the thing under test (the aliases generator's argument, in
# scripts/test/40-gen-theme-aliases.sh, for using the real zsh
# sources). Debian's file carries the tiers and floors the real one does, and the fixture
# ships a copy of pkg_filter_lines because the generator sources the repo's own filter.
#
# The REPOSITORY SCRIPT is run with --root AND --fleet from a third directory, so the
# documented fixture mechanism is what is exercised (the same rule the aliases generator
# in scripts/test/40-gen-theme-aliases.sh follows).
# ── SCOPE GATE: cross-cutting tooling ─────────────────────────────────────────
# SCOPE_TOOLING is DERIVED by scripts/lib/common.sh :: _set_scope — on for ANY area, off
# only for the explicit `--scope none`. This fragment tests scripts/ itself, which belongs
# to no single area, and was gated by nothing: five such fragments were 311.9s of the
# 375.3s that `--scope none` cost before any of this (#467). CI coverage does not move —
# ci-classify.sh's `scripts/*` arm sets shell=true, so every diff that can reach this
# tooling still selects an area and still runs it.
if ! ((SCOPE_TOOLING)); then
  hdr "porting-matrix + desktop-bar parity generation"
  skip "porting-matrix + desktop-bar parity generation (out of scope)"
  return 0
fi

# The registry helpers: the fixtures below are built from the generators' REAL registries,
# read through the library's one parser rather than a per-registry awk (#1144).
# shellcheck source=scripts/lib/gen-region.sh
source "$HERE/scripts/lib/gen-region.sh"

if have git; then
  hdr "porting-matrix generation (scripts/gen-porting-matrix.sh)"
  GPR="$SANDBOX/matrixrepo"
  GPF="$SANDBOX/matrixfleet"
  # THE REGISTRY, read out of the script's source by the library's parser — the same one
  # every other fragment uses, so this suite can no longer be coupled to one script's
  # variable NAMES (until #1144 it parsed three, and one of them had to be warned off a
  # fourth whose name ended the same way). id<TAB>scope<TAB>tool, per the comment above it.
  _gp_blocks="$(region_registry_from_script "$HERE/scripts/gen-porting-matrix.sh")"
  _gp_ids="$(region_registry_ids "$_gp_blocks")"
  _gp_rows="$(region_registry_from_script "$HERE/scripts/gen-porting-matrix.sh" PKG_ROWS)"
  # The block -> tool map: the rows whose tool column is filled, as id<TAB>tool. Every
  # fleet-version assertion below is driven from THIS rather than from a hand-written list of
  # three tools, so a fourth tool costs a registry line and no test edit — which is the
  # property the fixture document already has and the fixture DATA did not (#1082).
  _gp_fv="$(awk -F'\t' '$3 != "" { print $1 "\t" $3 }' <<<"$_gp_blocks")"

  _gp_caps() { # _gp_caps <file> <prefix> — a minimal declaration whose verbs all start with <prefix>
    printf 'PKG_REFRESH=%s refresh\nPKG_UPGRADE=%s upgrade\nPKG_INSTALL=%s install\nPKG_REMOVE=%s remove\nPKG_SEARCH=%s search\nPKG_OWNS=%s owns\nPKG_COUNT_PENDING=%s pending\nSCHEDULER=none\n' \
      "$2" "$2" "$2" "$2" "$2" "$2" "$2" >"$1"
  }
  _gp_fixture() {
    local r
    rm -rf "$GPR" "$GPF"
    mkdir -p "$GPR" "$GPR/scripts"
    # The fleet-versions block reads this the way the packages block reads the OS repos,
    # so the fixture has to supply it. Deliberately spans the floor — one row above, one
    # equal to it, one below — because the status column is DERIVED, and a fixture where
    # every row lands on the same side could not tell a working comparison from a stuck one.
    # The dates are far-future on purpose: the staleness reporter writes to stderr, and a
    # fixture that started emitting "not re-verified in 90 days" the moment the calendar
    # rolled past it would make this suite noisier every year for no signal.
    # ONE floor value reused for every registered tool: the fixture is hermetic, so the real
    # floors are irrelevant and copying them here would only give them a second home. Targets
    # are namespaced BY TOOL, because the defect this suite has to catch is a block rendering
    # another tool's rows — and it cannot see that if the target names collide.
    : >"$GPR/scripts/fleet-package-versions.tsv"
    while IFS="$(printf '\t')" read -r _fv_id _fv_tool; do
      [[ -n "$_fv_tool" ]] || continue
      printf '%b\n' \
        "floor\t$_fv_tool\t1.8.2" \
        "ver\t$_fv_tool\tFixture $_fv_tool Above\t1.10.0\t2099-01-01\tfixture" \
        "ver\t$_fv_tool\tFixture $_fv_tool Equal\t1.8.2\t2099-01-01\tfixture" \
        "ver\t$_fv_tool\tFixture $_fv_tool Below\t1.7.1\t2099-01-01\tfixture" \
        >>"$GPR/scripts/fleet-package-versions.tsv"
    done <<EOF
$_gp_fv
EOF
    {
      printf '# fixture matrix\n\nhand-authored above the first block\n\n'
      for _id in $_gp_ids; do
        printf '<!-- core:porting-matrix:gen %s -->\n<!-- core:porting-matrix:end %s -->\n\n' "$_id" "$_id"
      done
      printf 'hand-authored below the last block\n'
    } >"$GPR/PORTING-MATRIX.md"
    for r in MacBook Fedora Arch openSUSE Alpine Gentoo NixOS FreeBSD Void Termux OpenBSD NetBSD Debian; do
      mkdir -p "$GPF/dotfiles-$r/.git" "$GPF/dotfiles-$r/os" "$GPF/dotfiles-$r/install" "$GPF/dotfiles-$r/scripts"
    done
    _gp_caps "$GPF/dotfiles-MacBook/os/macos.capabilities" brew
    _gp_caps "$GPF/dotfiles-Fedora/os/fedora.capabilities" dnf
    _gp_caps "$GPF/dotfiles-Arch/os/arch.capabilities" pacman
    _gp_caps "$GPF/dotfiles-openSUSE/os/opensuse.capabilities" zypper
    _gp_caps "$GPF/dotfiles-openSUSE/os/opensuse.leap.capabilities" zypper
    _gp_caps "$GPF/dotfiles-openSUSE/os/opensuse.microos.capabilities" zypper
    _gp_caps "$GPF/dotfiles-Alpine/os/alpine.capabilities" apk
    _gp_caps "$GPF/dotfiles-Gentoo/os/gentoo.capabilities" emerge
    _gp_caps "$GPF/dotfiles-FreeBSD/os/freebsd.capabilities" pkg
    _gp_caps "$GPF/dotfiles-Void/os/void.capabilities" xbps
    _gp_caps "$GPF/dotfiles-Termux/os/termux.capabilities" pkg
    _gp_caps "$GPF/dotfiles-OpenBSD/os/openbsd.capabilities" pkg_add
    _gp_caps "$GPF/dotfiles-NetBSD/os/netbsd.capabilities" pkgin
    _gp_caps "$GPF/dotfiles-Debian/os/debian.capabilities" apt
    _gp_caps "$GPF/dotfiles-Debian/os/debian.kali.capabilities" apt
    # The Leap/Tumbleweed pair disagrees on exactly one verb; one value carries a pipe.
    sed -i.bak 's/^PKG_UPGRADE=zypper upgrade$/PKG_UPGRADE=zypper dup/' "$GPF/dotfiles-openSUSE/os/opensuse.capabilities" && rm -f "$GPF/dotfiles-openSUSE/os/opensuse.capabilities.bak"
    # The transactional third (dotfiles-openSUSE#191) differs on the three mutating verbs
    # and agrees on the rest — the shape the real declaration has, so the column renders
    # three labels on upgrade and still one unlabelled cell on refresh.
    sed -i.bak -e 's/^PKG_UPGRADE=zypper upgrade$/PKG_UPGRADE=transactional-update dup/' \
      -e 's/^PKG_INSTALL=zypper install$/PKG_INSTALL=transactional-update -n pkg in/' \
      -e 's/^PKG_REMOVE=zypper remove$/PKG_REMOVE=transactional-update -n pkg rm/' \
      "$GPF/dotfiles-openSUSE/os/opensuse.microos.capabilities" && rm -f "$GPF/dotfiles-openSUSE/os/opensuse.microos.capabilities.bak"
    sed -i.bak 's/^PKG_SEARCH=apk search$/PKG_SEARCH=apk search -v|cat/' "$GPF/dotfiles-Alpine/os/alpine.capabilities" && rm -f "$GPF/dotfiles-Alpine/os/alpine.capabilities.bak"
    # ── the two declarations with NO PKG_COUNT_PENDING ───────────────────────────────
    # Both are legal: scripts/check-capabilities.sh relaxes that key under
    # PROVISIONER=declarative and whenever PKG_APPLY_PENDING is declared beside it. Before
    # #1065 the generator refused both with `<col> declares no PKG_COUNT_PENDING` and
    # exit 2, which is why the Fedora atomic column could not be registered at all.
    #
    # ATOMIC (dotfiles-Fedora#189): drops the count verb, declares the staged probe. Its
    # column therefore renders TWO labels, and the atomic half is a verb plus a tail.
    _gp_caps "$GPF/dotfiles-Fedora/os/fedora.atomic.capabilities" rpm-ostree
    sed -i.bak -e '/^PKG_COUNT_PENDING=/d' \
      -e 's/^SCHEDULER=none$/PROVISIONER=atomic\nPKG_APPLY=rpm-ostree apply\nPKG_APPLY_PENDING=rpm-ostree staged\nSCHEDULER=none/' \
      "$GPF/dotfiles-Fedora/os/fedora.atomic.capabilities" && rm -f "$GPF/dotfiles-Fedora/os/fedora.atomic.capabilities.bak"
    # DECLARATIVE (dotfiles-NixOS): drops the count verb and declares NO probe either —
    # packages-pending is not a thing the host knows, so the cell is a bare dash.
    _gp_caps "$GPF/dotfiles-NixOS/os/nixos.capabilities" nix
    sed -i.bak -e '/^PKG_COUNT_PENDING=/d' \
      -e 's/^SCHEDULER=none$/PROVISIONER=declarative\nSCHEDULER=none/' \
      "$GPF/dotfiles-NixOS/os/nixos.capabilities" && rm -f "$GPF/dotfiles-NixOS/os/nixos.capabilities.bak"
    # The tier filter the generator sources: the same function dotfiles-Debian ships.
    cat >"$GPF/dotfiles-Debian/scripts/pkg-filter.sh" <<'PF'
pkg_filter_lines() {
  local file="$1" id="$2" line list
  [[ -f "$file" && -r "$file" ]] || return 1
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" =~ \#[[:space:]]*only:([A-Za-z0-9_,-]+) ]]; then
      list=",${BASH_REMATCH[1]},"
      [[ "$list" == *",$id,"* ]] || continue
    fi
    if [[ "$line" =~ \#[[:space:]]*skip:([A-Za-z0-9_,-]+) ]]; then
      list=",${BASH_REMATCH[1]},"
      [[ "$list" == *",$id,"* ]] && continue
    fi
    printf '%s\n' "$line"
  done <"$file"
}
PF
    # packages.txt per column, from the registry: header prose, a commented-out entry
    # and a continuation line first (the parser must skip all three), then one line per
    # derived cell. Gentoo names are atoms; Debian's one file serves Kali AND Debian.
    for r in Arch openSUSE Alpine Gentoo FreeBSD Void Termux OpenBSD NetBSD Debian; do
      printf '# fixture list\n# ── section ──\n# rust-analyzer  # commented out on purpose\nfixture-only-pkg  # continuation follows\n                  # …continued\n\n' >"$GPF/dotfiles-$r/install/packages.txt"
    done
    # A skip:ubuntu line on a package NO row claims: the Debian/Ubuntu column is read
    # under both IDs, and a split the table does not render must be harmless.
    printf 'fixture-debian-only  # skip:ubuntu — not a matrix row\n' >>"$GPF/dotfiles-Debian/install/packages.txt"
    awk -F'\t' -v fleet="$GPF" '
      function tool(l) { sub(/[^A-Za-z0-9._+-].*/, "", l); return l }
      function dname(cell, cand,  n) {
        if (substr(cell, 1, 1) != "=") return ""
        n = substr(cell, 2); sub(/[^A-Za-z0-9._+\/-].*/, "", n)
        return (n != "") ? n : cand
      }
      NF == 13 {
        c = ($2 == "-") ? tool($1) : $2; sub(/ .*/, "", c); t = tool($1)
        floor = (t == "neovim") ? " min:0.12.0" : ""
        a = dname($3, c); o = dname($4, c); al = dname($5, c); g = dname($6, c); k = dname($7, c); d = dname($8, c); fb = dname($9, c); vo = dname($10, c); tx = dname($11, c); ob = dname($12, c); nb = dname($13, c)
        # Output targets PARENTHESISED: gawk reads `>> fleet "/x"` as one file name, but
        # BSD awk (the macOS leg) and mawk (the Ubuntu leg) stop at `fleet` — the
        # fixture lists came out empty there and every derived cell failed as unmatched.
        if (a != "") print a "  # " t >> (fleet "/dotfiles-Arch/install/packages.txt")
        if (o != "") print o "  # " t >> (fleet "/dotfiles-openSUSE/install/packages.txt")
        if (al != "") print al "  # " t >> (fleet "/dotfiles-Alpine/install/packages.txt")
        if (g != "") print "fx-cat/" g "  # bin:" t floor >> (fleet "/dotfiles-Gentoo/install/packages.txt")
        if (fb != "") print fb "  # " t >> (fleet "/dotfiles-FreeBSD/install/packages.txt")
        if (vo != "") print vo "  # " t >> (fleet "/dotfiles-Void/install/packages.txt")
        if (tx != "") print tx "  # " t >> (fleet "/dotfiles-Termux/install/packages.txt")
        if (ob != "") print ob "  # " t >> (fleet "/dotfiles-OpenBSD/install/packages.txt")
        if (nb != "") print nb "  # " t >> (fleet "/dotfiles-NetBSD/install/packages.txt")
        deb = fleet "/dotfiles-Debian/install/packages.txt"
        if (k != "" && k == d) print k "  # " t >> deb
        else {
          if (k != "") print k "  # only:kali" floor " " t >> deb
          if (d != "") print d "  # skip:kali " t >> deb
        }
      }' <<EOF
$_gp_rows
EOF
  }
  # Run from $SANDBOX, not from $GPR or the repo: proves --root/--fleet, not the cwd, pick the trees.
  _gp_run() { (cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-porting-matrix.sh" --root "$GPR" --fleet "$GPF" "$@" >/dev/null 2>&1; echo $?); }
  _gp_out() { (cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-porting-matrix.sh" --root "$GPR" --fleet "$GPF" "$@" 2>&1); }
  # A LONE CLONE: the fixture Core tree with NO fleet beside it — every CI leg, and every
  # worktree run, where $HERE/.. is .claude/worktrees/. $GPR/scripts/fleet-package-versions.tsv
  # is still right there, which is the whole point: one block's input never left the repo.
  _gp_run_lone() { (cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-porting-matrix.sh" --root "$GPR" --fleet "$SANDBOX/nowhere" "$@" >/dev/null 2>&1; echo $?); }
  _gp_out_lone() { (cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-porting-matrix.sh" --root "$GPR" --fleet "$SANDBOX/nowhere" "$@" 2>&1); }
  _gp_row() { grep -qF -- "$1" "$GPR/PORTING-MATRIX.md"; }
  # _gp_cells <cell> [cell ...] — a row match that is BLIND TO COLUMN PADDING. The tables
  # are emitted through _table in prettier's aligned form, so every cell is padded to its
  # column's width — and those widths move whenever any value in the column changes length.
  # A fixed-string match on the unpadded text was silently coupled to the fixture's longest
  # row; asserting the CELLS instead says what the test actually means.
  _gp_cells() {
    local re="\\|" c
    for c in "$@"; do
      c="$(printf '%s' "$c" | sed 's/[][\.^$*+?(){}|]/\\&/g')"
      re="$re *$c *\\|"
    done
    grep -qE -- "$re" "$GPR/PORTING-MATRIX.md"
  }

  _gp_fixture
  _gp_gen_rc="$(_gp_run)"
  if [[ "$_gp_gen_rc" == 0 ]]; then
    pass "gen-porting-matrix: renders a fixture tree + fleet clean"
  else
    fail "gen-porting-matrix: bare run failed on a clean fixture (rc=$_gp_gen_rc): $(_gp_out | head -n 3)"
  fi
  if [[ "$(_gp_run --check)" == 0 ]]; then
    pass "gen-porting-matrix: --check is 0 on a freshly generated tree"
  else
    fail "gen-porting-matrix: --check reported drift on its own output"
  fi

  # fleet-versions: the status column is DERIVED from the version, never recorded, which is
  # the whole point of the block — footnote 34 was corrected twice because a version and the
  # verdict filed beside it disagreed. 1.10.0 is the row that matters: a string compare ranks
  # it BELOW 1.8.2 and would mark it below the floor.
  _gp_derive_bad=""
  while IFS="$(printf '\t')" read -r _fv_id _fv_tool; do
    [[ -n "$_fv_tool" ]] || continue
    _gp_cells "Fixture $_fv_tool Above" '1.10.0' 'at or above' &&
      _gp_cells "Fixture $_fv_tool Equal" '1.8.2' 'at or above' &&
      _gp_cells "Fixture $_fv_tool Below" '1.7.1' '**below**' ||
      _gp_derive_bad="$_gp_derive_bad $_fv_tool"
  done <<EOF
$_gp_fv
EOF
  if [[ -z "$_gp_derive_bad" ]]; then
    pass "gen-porting-matrix: every fleet-version block derives at/below from the version, field-wise (1.10.0 outranks 1.8.2)"
  else
    fail "gen-porting-matrix: the floor comparison is wrong for:$_gp_derive_bad"
  fi

  # EVERY generated table is emitted in prettier's aligned form, and that is a contract with
  # a second tool, not a preference. This file's header states it: conform runs prettierd on
  # markdown at save, so an unpadded table is re-padded the next time anyone opens
  # PORTING-MATRIX.md — and then --check calls it drift. `make gen-porting-matrix` puts it
  # back, prettierd re-pads it, and the two gates loop, each correct on its own terms.
  #
  # fleet-versions shipped raw `printf '| %s | … |'` rows and was the one block that was not
  # a fixed point (#836). Asserted WITHOUT prettier, which the suite cannot depend on:
  # in an aligned table every row of a block has the same rendered width, so a single
  # unpadded row shows up as a second distinct width. Code points, not bytes — the target
  # names carry no multi-byte characters today but the packages table's superscripts do,
  # and a byte count would call that table ragged the moment this helper is reused.
  # SCOPED TO THE BLOCK, not to a row pattern: the three tables legitimately have different
  # widths from each other, so counting across the whole file answers a question nobody asked.
  _gp_widths() { # $1 = block id -> how many distinct rendered widths its rows have
    awk -v id="$1" '
      BEGIN { for (i = 128; i < 192; i++) cont[sprintf("%c", i)] = 1 }
      function width(s,  i, n, w) { n = length(s); w = 0; for (i = 1; i <= n; i++) if (!(substr(s, i, 1) in cont)) w++; return w }
      $0 ~ ("core:porting-matrix:gen " id " -->") { f = 1; next }
      f && $0 ~ ("core:porting-matrix:end " id " -->") { f = 0 }
      f && /^\|/ { seen[width($0)] = 1 }
      END { n = 0; for (w in seen) n++; print n }
    ' "$GPR/PORTING-MATRIX.md"
  }
  _gp_width_bad=""
  while IFS="$(printf '\t')" read -r _fv_id _fv_tool; do
    [[ -n "$_fv_id" ]] || continue
    [[ "$(_gp_widths "$_fv_id")" == 1 ]] || _gp_width_bad="$_gp_width_bad $_fv_id($(_gp_widths "$_fv_id"))"
  done <<EOF
$_gp_fv
EOF
  if [[ -z "$_gp_width_bad" ]]; then
    pass "gen-porting-matrix: every fleet-version block's rows are column-aligned (a prettier fixed point)"
  else
    fail "gen-porting-matrix: distinct row widths in:$_gp_width_bad — the block is not aligned, so prettierd will re-pad it and --check will call that drift (#836)"
  fi

  # The RENDERED BYTES, one row per rule.
  if _gp_row '`neovim` ≥ 0.12.0' && _gp_row '`fx-cat/neovim` ≥ 0.12.0'; then
    pass "gen-porting-matrix: a # min: floor renders as ≥ on the derived cell (Debian and Gentoo grammars)"
  else
    fail "gen-porting-matrix: the neovim floor did not render"
  fi
  if grep -E '^\| neovim³³ .*\| asset²⁸ +(\| [^|]+){5}\|$' "$GPR/PORTING-MATRIX.md" >/dev/null; then
    pass "gen-porting-matrix: an only:kali line reaches the Kali column and not Debian/Ubuntu"
  else
    fail "gen-porting-matrix: the neovim row's Debian cell is not the registry's asserted asset²⁸"
  fi
  if _gp_row 'Leap: `zypper upgrade` · Tumbleweed: `zypper dup` · Transactional: `transactional-update dup`'; then
    pass "gen-porting-matrix: a multi-declaration column renders every value, labelled, in registry order"
  else
    fail "gen-porting-matrix: the openSUSE upgrade cell did not render all three declarations in registry order"
  fi
  if _gp_row '`zypper refresh`' && ! _gp_row 'Leap: `zypper refresh`'; then
    pass "gen-porting-matrix: a multi-declaration column renders an agreed value once, unlabelled"
  else
    fail "gen-porting-matrix: an agreed value was rendered twice or labelled"
  fi
  if _gp_row '`emerge install <atom>`' && _gp_row '`apt install <pkg>`' && _gp_row '`brew owns <path>`³⁸'; then
    pass "gen-porting-matrix: placeholders follow the column's unit and the footnote marks follow the cell"
  else
    fail "gen-porting-matrix: a placeholder or a cell mark is missing from the commands table"
  fi
  if _gp_row '`apk search -v\|cat <term>`'; then
    pass "gen-porting-matrix: escapes | inside a cell as \\|"
  else
    fail "gen-porting-matrix: a pipe inside a declared value was not escaped — the table would break"
  fi
  if grep -E '^\| Tool +\| Arch +\| openSUSE +\| Alpine +\| Gentoo \(atom\) +\| Kali \(apt\)²¹ᵃ +\| Debian/Ubuntu +\| FreeBSD +\| Void +\| Android \(Termux\) +\| OpenBSD +\| NetBSD +\|$' "$GPR/PORTING-MATRIX.md" >/dev/null &&
    grep -E '^(\| -+ ){12}\|$' "$GPR/PORTING-MATRIX.md" >/dev/null; then
    pass "gen-porting-matrix: the table is emitted in prettier's aligned form"
  else
    fail "gen-porting-matrix: the header or delimiter row is not aligned"
  fi
  _gp_list_out="$(_gp_out --list)"
  if grep -q "^packages	neovim	kali	derived	dotfiles-Debian/install/packages.txt:[0-9]" <<<"$_gp_list_out" &&
    grep -q '^packages	neovim	debian	asserted	' <<<"$_gp_list_out" && grep -q '^commands	install	gentoo	derived	' <<<"$_gp_list_out" &&
    grep -q '^commands	upgrade	opensuse	derived	dotfiles-openSUSE/os/opensuse.leap.capabilities dotfiles-openSUSE/os/opensuse.capabilities dotfiles-openSUSE/os/opensuse.microos.capabilities$' <<<"$_gp_list_out"; then
    pass "gen-porting-matrix: --list names each cell's provenance, derived cells by file:line, every declaration of a multi-file column"
  else
    fail "gen-porting-matrix: --list is missing a derived, an asserted or a commands row"
  fi

  # COVERAGE, NOT SAMPLES — and this is the assertion whose absence let #1096 happen. The
  # case above spot-checks four rows and passed for as long as the fleet-versions block
  # wrote no provenance at all, while --help promised "every cell's provenance". Derive the
  # expected set from BLOCKS (parsed out of the script above) so a NEWLY registered
  # block fails here until it is listed, the same way preflight refuses an unregistered
  # marker. Spot-checks say a row is right; only this says none is missing.
  _gp_cov_missing=""
  for _id in $_gp_ids; do
    grep -q "^$_id	" <<<"$_gp_list_out" || _gp_cov_missing="$_gp_cov_missing $_id"
  done
  if [[ -z "$_gp_cov_missing" ]]; then
    pass "gen-porting-matrix: --list emits provenance for EVERY registered block ($_gp_ids)"
  else
    fail "gen-porting-matrix: --list is silent about block(s):$_gp_cov_missing — --help promises every cell's provenance (#1096)"
  fi

  # The fleet-versions rows specifically: three cells per target, and the COMPUTED one
  # names both lines that decided it. A status cell citing only the version row would hide
  # the floor it was compared against, which is the half that moves on a floor bump.
  # The block id AND its tool in ONE pattern, per registered block. That pairing is what
  # catches a renderer filing every block's provenance under one hard-coded id — which the
  # coverage loop above cannot see, because the id it looks for IS present.
  _gp_prov_bad=""
  while IFS="$(printf '\t')" read -r _fv_id _fv_tool; do
    [[ -n "$_fv_tool" ]] || continue
    grep -qE "^$_fv_id	Fixture $_fv_tool Above	version	derived	scripts/fleet-package-versions\.tsv:[0-9]+$" <<<"$_gp_list_out" &&
      grep -qE "^$_fv_id	Fixture $_fv_tool Below	vs-floor	derived	scripts/fleet-package-versions\.tsv:[0-9]+ vs scripts/fleet-package-versions\.tsv:[0-9]+$" <<<"$_gp_list_out" &&
      grep -qE "^$_fv_id	Fixture $_fv_tool Equal	verified	derived	scripts/fleet-package-versions\.tsv:[0-9]+$" <<<"$_gp_list_out" ||
      _gp_prov_bad="$_gp_prov_bad $_fv_id"
  done <<EOF
$_gp_fv
EOF
  if [[ -z "$_gp_prov_bad" ]]; then
    pass "gen-porting-matrix: every fleet-version block files ITS tool's provenance under ITS id, repo-relative, the derived verdict citing the floor row too"
  else
    fail "gen-porting-matrix: provenance missing, absolute, filed under the wrong block id, or citing one line for the computed cell:$_gp_prov_bad"
  fi

  # NEGATIVE — drift INSIDE a block exits 1, names the file and the fix, and writes nothing.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak 's/| `eza`             |/| `exa`             |/' "$GPR/PORTING-MATRIX.md" && rm -f "$GPR/PORTING-MATRIX.md.bak"
  _gp_drift_rc="$(_gp_run --check)"
  _gp_drift_out="$(_gp_out --check)"
  if [[ "$_gp_drift_rc" == 1 ]] && grep -q 'PORTING-MATRIX.md' <<<"$_gp_drift_out" && grep -q 'make gen-porting-matrix' <<<"$_gp_drift_out"; then
    pass "gen-porting-matrix: --check exits 1 on drift inside a block and names the file and the fix"
  else
    fail "gen-porting-matrix: drift inside a block was not reported as 1 with the fix (rc=$_gp_drift_rc)"
  fi
  _gp_before="$(git hash-object "$GPR/PORTING-MATRIX.md")"
  _gp_run --check >/dev/null
  if [[ "$(git hash-object "$GPR/PORTING-MATRIX.md")" == "$_gp_before" ]]; then
    pass "gen-porting-matrix: --check writes nothing, even to a drifted file"
  else
    fail "gen-porting-matrix: --check REPAIRED a drifted file — the gate can never be red"
  fi

  # THE ISSUE'S OWN VERIFICATION (#686): a package renamed in one repo, nothing regenerated.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak 's/^yq  # yq$/go-yq  # yq/' "$GPF/dotfiles-Arch/install/packages.txt" && rm -f "$GPF/dotfiles-Arch/install/packages.txt.bak"
  if [[ "$(_gp_run --check)" == 1 ]]; then
    pass "gen-porting-matrix: a package renamed to another candidate in one repo is drift (1)"
  else
    fail "gen-porting-matrix: renaming yq → go-yq in the Arch fixture was not reported as drift"
  fi
  sed -i.bak 's/^go-yq  # yq$/nonsense  # yq/' "$GPF/dotfiles-Arch/install/packages.txt" && rm -f "$GPF/dotfiles-Arch/install/packages.txt.bak"
  _gp_gone_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 2 ]] && grep -q 'yq / arch: no line in dotfiles-Arch/install/packages.txt installs it' <<<"$_gp_gone_out"; then
    pass "gen-porting-matrix: a package renamed to an unknown name fails --check with 2 and is named"
  else
    fail "gen-porting-matrix: a derived cell with no package behind it was not caught as 2 by name"
  fi
  # A bumped floor is drift, not structure.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak 's/min:0.12.0/min:0.13.0/' "$GPF/dotfiles-Debian/install/packages.txt" && rm -f "$GPF/dotfiles-Debian/install/packages.txt.bak"
  if [[ "$(_gp_run --check)" == 1 ]]; then
    pass "gen-porting-matrix: a bumped # min: floor without regeneration is drift (1)"
  else
    fail "gen-porting-matrix: a floor bump in the Debian fixture was not reported as drift"
  fi
  # The OTHER half of the table: a repo starts installing an ASSERTED tool.
  _gp_fixture && _gp_run >/dev/null
  printf 'viddy  # now packaged\n' >>"$GPF/dotfiles-Arch/install/packages.txt"
  _gp_flip_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 2 ]] && grep -q 'viddy / arch is asserted as' <<<"$_gp_flip_out" && grep -q 'change the cell to =' <<<"$_gp_flip_out"; then
    pass "gen-porting-matrix: a repo installing an asserted tool fails --check with 2 and names the cell to flip"
  else
    fail "gen-porting-matrix: an asserted cell the repo now installs went unreported"
  fi
  # A tiered line that reaches the WRONG column is a registry mismatch, not silence.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak 's/^neovim  # only:kali/neovim  # /' "$GPF/dotfiles-Debian/install/packages.txt" && rm -f "$GPF/dotfiles-Debian/install/packages.txt.bak"
  _gp_tier_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 2 ]] && grep -q 'neovim / debian is asserted as' <<<"$_gp_tier_out"; then
    pass "gen-porting-matrix: dropping only:kali makes the line reach Debian, where the cell is asserted — caught (2)"
  else
    fail "gen-porting-matrix: a tier change that contradicts an asserted cell went unreported"
  fi
  # The Debian/Ubuntu column is ONE cell for two IDs: a skip:ubuntu on a claimed package
  # is a split the cell cannot show, so it is a refusal naming the tier — never a cell that
  # reads as shared because the debian pass saw the line.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak 's/^eza  # eza$/eza  # skip:ubuntu eza/' "$GPF/dotfiles-Debian/install/packages.txt" && rm -f "$GPF/dotfiles-Debian/install/packages.txt.bak"
  _gp_split_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 2 ]] && grep -q 'eza / debian: the ubuntu tier does not install it but another tier of the same column does' <<<"$_gp_split_out"; then
    pass "gen-porting-matrix: a skip:ubuntu on a claimed package is a refusal (2) naming the tier, not a shared-looking cell"
  else
    fail "gen-porting-matrix: a Debian/Ubuntu tier split rendered or went unnamed (out: $(head -n 1 <<<"$_gp_split_out"))"
  fi
  # A declaration missing a required verb cannot render.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak '/^PKG_OWNS=/d' "$GPF/dotfiles-Arch/os/arch.capabilities" && rm -f "$GPF/dotfiles-Arch/os/arch.capabilities.bak"
  _gp_key_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 2 ]] && grep -q 'arch declares no PKG_OWNS' <<<"$_gp_key_out"; then
    pass "gen-porting-matrix: a declaration missing a verb is a structural failure (2), named"
  else
    fail "gen-porting-matrix: a missing PKG_* key was not caught as 2"
  fi

  # ── THE ABSENT COUNT VERB, all four arms (#1065 follow-up; the atomic + NixOS columns) ──
  # scripts/check-capabilities.sh permits PKG_COUNT_PENDING to be missing in exactly two
  # cases, and the generator renders a cell in exactly those two. The assertion ABOVE is the
  # other half and the more important one: it must keep failing, because the whole risk of
  # this relaxation is that it turns "a declaration lost a verb" into a dash in a green
  # table. Do not weaken it — the four arms below only have value while it holds.
  _gp_fixture && _gp_run >/dev/null
  _gp_abs_out="$(_gp_out)"
  # (1) STAGED: the count verb is gone but PKG_APPLY_PENDING is declared, so the cell shows
  # the verb the host DOES have, with the question it answers outside the code span.
  if grep -qE '^\| count-pending .*Atomic: `rpm-ostree staged` \(staged\?\)' "$GPR/PORTING-MATRIX.md"; then
    pass "gen-porting-matrix: an atomic declaration with no count verb renders its staged probe, tailed"
  else
    fail "gen-porting-matrix: the atomic count-pending cell is not the staged probe — got: $(grep -m1 '^| count-pending' "$GPR/PORTING-MATRIX.md")"
  fi
  # (2) DECLARATIVE: no count verb and no probe either — a bare dash, and NOT a code span,
  # because there is no verb to put in one.
  if grep -qE '^\| count-pending .*\| — +\|' "$GPR/PORTING-MATRIX.md" &&
    ! grep -qE '^\| count-pending .*`—`' "$GPR/PORTING-MATRIX.md"; then
    pass "gen-porting-matrix: a declarative declaration with no count verb renders a bare dash, not a code span"
  else
    fail "gen-porting-matrix: the declarative count-pending cell is not a bare dash — got: $(grep -m1 '^| count-pending' "$GPR/PORTING-MATRIX.md")"
  fi
  # (3) THE BOUNDARY. Drop the probe from the atomic declaration too and NEITHER relaxation
  # applies: that is an incomplete mutable declaration, and it must fail exactly as Arch
  # does above — named, with the reason, never a dash.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak '/^PKG_APPLY_PENDING=/d' "$GPF/dotfiles-Fedora/os/fedora.atomic.capabilities" && rm -f "$GPF/dotfiles-Fedora/os/fedora.atomic.capabilities.bak"
  _gp_nrelax_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 2 ]] &&
    grep -q 'fedora (Atomic) declares no PKG_COUNT_PENDING and nothing that permits its absence' <<<"$_gp_nrelax_out"; then
    pass "gen-porting-matrix: no count verb AND no probe is still 2, naming the column and its label"
  else
    fail "gen-porting-matrix: a declaration with neither the count verb nor a probe was rendered instead of refused (out: $(head -n 1 <<<"$_gp_nrelax_out"))"
  fi
  # (4) THE RELAXATION IS ONE KEY WIDE. PROVISIONER=declarative excuses PKG_COUNT_PENDING
  # and nothing else: a declarative host that also loses PKG_SEARCH is still a refusal.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak '/^PKG_SEARCH=/d' "$GPF/dotfiles-NixOS/os/nixos.capabilities" && rm -f "$GPF/dotfiles-NixOS/os/nixos.capabilities.bak"
  _gp_wide_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 2 ]] && grep -q 'nixos declares no PKG_SEARCH' <<<"$_gp_wide_out"; then
    pass "gen-porting-matrix: PROVISIONER=declarative excuses the count verb and nothing else"
  else
    fail "gen-porting-matrix: a declarative declaration missing PKG_SEARCH was not refused (out: $(head -n 1 <<<"$_gp_wide_out"))"
  fi
  unset _gp_abs_out _gp_nrelax_out _gp_wide_out

  # UNCOVERED — a sibling not checked out is 3, names the repo, and writes nothing.
  _gp_fixture && _gp_run >/dev/null
  rm -rf "$GPF/dotfiles-Gentoo"
  _gp_before="$(git hash-object "$GPR/PORTING-MATRIX.md")"
  _gp_miss_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 3 && "$(_gp_run)" == 3 ]] && grep -q 'not checked out under .*: dotfiles-Gentoo' <<<"$_gp_miss_out" &&
    [[ "$(git hash-object "$GPR/PORTING-MATRIX.md")" == "$_gp_before" ]]; then
    pass "gen-porting-matrix: an absent sibling is 3 (uncovered) in both modes, named, and nothing is written"
  else
    fail "gen-porting-matrix: an absent sibling was not reported as 3 — or the doc was touched"
  fi
  if [[ "$(cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-porting-matrix.sh" --root "$GPR" --fleet "$SANDBOX/nowhere" --check >/dev/null 2>&1; echo $?)" == 3 ]]; then
    pass "gen-porting-matrix: a fleet root with no siblings at all is 3, not 2 and not clean"
  else
    fail "gen-porting-matrix: an empty fleet root did not exit 3"
  fi
  # …but a BROKEN DOCUMENT on that same lone checkout is still the structural 2: the
  # markers are this repo's own, so they are validated before any sibling is looked for,
  # and audit-core.sh §9h must never file a deleted marker under "not covered".
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak '/^<!-- core:porting-matrix:end packages -->$/d' "$GPR/PORTING-MATRIX.md" && rm -f "$GPR/PORTING-MATRIX.md.bak"
  _gp_lone_out="$(cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-porting-matrix.sh" --root "$GPR" --fleet "$SANDBOX/nowhere" --check 2>&1)"
  if [[ "$(cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-porting-matrix.sh" --root "$GPR" --fleet "$SANDBOX/nowhere" --check >/dev/null 2>&1; echo $?)" == 2 ]] &&
    grep -q 'packages has 1 gen marker(s) but 0 end marker(s)' <<<"$_gp_lone_out"; then
    pass "gen-porting-matrix: a broken marker is 2 even with no siblings — structure is checked before coverage"
  else
    fail "gen-porting-matrix: a broken marker on a lone checkout was filed as uncovered (3) instead of structural (2)"
  fi

  # ── --local: THE HALF OF THE DOCUMENT A LONE CLONE CAN STILL GATE (#1046) ───
  # The fleet-versions block's only input is scripts/fleet-package-versions.tsv, in this
  # repo — but the whole of --check used to sit behind the fleet resolve, so on every CI
  # leg and in every worktree that block went uncompared while §9h filed an environment
  # skip over an input it was holding. These cases pin the seam that closed it.

  # THE REGISTRY FIRST. The local subset is the rows whose scope column says so — since
  # #1144 it cannot name an unregistered id, because the row IS the registration — so what
  # is left to assert is that it is not EMPTY: `--check --local` over zero blocks is a gate
  # that cannot fail.
  _gp_local_ids="$(region_registry_where "$_gp_blocks" 2 local)"
  if [[ -n "$_gp_local_ids" ]]; then
    pass "gen-porting-matrix: at least one BLOCKS row is scoped local ($_gp_local_ids)"
  else
    fail "gen-porting-matrix: no BLOCKS row is scoped local — --local would gate nothing and report success"
  fi

  # Clean on a lone clone: 0, not the 3 the fleet-fed half gets.
  _gp_fixture && _gp_run >/dev/null
  if [[ "$(_gp_run_lone --check --local)" == 0 ]]; then
    pass "gen-porting-matrix: --check --local is 0 on a lone clone — the fleet-versions input never left this repo"
  else
    fail "gen-porting-matrix: --check --local could not answer without a fleet, though its only input is in-repo"
  fi

  # THE DEFECT ITSELF. Flip the DERIVED status word so the row contradicts its own version
  # — the exact shape footnote 34 was corrected for twice, and what generation exists to
  # prevent. One tree, two questions, two different answers.
  _gp_fixture && _gp_run >/dev/null
  # SCOPED to one block. There are four fleet-version blocks now, and an unscoped flip
  # would corrupt all of them at once — which still reds, but proves less: a gate that only
  # notices when every block is wrong is not the gate this case is about.
  sed -i.bak '/core:porting-matrix:gen fleet-versions -->/,/core:porting-matrix:end fleet-versions -->/ s/\*\*below\*\*/at or above/' "$GPR/PORTING-MATRIX.md" && rm -f "$GPR/PORTING-MATRIX.md.bak"
  _gp_loc_out="$(_gp_out_lone --check --local)"
  if [[ "$(_gp_run_lone --check --local)" == 1 ]] && grep -q 'PORTING-MATRIX.md' <<<"$_gp_loc_out"; then
    pass "gen-porting-matrix: a hand-edited fleet-versions row is drift (1) on a LONE clone — the gate §9h was blind to"
  else
    fail "gen-porting-matrix: a hand-edited fleet-versions row went unreported on a lone clone — default CI cannot see it (#1046)"
  fi
  if [[ "$(_gp_run_lone --check)" == 3 ]]; then
    pass "gen-porting-matrix: plain --check on that same tree is still 3 — the fleet-fed tables are genuinely uncovered, which is what §9h records as the scoped skip"
  else
    fail "gen-porting-matrix: --check stopped reporting an absent fleet as uncovered"
  fi

  # --local is NOT a whole-file check in disguise: it must leave the fleet-derived regions
  # exactly as found, or §9h's lone-clone arm would red on tables it cannot render.
  # SCOPED to the packages block: footnote ³⁹'s fleet-versions-eza table heads a column
  # `eza` too, and an unscoped edit would hit that LOCAL block and red --local for the right
  # reason, proving nothing about pass-through.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak '/core:porting-matrix:gen packages -->/,/core:porting-matrix:end packages -->/ s/`eza`/`exa`/' "$GPR/PORTING-MATRIX.md" && rm -f "$GPR/PORTING-MATRIX.md.bak"
  if [[ "$(_gp_run_lone --check --local)" == 0 && "$(_gp_run --check)" == 1 ]]; then
    pass "gen-porting-matrix: --local passes the fleet-derived regions through — a packages edit is drift to --check and invisible to --check --local"
  else
    fail "gen-porting-matrix: --check --local judged a block it does not render, or --check stopped seeing a packages edit"
  fi

  # THE REPAIR RUNS WHERE THE FAILURE IS DETECTED. A gate that reds on a box whose only fix
  # needs a fleet that box does not have is the shape this seam exists to avoid — so --local
  # is a write mode too, and what it writes must be what the full render would write.
  _gp_fixture && _gp_run >/dev/null
  # SCOPED to one block. There are four fleet-version blocks now, and an unscoped flip
  # would corrupt all of them at once — which still reds, but proves less: a gate that only
  # notices when every block is wrong is not the gate this case is about.
  sed -i.bak '/core:porting-matrix:gen fleet-versions -->/,/core:porting-matrix:end fleet-versions -->/ s/\*\*below\*\*/at or above/' "$GPR/PORTING-MATRIX.md" && rm -f "$GPR/PORTING-MATRIX.md.bak"
  _gp_pkg_before="$(sed -n '/core:porting-matrix:gen packages/,/core:porting-matrix:end packages/p' "$GPR/PORTING-MATRIX.md")"
  if [[ "$(_gp_run_lone --local)" == 0 ]] &&
    [[ "$(sed -n '/core:porting-matrix:gen packages/,/core:porting-matrix:end packages/p' "$GPR/PORTING-MATRIX.md")" == "$_gp_pkg_before" ]] &&
    [[ "$(_gp_widths fleet-versions)" == 1 ]] &&
    [[ "$(_gp_run --check)" == 0 ]]; then
    pass "gen-porting-matrix: --local repairs the in-repo block with no fleet, leaves the fleet-derived regions byte-identical, stays column-aligned, and the full --check then agrees"
  else
    fail "gen-porting-matrix: --local's write did not round-trip — it touched a fleet region, broke the alignment, or disagrees with the full render"
  fi

  # STRUCTURE STILL BEATS COVERAGE through the new path: a broken pair in a region --local
  # does not render is still the structural 2, not a clean partial answer.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak '/^<!-- core:porting-matrix:end packages -->$/d' "$GPR/PORTING-MATRIX.md" && rm -f "$GPR/PORTING-MATRIX.md.bak"
  _gp_lloc_out="$(_gp_out_lone --check --local)"
  if [[ "$(_gp_run_lone --check --local)" == 2 ]] &&
    grep -q 'packages has 1 gen marker(s) but 0 end marker(s)' <<<"$_gp_lloc_out"; then
    pass "gen-porting-matrix: --check --local still validates EVERY marker pair — a broken pair in a region it does not render is the structural 2"
  else
    fail "gen-porting-matrix: --check --local reported a clean or uncovered answer over a broken marker"
  fi

  # 3 IS UNREACHABLE UNDER --local, whatever the fleet is doing. This is the property §9h
  # classifies on, so assert it rather than trust it.
  _gp_fixture && _gp_run >/dev/null
  rm -rf "$GPF"
  if [[ "$(_gp_run --check --local)" != 3 && "$(_gp_run_lone --check --local)" != 3 ]]; then
    pass "gen-porting-matrix: --local can never answer 'uncovered' — every block it selects has its input in this repo"
  else
    fail "gen-porting-matrix: --local returned 3, so §9h cannot treat its exit code as fleet-independent"
  fi

  # --list --local IS a listing now (#1096). It was a usage error only while fleet-versions
  # wrote no provenance, which would have made it an empty listing that exited 0 — worse
  # than a refusal. It must cover exactly the in-repo blocks and name no sibling clone.
  #
  # SET MEMBERSHIP IS THE CLAIM, not order — so both sides are sorted. BLOCKS is declared
  # in the DOCUMENT's order and the local subset follows it, which since #1082 is not the same as
  # sorted order (footnote 5's block comes first in the file and last in a sort). Comparing a
  # sorted listing against the raw declaration would force a declaration order no reader could
  # derive from the comment above it.
  _gp_fixture && _gp_run >/dev/null
  _gp_lloc_list="$(_gp_out_lone --list --local)"
  if [[ "$(_gp_run_lone --list --local)" == 0 ]] &&
    [[ -n "$_gp_lloc_list" ]] &&
    [[ "$(cut -f1 <<<"$_gp_lloc_list" | sort -u | tr '\n' ' ')" == "$(tr ' ' '\n' <<<"$_gp_local_ids" | grep -v '^$' | sort -u | tr '\n' ' ')" ]] &&
    ! grep -q 'dotfiles-' <<<"$_gp_lloc_list"; then
    pass "gen-porting-matrix: --list --local lists exactly the in-repo blocks ($_gp_local_ids) with no fleet, naming no sibling clone"
  else
    fail "gen-porting-matrix: --list --local did not narrow to the local blocks — empty, refused, or citing a sibling repo"
  fi
  # ── THE THREE-TOOL REGISTRY (#1082) ───────────────────────────────────────────────
  # One renderer, N blocks, one tool each. Every assertion below is driven from the registry,
  # so a fourth tool costs a registry line and no test edit.

  # 1. EACH BLOCK RENDERS ITS OWN TOOL. This is #1082's defect one layer down, and it is the
  #    reason this case exists: a renderer still keyed to a hard-coded tool would print jq's
  #    rows into all three regions and file every row's provenance under one id — and every
  #    assertion above would STILL pass. The coverage loop sees the id in the listing, the
  #    widths are uniform, the verdicts derive correctly. Only "the neovim block contains
  #    neovim rows and no other tool's" says it.
  _gp_region() { # <block id> -> that block's region of the fixture document
    sed -n "/core:porting-matrix:gen $1 -->/,/core:porting-matrix:end $1 -->/p" "$GPR/PORTING-MATRIX.md"
  }
  _gp_fixture && _gp_run >/dev/null
  _gp_list_out="$(_gp_out --list)"
  _gp_iso_bad=""
  while IFS="$(printf '\t')" read -r _fv_id _fv_tool; do
    [[ -n "$_fv_tool" ]] || continue
    _gp_region "$_fv_id" | grep -q "Fixture $_fv_tool Above" ||
      _gp_iso_bad="$_gp_iso_bad $_fv_id(no-own-rows)"
    _gp_region "$_fv_id" | grep -qE "^\| Target +\| \`$_fv_tool\`" ||
      _gp_iso_bad="$_gp_iso_bad $_fv_id(wrong-header)"
    while IFS="$(printf '\t')" read -r _fv_oid _fv_otool; do
      [[ -n "$_fv_otool" && "$_fv_otool" != "$_fv_tool" ]] || continue
      _gp_region "$_fv_id" | grep -q "Fixture $_fv_otool " &&
        _gp_iso_bad="$_gp_iso_bad $_fv_id(leaked-$_fv_otool)"
    done <<EOF
$_gp_fv
EOF
  done <<EOF
$_gp_fv
EOF
  if [[ -z "$_gp_iso_bad" ]]; then
    pass "gen-porting-matrix: each fleet-version block renders ITS tool's rows and names ITS tool in the header"
  else
    fail "gen-porting-matrix: a fleet-version block rendered another tool's rows or named the wrong tool:$_gp_iso_bad"
  fi

  # 2. A REGISTERED BLOCK WHOSE TOOL HAS NO FLOOR IS 2, AND THE REFUSAL NAMES THAT TOOL. The
  #    status column is DERIVED against the floor, so a missing one is not a thin table but a
  #    table that cannot be rendered at all. A renderer still keyed to jq would find jq's
  #    floor and report success for a block that has no data of its own.
  _gp_fixture
  _gp_victim="$(awk -F"$(printf '\t')" 'NR == 1 { print $2 }' <<<"$_gp_fv")"
  sed -i.bak "/^floor	$_gp_victim	/d" "$GPR/scripts/fleet-package-versions.tsv" &&
    rm -f "$GPR/scripts/fleet-package-versions.tsv.bak"
  _gp_nofloor_out="$(_gp_out_lone --check --local)"
  if [[ "$(_gp_run_lone --check --local)" == 2 ]] &&
    grep -q 'no floor' <<<"$_gp_nofloor_out" && grep -q "$_gp_victim" <<<"$_gp_nofloor_out"; then
    pass "gen-porting-matrix: a registered block whose tool records no floor is 2, naming that tool"
  else
    fail "gen-porting-matrix: a floorless tool rendered anyway, or the refusal did not name it — the verdict column is derived against a floor that is not there"
  fi

  # 3. A TOOL IN THE TSV THAT NO BLOCK RENDERS IS 2. #1082's own defect class at the registry
  #    layer: rows recorded, nothing rendering them, so the footnote they were recorded for
  #    stays the unchecked prose this file exists to replace. Silent by construction —
  #    nothing else in this suite looks for data that produced no output.
  _gp_fixture
  printf '%b\n' 'floor\tfixture-orphan\t1.0.0' \
    'ver\tfixture-orphan\tNowhere\t1.0.0\t2099-01-01\tfixture' \
    >>"$GPR/scripts/fleet-package-versions.tsv"
  _gp_orphan_out="$(_gp_out_lone --check --local)"
  if [[ "$(_gp_run_lone --check --local)" == 2 ]] && grep -q 'fixture-orphan' <<<"$_gp_orphan_out"; then
    pass "gen-porting-matrix: a tool recorded in the TSV that no block renders is 2, naming it"
  else
    fail "gen-porting-matrix: a tool with rows and no block went unreported — its enumeration is back to prose nothing can contradict (#1082)"
  fi

  unset _gp_local_ids _gp_reg_ok _gp_loc_out _gp_pkg_before _gp_lloc_out
  unset _gp_cov_missing _gp_lloc_list
  unset _gp_derive_bad _gp_width_bad _gp_prov_bad _gp_iso_bad _gp_victim
  unset _gp_nofloor_out _gp_orphan_out _fv_id _fv_tool _fv_oid _fv_otool
  unset -f _gp_widths _gp_region

  # An edit OUTSIDE the markers is not drift and survives regeneration.
  _gp_fixture && _gp_run >/dev/null
  printf 'a hand-authored line added after generation\n' >>"$GPR/PORTING-MATRIX.md"
  if [[ "$(_gp_run --check)" == 0 ]]; then
    pass "gen-porting-matrix: an edit OUTSIDE a block is not drift"
  else
    fail "gen-porting-matrix: --check fired on a hand-authored line outside the markers"
  fi
  _gp_run >/dev/null
  if grep -q 'a hand-authored line added after generation' "$GPR/PORTING-MATRIX.md" &&
    grep -q 'hand-authored above the first block' "$GPR/PORTING-MATRIX.md"; then
    pass "gen-porting-matrix: regeneration preserves hand-authored content outside blocks"
  else
    fail "gen-porting-matrix: regeneration ate a hand-authored line"
  fi
  # …including a blank line at the very end of the file: `$(…)` strips trailing newlines,
  # so without the sentinel this read as drift and regeneration deleted it.
  _gp_fixture && _gp_run >/dev/null
  printf '\n' >>"$GPR/PORTING-MATRIX.md"
  _gp_before="$(git hash-object "$GPR/PORTING-MATRIX.md")"
  _gp_run >/dev/null
  if [[ "$(_gp_run --check)" == 0 && "$(git hash-object "$GPR/PORTING-MATRIX.md")" == "$_gp_before" ]]; then
    pass "gen-porting-matrix: a trailing blank line outside the markers is neither drift nor eaten"
  else
    fail "gen-porting-matrix: a trailing blank line at EOF was reported as drift or removed by regeneration"
  fi

  # Markers are the mechanism.
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak '/^<!-- core:porting-matrix:end packages -->$/d' "$GPR/PORTING-MATRIX.md" && rm -f "$GPR/PORTING-MATRIX.md.bak"
  if [[ "$(_gp_run --check)" == 2 ]]; then
    pass "gen-porting-matrix: a deleted end marker is a structural failure (2), not drift"
  else
    fail "gen-porting-matrix: an unterminated block was not reported as 2"
  fi
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak -e '/core:porting-matrix:gen packages/d' -e '/core:porting-matrix:end packages/d' "$GPR/PORTING-MATRIX.md" && rm -f "$GPR/PORTING-MATRIX.md.bak"
  _gp_gone_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 2 ]] && grep -q 'registered block is missing: packages' <<<"$_gp_gone_out"; then
    pass "gen-porting-matrix: a registered block whose region was deleted is caught by name"
  else
    fail "gen-porting-matrix: deleting a block's marker pair went unreported"
  fi
  _gp_fixture && _gp_run >/dev/null
  printf '<!-- core:porting-matrix:end commands -->\n' >>"$GPR/PORTING-MATRIX.md"
  _gp_stray_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 2 ]] && grep -q 'commands has 1 gen marker(s) but 2 end marker(s)' <<<"$_gp_stray_out"; then
    pass "gen-porting-matrix: a stray duplicate end marker is a structural failure (2), named"
  else
    fail "gen-porting-matrix: a duplicated end marker was accepted as prose"
  fi
  _gp_fixture && _gp_run >/dev/null
  printf '<!-- core:porting-matrix:gen nope -->\n<!-- core:porting-matrix:end nope -->\n' >>"$GPR/PORTING-MATRIX.md"
  _gp_unreg_out="$(_gp_out --check)"
  if [[ "$(_gp_run --check)" == 2 ]] && grep -q 'unregistered gen marker: nope' <<<"$_gp_unreg_out"; then
    pass "gen-porting-matrix: an unregistered marker pair is caught by name"
  else
    fail "gen-porting-matrix: an unregistered marker pair was accepted"
  fi
  _gp_fixture && _gp_run >/dev/null
  sed -i.bak -e '/core:porting-matrix:gen /d' -e '/core:porting-matrix:end /d' "$GPR/PORTING-MATRIX.md" && rm -f "$GPR/PORTING-MATRIX.md.bak"
  printf '<!-- core:porting-matrix:gen commands -->\n<!-- core:porting-matrix:gen packages -->\n<!-- core:porting-matrix:end commands -->\n<!-- core:porting-matrix:end packages -->\n' >>"$GPR/PORTING-MATRIX.md"
  _gp_cross_out="$(_gp_out --check)"
  _gp_before="$(git hash-object "$GPR/PORTING-MATRIX.md")"
  if [[ "$(_gp_run --check)" == 2 && "$(_gp_run)" == 2 ]] && grep -q "opens inside the 'commands' region" <<<"$_gp_cross_out" &&
    [[ "$(git hash-object "$GPR/PORTING-MATRIX.md")" == "$_gp_before" ]]; then
    pass "gen-porting-matrix: crossed marker pairs are a structural failure (2) in both modes, and nothing is written"
  else
    fail "gen-porting-matrix: crossed marker pairs were accepted"
  fi
  # …and still 2 with NO siblings: the counts pass on a crossed pair, so only a walk before
  # fleet resolution keeps it out of the environment-skip bucket on a lone checkout.
  _gp_cross_lone_out="$(cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-porting-matrix.sh" --root "$GPR" --fleet "$SANDBOX/nowhere" --check 2>&1)"
  if [[ "$(cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-porting-matrix.sh" --root "$GPR" --fleet "$SANDBOX/nowhere" --check >/dev/null 2>&1; echo $?)" == 2 ]] &&
    grep -q "opens inside the 'commands' region" <<<"$_gp_cross_lone_out"; then
    pass "gen-porting-matrix: crossed marker pairs are 2 even with no siblings — order is walked before coverage"
  else
    fail "gen-porting-matrix: crossed marker pairs on a lone checkout were filed as uncovered (3) instead of structural (2)"
  fi

  # IDEMPOTENCE.
  _gp_fixture && _gp_run >/dev/null
  cp "$GPR/PORTING-MATRIX.md" "$GPR/PORTING-MATRIX.first.md"
  _gp_run >/dev/null
  if core_files_identical "$GPR/PORTING-MATRIX.first.md" "$GPR/PORTING-MATRIX.md"; then
    pass "gen-porting-matrix: generation is idempotent (second run is byte-identical)"
  else
    fail "gen-porting-matrix: a second run changed PORTING-MATRIX.md — --check can never be stably green"
  fi

  rm -rf "$GPR" "$GPF"
  unset GPR GPF _gp_ids _gp_rows _gp_gen_rc _gp_drift_rc _gp_drift_out _gp_before _gp_gone_out _gp_flip_out _gp_tier_out _gp_key_out _gp_miss_out _gp_stray_out _gp_unreg_out _gp_cross_out _gp_list_out _gp_lone_out _gp_split_out _gp_cross_lone_out
fi

# ── desktop-bar parity generation (scripts/gen-desktop-parity.sh) ─────────────
# The Zebar ↔ sketchybar contract is authored once in desktop/PARITY.shared.md and rendered
# between markers into two targets that sit OUTSIDE any vendored core/ — dotfiles-MacBook does
# vendor Core, but sketchybar/PARITY.md is its own OS-layer file; dotfiles-Windows vendors no
# core/ at all. Either way this repo cannot reach them, so the only place the behaviour can be
# pinned hermetically is here: the weekly cross-repo job is the wrong feedback loop for
# "does exit 3 still mean an absent sibling".
#
# The fixture fleet gives dotfiles-Windows a `.git` DIRECTORY and dotfiles-MacBook a `.git`
# FILE on purpose — the presence test is `-e`, so a worktree/submodule checkout (where .git
# is a file) must be accepted exactly like a normal clone.
#
# SRC is always the repository's real desktop/PARITY.shared.md (the script resolves it from
# its own location, and there is no --src override), so these tests exercise the shipped
# source against fixture TARGETS rather than a synthetic pair.
hdr "desktop-bar parity generation (scripts/gen-desktop-parity.sh)"
DPF="$SANDBOX/desktopfleet"
DPW="$DPF/dotfiles-Windows/desktop/PARITY.md"
DPM="$DPF/dotfiles-MacBook/sketchybar/PARITY.md"
_dp_addendum="hand-authored below the block, never generated"

_dp_fixture() { # _dp_fixture [--no-macbook|--macbook-not-a-repo]
  rm -rf "$DPF"
  mkdir -p "$DPF/dotfiles-Windows/desktop" "$DPF/dotfiles-Windows/.git"
  {
    printf '<!-- core:desktop-parity:gen parity -->\n<!-- core:desktop-parity:end parity -->\n'
    printf '\n## Host-specific addenda (Windows) — `deliberate`\n\n%s\n' "$_dp_addendum"
  } >"$DPW"
  case "${1:-}" in
  --no-macbook) return 0 ;;
  --macbook-not-a-repo) # a plain directory that merely SHARES the repo name
    mkdir -p "$DPF/dotfiles-MacBook/sketchybar"
    return 0
    ;;
  esac
  mkdir -p "$DPF/dotfiles-MacBook/sketchybar"
  printf 'gitdir: /nowhere\n' >"$DPF/dotfiles-MacBook/.git" # a worktree's .git is a FILE
  printf '<!-- core:desktop-parity:gen parity -->\n<!-- core:desktop-parity:end parity -->\n' >"$DPM"
}
_dp_run() { (cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-desktop-parity.sh" --root "$DPF" "$@" >/dev/null 2>&1; echo $?); }
_dp_run_root() { local r="$1"; shift; (cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-desktop-parity.sh" --root "$r" "$@" >/dev/null 2>&1; echo $?); }
_dp_out() { (cd "$SANDBOX" && env -u CORE_JSON bash "$HERE/scripts/gen-desktop-parity.sh" --root "$DPF" "$@" 2>&1); }

# POSITIVE — a clean render, and --check green on its own output.
_dp_fixture
if [[ "$(_dp_run)" == 0 ]] && grep -q 'Bar parity contract' "$DPW" && grep -q 'Bar parity contract' "$DPM"; then
  pass "gen-desktop-parity: renders the shared block into both fixture repos"
else
  fail "gen-desktop-parity: bare run did not render both copies: $(_dp_out | head -n 3)"
fi
if [[ "$(_dp_run --check)" == 0 ]]; then
  pass "gen-desktop-parity: --check is 0 on a freshly generated tree"
else
  fail "gen-desktop-parity: --check reported drift on its own output"
fi

# The two rendered blocks must be BYTE-IDENTICAL — that is the entire contract.
_dp_blk() { sed -n '/^<!-- core:desktop-parity:gen parity -->$/,/^<!-- core:desktop-parity:end parity -->$/p' "$1"; }
if [[ "$(_dp_blk "$DPW")" == "$(_dp_blk "$DPM")" ]]; then
  pass "gen-desktop-parity: the block is byte-identical in both repos"
else
  fail "gen-desktop-parity: the two rendered blocks differ — the pair is not actually in sync"
fi

# Hand-authored text OUTSIDE the markers is never touched: it is where a host puts an
# addendum with no counterpart on the other bar (Windows' psmux note).
if grep -qF "$_dp_addendum" "$DPW"; then
  pass "gen-desktop-parity: content outside the markers survives a render"
else
  fail "gen-desktop-parity: the hand-authored addendum was clobbered — deliberate divergences cannot live outside the block"
fi

# NEGATIVE — drift INSIDE a block exits 1, names the file and the fix.
_dp_fixture && _dp_run >/dev/null
sed -i.bak 's/| cpu  *| 0–49/| cpu | 0–99/' "$DPM" && rm -f "$DPM.bak"
_dp_drift_out="$(_dp_out --check)"
if [[ "$(_dp_run --check)" == 1 ]] && grep -q 'sketchybar/PARITY.md' <<<"$_dp_drift_out" && grep -q 'make gen-desktop-parity' <<<"$_dp_drift_out"; then
  pass "gen-desktop-parity: --check exits 1 on a one-sided edit and names the file and the fix"
else
  fail "gen-desktop-parity: a one-sided edit did not red — this is the #693 failure mode"
fi

# Editing OUTSIDE the markers is not drift.
_dp_fixture && _dp_run >/dev/null
printf '\n- another hand-authored Windows-only line.\n' >>"$DPW"
if [[ "$(_dp_run --check)" == 0 ]]; then
  pass "gen-desktop-parity: --check ignores edits outside the markers"
else
  fail "gen-desktop-parity: an edit to the hand-authored region was reported as drift"
fi

# An ABSENT sibling is an environment skip (3), never a green 0 over an un-inspected copy.
# Render FIRST, so the copy that IS present is clean: otherwise its empty markers drift and
# the sticky severity correctly returns 1, which would test the wrong thing.
_dp_fixture --no-macbook && _dp_run >/dev/null
if [[ "$(_dp_run --check)" == 3 ]] && grep -q 'not checked out under' <<<"$(_dp_out --check)"; then
  pass "gen-desktop-parity: an absent sibling exits 3 (environment skip), not 0"
else
  fail "gen-desktop-parity: an absent sibling did not report the uncovered-copy exit 3"
fi
# ...and --strict turns that skip into a real failure, which is what CI relies on.
if [[ "$(_dp_run --check --strict)" == 1 ]]; then
  pass "gen-desktop-parity: --strict makes an absent sibling a failure"
else
  fail "gen-desktop-parity: --strict did not red on an absent sibling — CI would pass over a repo it never read"
fi

# A plain directory that merely SHARES the repo name is NOT a checkout: skip it, do not red
# on the PARITY.md it does not have. This is why the presence test is `-e <dir>/.git`.
_dp_fixture --macbook-not-a-repo && _dp_run >/dev/null
if [[ "$(_dp_run --check)" == 3 ]]; then
  pass "gen-desktop-parity: a same-named directory with no .git is skipped, not a false red"
else
  fail "gen-desktop-parity: a directory without .git was treated as a checkout (rc=$(_dp_run --check))"
fi

# Severity is STICKY: real drift outranks an absent sibling, so a half-checked-out fleet
# still reds instead of reporting the softer environment skip.
_dp_fixture --no-macbook && _dp_run >/dev/null
sed -i.bak 's/Bar parity contract/Bar parity CONTRACT/' "$DPW" && rm -f "$DPW.bak"
if [[ "$(_dp_run --check)" == 1 ]]; then
  pass "gen-desktop-parity: drift (1) outranks an absent sibling (3)"
else
  fail "gen-desktop-parity: drift was masked by the absent-sibling exit code"
fi

# MALFORMED MARKERS in a checked-out repo FAIL rather than skip — an unmarked copy is the
# drift being gated, not an absence. (gen-views.sh skips one; its target list is opt-in.)
#
# THE WORDS ARE THE LIBRARY'S NOW, AND THE SEVERITY IS THIS SCRIPT'S. Since #1129 the
# structural checks are scripts/lib/gen-region.sh's, so these assertions pin what
# region_preflight_file says; but that function returns 2 and this generator still exits 1,
# because audit-core.sh §9i classifies a broken marker as drift rather than as "the gate
# could not run". Both halves matter — an exit code with the wrong message is a gate nobody
# can act on, and the right message under exit 2 is a gate §9i files as an infrastructure
# failure. Assert them together.
_dp_fixture && grep -v 'core:desktop-parity:end' "$DPM" >"$DPM.tmp" && mv "$DPM.tmp" "$DPM"
if [[ "$(_dp_run --check)" == 1 ]] && grep -q 'exactly one' <<<"$(_dp_out --check)"; then
  pass "gen-desktop-parity: a missing end marker fails (1) and says so"
else
  fail "gen-desktop-parity: a copy with no end marker was skipped instead of failing"
fi
# An end BEFORE a gen leaves the trailing `gen` open, which is what the shared preflight
# reports — "unterminated", not the "appears before" this script used to print for itself.
# One grammar, one walker, one vocabulary: the wording is the point, not collateral.
_dp_fixture && printf '<!-- core:desktop-parity:end parity -->\n<!-- core:desktop-parity:gen parity -->\n' >"$DPM"
if [[ "$(_dp_run --check)" == 1 ]] && grep -q 'unterminated' <<<"$(_dp_out --check)"; then
  pass "gen-desktop-parity: markers in the wrong order fail (1) in the walker's own words"
else
  fail "gen-desktop-parity: an end-before-gen marker pair was accepted"
fi

# ── the grammar migration is OVER: the legacy pair is refused (#1129) ─────────
# Core accepted the id-less pre-#1129 pair for exactly as long as it took to rename
# dotfiles-Windows/desktop/PARITY.md and dotfiles-MacBook/sketchybar/PARITY.md — two repos
# that cannot change a string in the same commit as this one. Both now carry
# `core:desktop-parity:gen parity`, so the legacy arm is gone.
#
# THIS IS THE ASSERTION THAT MAKES DELETING IT SAFE, and it has to be in the FAILING
# direction. A legacy marker no longer matches the grammar at all, so it is not a marker —
# it is prose. Without a check, region_build_file would pass such a file through untouched,
# core_files_identical would compare it against itself and --check would report green over a
# copy it no longer covers: coverage loss reading as health. The preflight is what turns
# that into "registered block is missing", and this pins it.
_dp_fixture && printf '<!-- desktop-parity:gen -->\n<!-- desktop-parity:end -->\n' >"$DPW"
_dp_legacy_out="$(_dp_out --check)"
if [[ "$(_dp_run --check)" == 1 ]] && grep -q 'registered block is missing' <<<"$_dp_legacy_out"; then
  pass "gen-desktop-parity: a copy still on the pre-#1129 id-less pair is refused, not skipped"
else
  fail "gen-desktop-parity: a legacy marker pair read as green — the gate covers nothing in that file"
fi
unset _dp_legacy_out

# A marker whose id nothing renders is the reverse direction, and it is the one the old
# id-less grammar could not even express: two blocks in one file were unrepresentable, so a
# second one is new surface. An unrendered block is coverage loss that reads as health.
_dp_fixture
{
  printf '<!-- core:desktop-parity:gen parity -->\n<!-- core:desktop-parity:end parity -->\n'
  printf '<!-- core:desktop-parity:gen extra -->\n<!-- core:desktop-parity:end extra -->\n'
} >"$DPW"
if [[ "$(_dp_run --check)" == 1 ]] && grep -q 'unregistered gen marker: extra' <<<"$(_dp_out --check)"; then
  pass "gen-desktop-parity: a marker id the generator does not render is refused"
else
  fail "gen-desktop-parity: an unregistered block id was accepted — it would never be rendered"
fi

# IDEMPOTENCE — a second render must be byte-identical, or --check can never be stably green.
_dp_fixture && _dp_run >/dev/null
cp "$DPW" "$DPF/win.first.md"
_dp_run >/dev/null
if core_files_identical "$DPF/win.first.md" "$DPW"; then
  pass "gen-desktop-parity: generation is idempotent (second run is byte-identical)"
else
  fail "gen-desktop-parity: a second run changed the file — --check can never be stably green"
fi

# THE CI STEP MUST RUN THE READ-ONLY MODE. Without --check the generator writes into the
# throwaway clones and exits 0 — a gate that can never fail, which is precisely the
# "reported green having checked nothing" shape this change exists to remove. The flag was
# in fact missing on first review, so it is pinned here rather than trusted.
if grep -qE '^[[:space:]]*\./scripts/gen-desktop-parity\.sh .*--check' "$HERE/.github/workflows/parity-check.yml"; then
  pass "gen-desktop-parity: parity-check.yml invokes the generator with --check"
else
  fail "gen-desktop-parity: parity-check.yml runs the generator WITHOUT --check — the weekly gate would rewrite the clones and always pass"
fi

# THE VERDICT MUST NOT DEPEND ON DIFFUTILS. `cmp`/`diff` ship in diffutils, which is not
# guaranteed present — a Tumbleweed box in this fleet had neither — and a missing binary
# exits non-zero, which is indistinguishable from "the files differ". That is how a
# lockfile that never moved was reported as drift (#572). Shadow both with always-failing
# stubs: identical files must still verify as identical.
_dp_shim="$SANDBOX/nodiffutils"
mkdir -p "$_dp_shim"
for _b in diff cmp; do printf '#!/bin/sh\nexit 127\n' >"$_dp_shim/$_b"; chmod +x "$_dp_shim/$_b"; done
_dp_fixture && _dp_run >/dev/null
_dp_nodiff_rc="$( (cd "$SANDBOX" && PATH="$_dp_shim:$PATH" env -u CORE_JSON bash "$HERE/scripts/gen-desktop-parity.sh" --root "$DPF" --check >/dev/null 2>&1; echo $?) )"
if [[ "$_dp_nodiff_rc" == 0 ]]; then
  pass "gen-desktop-parity: --check verdict survives a host with no working diff/cmp"
else
  fail "gen-desktop-parity: a broken diff/cmp turned matching files into drift (rc=$_dp_nodiff_rc) — the verdict must use core_files_identical"
fi

# A WRITE THAT CANNOT HAPPEN MUST NOT REPORT SUCCESS. Nothing here runs under `set -e`, so
# an unchecked render or install prints "rewritten" and exits 0 over a stale file.
# Skipped as root, where the mode bits below do not bite.
if [[ "${EUID:-$(id -u)}" != 0 ]]; then
  _dp_fixture
  chmod a-w "$DPF/dotfiles-Windows/desktop"
  _dp_ro_rc="$(_dp_run)"
  _dp_ro_out="$(_dp_out)"
  chmod u+w "$DPF/dotfiles-Windows/desktop"
  if [[ "$_dp_ro_rc" == 1 ]] && ! grep -q 'rewritten' <<<"$_dp_ro_out"; then
    pass "gen-desktop-parity: an unwritable target fails instead of claiming it was rewritten"
  else
    fail "gen-desktop-parity: a write that could not happen was reported as success (rc=$_dp_ro_rc)"
  fi
  unset _dp_ro_rc _dp_ro_out
else
  skip "gen-desktop-parity: unwritable-target check (running as root)"
fi

# No temp may be left behind — a stray file in someone's clone is litter the gate itself
# would then read. TMPDIR is pointed INTO the fixture and EVERY name a run can produce is
# searched, because there are two temps in two places: the render's, always under
# ${TMPDIR:-/tmp}/gen-desktop-parity.XXXXXX, and region_install's sibling of the target,
# PARITY.md.XXXXXX, which only write mode creates. (Before #1129 the render temp itself was
# the sibling, named PARITY.md.gen.XXXXXX; that glob stays so this cannot silently stop
# covering a generator that moves back.) The first version of this assertion scanned only
# $DPF for the write-mode name while exercising --check, so it could not see the file it
# claimed to guard — deleting every `rm -f "$tmp"` in the generator left it green. A cleanup
# test that cannot fail is the same defect as the gate this fragment exists to pin.
_dp_fixture && _dp_run >/dev/null
sed -i.bak 's/Bar parity contract/Bar parity CONTRACT/' "$DPM" && rm -f "$DPM.bak"
(cd "$SANDBOX" && TMPDIR="$DPF" env -u CORE_JSON bash "$HERE/scripts/gen-desktop-parity.sh" --root "$DPF" --check >/dev/null 2>&1)
_dp_litter="$(find "$DPF" \( -name '*.gen.??????' -o -name 'gen-desktop-parity.??????' -o -name 'PARITY.md.??????' \) 2>/dev/null)"
if [[ -z "$_dp_litter" ]]; then
  pass "gen-desktop-parity: leaves no temp file behind, on the drift path or in TMPDIR"
else
  fail "gen-desktop-parity: left a temp file behind: $_dp_litter"
fi
unset _dp_litter

# A REGENERATION MUST NOT CHANGE THE FILE MODE. mktemp creates 0600 and `mv` preserves it,
# so the atomic install would quietly turn a tracked, world-readable PARITY.md into an
# owner-only file on every run. git stores 100644; match it.
_dp_fixture && chmod 0644 "$DPW" "$DPM" && _dp_run >/dev/null
_dp_mode="$(( $(stat -c '%a' "$DPW" 2>/dev/null || stat -f '%Lp' "$DPW" 2>/dev/null) ))"
if [[ "$_dp_mode" == 644 ]]; then
  pass "gen-desktop-parity: a regenerated copy keeps mode 0644"
else
  fail "gen-desktop-parity: regeneration left the target as $_dp_mode — mktemp's 0600 survived the rename"
fi
unset _dp_mode

# An explicitly EMPTY --root is a usage error, not a silent resolve under /dotfiles-*.
if [[ "$(_dp_run_root '' --check)" == 2 ]]; then
  pass "gen-desktop-parity: --root '' is a usage error, not a silent gate over /dotfiles-*"
else
  fail "gen-desktop-parity: --root '' was accepted and resolved targets outside the fleet"
fi

# NO GIT MUST FAIL CLOSED. core_files_identical compares `git hash-object` outputs, so with
# git absent BOTH sides are empty and compare EQUAL — a drifted copy would read as clean and
# --check would pass having compared nothing. The guard must exit 2 instead.
_dp_nogit="$SANDBOX/nogitbin"
mkdir -p "$_dp_nogit"
for _b in bash sh env sed awk grep mktemp mv rm cat cut tr printf chmod stat find sort comm diff dirname basename head tail wc uname id; do
  _p="$(command -v "$_b" 2>/dev/null)" && ln -sf "$_p" "$_dp_nogit/$_b"
done
if [[ -x "$_dp_nogit/bash" ]] && ! PATH="$_dp_nogit" command -v git >/dev/null 2>&1; then
  _dp_fixture && _dp_run >/dev/null
  _dp_nogit_rc="$( (cd "$SANDBOX" && PATH="$_dp_nogit" env -u CORE_JSON "$_dp_nogit/bash" "$HERE/scripts/gen-desktop-parity.sh" --root "$DPF" --check >/dev/null 2>&1; echo $?) )"
  if [[ "$_dp_nogit_rc" == 2 ]]; then
    pass "gen-desktop-parity: with no git the gate fails closed (2) instead of comparing nothing"
  else
    fail "gen-desktop-parity: with no git the gate returned $_dp_nogit_rc — core_files_identical compares two empty hashes and FAILS OPEN"
  fi
  unset _dp_nogit_rc
else
  skip "gen-desktop-parity: no-git guard (could not build a git-free PATH on this box)"
fi

# AN UNREADABLE SOURCE MUST NOT DESTROY THE TARGETS. The renderer is one `cat`, and its
# exit status is the whole guard: unchecked, a source that became unreadable after the -f
# test renders an EMPTY block and the walk still succeeds, so write mode installs that over
# a valid PARITY.md while reporting success. (The awk this replaced had the same hole in a
# subtler form — `getline` returns -1 on a read error, which `> 0` cannot tell from EOF.) Reproduced against a COPY of the script in its own fake repo root (HERE is derived
# from the script's location), so no tracked file is ever chmod-ed. Skipped as root, where
# mode 000 does not bite.
if [[ "${EUID:-$(id -u)}" != 0 ]]; then
  _dp_fake="$SANDBOX/fakecore"
  mkdir -p "$_dp_fake/scripts" "$_dp_fake/desktop"
  cp "$HERE/scripts/gen-desktop-parity.sh" "$_dp_fake/scripts/"
  ln -sf "$HERE/scripts/lib" "$_dp_fake/scripts/lib"
  cp "$HERE/desktop/PARITY.shared.md" "$_dp_fake/desktop/PARITY.shared.md"
  chmod 000 "$_dp_fake/desktop/PARITY.shared.md"
  _dp_fixture && _dp_run >/dev/null # both copies valid and up to date first
  _dp_before="$(cat "$DPW")"
  _dp_unread_rc="$( (cd "$SANDBOX" && env -u CORE_JSON bash "$_dp_fake/scripts/gen-desktop-parity.sh" --root "$DPF" >/dev/null 2>&1; echo $?) )"
  chmod 644 "$_dp_fake/desktop/PARITY.shared.md"
  if [[ "$_dp_unread_rc" != 0 ]] && [[ "$(cat "$DPW")" == "$_dp_before" ]]; then
    pass "gen-desktop-parity: an unreadable source fails and leaves the target untouched"
  else
    fail "gen-desktop-parity: an unreadable source returned $_dp_unread_rc and/or rewrote the target with an empty block"
  fi
  unset _dp_fake _dp_before _dp_unread_rc
else
  skip "gen-desktop-parity: unreadable-source check (running as root)"
fi

rm -rf "$DPF"
unset DPF DPW DPM _dp_addendum _dp_drift_out _dp_shim _dp_nodiff_rc _dp_nogit
