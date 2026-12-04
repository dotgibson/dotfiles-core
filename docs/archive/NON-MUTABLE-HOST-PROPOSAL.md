# Non-mutable host proposal — the fleet on a box it cannot write to

> **Status: SHIPPED — a closed record.** Research 2026-09-14 → 2026-09-15; PROPOSED
> 2026-09-15; the §4.6 runbook landed 2026-09-15 → 2026-09-16. A minor, not a major — and
> measurement is why: R2 found the schema **additive**, so not one repo re-authored its
> declaration. What shipped, in runbook order: `up`, the shell-start nudge, the maint
> runner and `core-doctor` learning the staged host ([#1049][i1049], `v7.6.0`);
> `bootstrap-test.yml`'s `provisioner:` input, the sweep's VM-only skip and the register's
> `real-bootstrap` gate ([#1050][i1050], `v7.7.0`); the **atomic** variant in
> `dotfiles-Fedora` ([dotfiles-Fedora#186][f186]) and the **transactional** variant in
> `dotfiles-openSUSE` ([dotfiles-openSUSE#191][o191]), whose matrix columns rendered in
> `v7.8.0` and `v7.9.0`; and `dotfiles-NixOS`, the **declarative** target and the tenth
> repo, with the home-manager boundary R3 measured ([#1051][i1051], `v7.9.0`). The six
> optional capability keys were already in the tree when this file flipped to PROPOSED.
> Every repo Core vendors into is pinned at `v7.9.0`. **Nothing here is open and nothing is
> awaiting a verdict**: [#1004][i1004] closed with the research phase, [#1052][i1052]
> closed R1's last three cells on 2026-09-16, and [#1053][i1053] — the rollout tracker —
> closes with this status line.
>
> This is the planning document for the roadmap milestone *"the non-mutable host"* — the
> one theme on the roadmap with an external forcing function rather than an internal
> cleanup. `docs/archive/V8-PROPOSAL.md` §10 named it the right **next** major and put it out of scope
> *"because no work has started and the design needs research first."* The research
> happened, and it took the major away: §4 is the proposal it produced, §4.6 the runbook,
> §5 the measurements every line of it cites. It is written in the "Current → Proposed →
> What breaks" voice the v4, v5 and v8 proposals established, and is kept in that tense —
> §2 describes the tree as it was at `v7.4.3`, not as it is. The v8 proposal's lesson
> applied with full force — *"the content did not survive measurement, which is a result"*
> — and while §4 was still a candidate shape, every claim below that was not measured was
> marked as an expectation.
>
> When a claim here drifts from `RELEASE-STRATEGY.md`, `PORTABILITY.md`, `VENDORING.md` or
> `examples/os.capabilities.example`, **those win** — fix this.
>
> **No major came out of it, and none was numbered.** The v8 proposal produced none either,
> so the next one is still `v8.0.0` by count; per the Additive Backlog's standing rule the
> milestone stayed unnumbered and this file never names a version. §5 R2's verdict was
> additive, so the milestone closed without a major — as the last two did.

[i1004]: https://github.com/dotgibson/dotfiles-core/issues/1004
[i1049]: https://github.com/dotgibson/dotfiles-core/issues/1049
[i1050]: https://github.com/dotgibson/dotfiles-core/issues/1050
[i1051]: https://github.com/dotgibson/dotfiles-core/issues/1051
[i1052]: https://github.com/dotgibson/dotfiles-core/issues/1052
[i1053]: https://github.com/dotgibson/dotfiles-core/issues/1053
[f186]: https://github.com/dotgibson/dotfiles-Fedora/issues/186
[o191]: https://github.com/dotgibson/dotfiles-openSUSE/issues/191

## 1. Summary

The fleet's operating model assumes a **mutable host with an imperative package manager**:
`bootstrap.sh` installs packages and writes under `/etc`, `up` runs the archive's upgrade
verb and counts what is pending, `core-doctor` expects tools on `PATH` that a package put
there, and `os.capabilities` — the v5 contract — is a table of *verbs* (`PKG_INSTALL`,
`PKG_UPGRADE`, `PKG_COUNT_PENDING`, …) that every OS repo fills in for its archive.

Three families of desktop target do not have that shape:

| Family | Representatives | How software arrives | How the base updates |
| ------ | --------------- | -------------------- | -------------------- |
| **Atomic (image-based)** | Fedora Silverblue / Kinoite, `bootc` hosts | `rpm-ostree install` *layers* onto the next deployment; Flatpak; toolbox/distrobox; Homebrew-on-Linux | `rpm-ostree upgrade` / `bootc upgrade` stages a new deployment — applied on **reboot** |
| **Transactional (snapshot-based)** | openSUSE Aeon / MicroOS / Kalpa | `transactional-update pkg in` into a new btrfs snapshot; distrobox is the recommended path for CLI tools | `transactional-update dup` into a snapshot — applied on **reboot** |
| **Declarative** | NixOS (and `home-manager` on any host) | packages are *declared* in `configuration.nix` / `home.nix`; `nix profile install` exists but is the anti-pattern | `nixos-rebuild switch` — no reboot, but no imperative install either |

The milestone text says why this is a schema problem and not a ninth row in a dispatch
table: *"os.capabilities assumes a mutable package manager. Atomic and declarative hosts
… make you layer, containerize, or rebuild. That breaks the SCHEMA, not a backend."* The
forcing function is external and dated: *"whether this lands well decides whether the
fleet is still installable on a 2031 desktop"* — Fedora, openSUSE and the desktop-Linux
mainstream are moving their defaults toward image-based delivery, and the fleet's Fedora
and openSUSE repos target the mutable editions of both.

§4 is the proposal, written after §5's research phase measured all three hosts: a
`PROVISIONER` axis and five more optional keys (shipped), `up` and the maint runner
learning the staged host's two questions, the two mutable repos growing an atomic /
transactional variant, and a NixOS repo with the home-manager boundary written down. §5
is the record — six research items, every one measured on a booted guest — and §4 cites
it line by line.

## 2. Current — what Core assumes today, measured

Everything in this section is read off `main` at `v7.4.3` (2026-09-14). It is the
inventory of assumptions the research phase has to test against each target.

### 2.1 The schema and who reads it

`os.capabilities` (`examples/os.capabilities.example`, validated by
`scripts/check-capabilities.sh`) has **eight required keys** and eleven optional ones:

- **Required:** `PKG_REFRESH`, `PKG_UPGRADE`, `PKG_INSTALL`, `PKG_REMOVE`, `PKG_SEARCH`,
  `PKG_OWNS`, `PKG_COUNT_PENDING`, `SCHEDULER` (+ `SCHEDULER_UNIT_DIR`, required for
  `systemd`/`launchd`).
- **Optional, and their absence is a statement:** `PKG_ASSUME_YES` (absent → never
  auto-confirm), `PKG_UPGRADE_PARTIAL` (absent → `up -i` refuses), `MAINT_UNATTENDED_UPGRADE`
  (absent → refuse), `PKG_UPGRADE_PRE`, `PKG_CLEANUP`, `PKG_COUNT_REFRESH`,
  `PKG_COUNT_EXIT_TRUSTED`, `PKG_PENDING_MATCH` / `_FIELD` / `_FS`, `TOOLS_OPTIN`.

The readers, by key (`grep _core_cap` across `zsh/` and `maint/`):

| Reader | Keys it reads | What it does with them |
| ------ | ------------- | ---------------------- |
| `zsh/60-update.zsh` (`up`) | `PKG_UPGRADE`, `PKG_UPGRADE_PRE`, `PKG_CLEANUP`, `PKG_ASSUME_YES`, `PKG_UPGRADE_PARTIAL`, `PKG_COUNT_PENDING`, `PKG_COUNT_REFRESH`, `PKG_COUNT_EXIT_TRUSTED`, `PKG_PENDING_*` | runs the upgrade; counts and lists pending updates for the once-a-day nudge |
| `zsh/55-maint.zsh` | `SCHEDULER`, `SCHEDULER_UNIT_DIR` | installs/offers the maint timer (systemd user unit, launchd agent, cron line, or the manual verb for `none`) |
| `zsh/02-capabilities.zsh` | `PKG_INSTALL`, `TOOLS_OPTIN` | `core-doctor`'s install hints; which missing tools are opt-in rather than gaps |
| `maint/dotfiles-maint.sh` (bash) | `PKG_COUNT_PENDING`, `PKG_COUNT_EXIT_TRUSTED`, `MAINT_UNATTENDED_UPGRADE`, `PKG_UPGRADE` | the unattended runner: counts pending, upgrades only when the declaration allows |

Every required verb is an **imperative** that acts on the running system and returns when
the change is live. That is the assumption an atomic host breaks: `rpm-ostree install`
returns with the change *staged*, and nothing is different until reboot.

### 2.2 What the fleet declares

The seven Unix repos, `PKG_INSTALL` | `PKG_UPGRADE` | `SCHEDULER` (read from each
repo's `os/*.capabilities`):

| Repo | `PKG_INSTALL` | `PKG_UPGRADE` | `SCHEDULER` |
| ---- | ------------- | ------------- | ----------- |
| Fedora | `sudo dnf install -y` | `sudo dnf upgrade --refresh` | `systemd` |
| Arch | `sudo pacman -S --noconfirm` | `sudo pacman -Syu` | `systemd` |
| Debian | `sudo apt-get install -y` | `sudo apt-get full-upgrade` | `systemd` |
| openSUSE | `sudo zypper in` | `sudo zypper dup` | `systemd` |
| Alpine | `doas apk add` | `doas apk upgrade` | `cron` |
| Gentoo | `sudo emerge` | `sudo emerge -auvDN @world` | `cron` |
| MacBook | `brew install` | `brew upgrade` | `launchd` |

Two of the three target families map onto **existing repos' distributions** — Silverblue
is Fedora, Aeon is openSUSE — which is the first shape question (§5 R4): a *variant* of an
existing repo, or a new one.

### 2.3 What bootstrap assumes it can write

The driver (`lib/bootstrap-lib.sh :: blib_main`, `docs/archive/V8-PROPOSAL.md` §4.2) and the hooks the
eight repos define assume:

- **An escalator exists and package installs are synchronous.** `blib_resolve_su` finds
  `sudo`/`doas`, `blib_sudo_keepalive_start` keeps it warm through a long
  `bootstrap_provision`, and every repo's provision body is `<escalator> <PKG_INSTALL>
  <list>` followed by tools that expect the packages to be present *now* (the Go builds,
  the cargo fallbacks, `core-doctor`).
- **`/etc` is writable.** `blib_set_login_shell` appends to `/etc/shells` and runs `chsh`;
  `blib_install_system_file` writes system files under the escalator (`tee`, with a
  backup); Arch and Alpine write `/etc/wsl.conf`; Alpine appends to
  `/etc/apk/repositories` and installs a signing key under `/etc/apk/keys`.
- **`$HOME` is the only place links go.** Every `blib_link` destination is under `$HOME`
  or `$XDG_CONFIG_HOME`; `--links-only` needs no escalator at all. This is the part that
  is expected to *survive* every target unchanged — and is the first thing §5 R1 measures.
- **Tools land on `PATH` by package.** `core-doctor`'s `HAVE_*` probes and the shell's
  `00-tools.zsh` detection read `PATH`; user-local bindirs (`~/.local/bin`, `~/.cargo/bin`,
  GOBIN) are prefixed by the shell layer and, since #748, by the bootstrap prelude. A host
  where CLI tools live in a toolbox, a Flatpak sandbox, or `/run/current-system/sw/bin`
  changes what "installed" means to the doctor.

### 2.4 The gates that would see a new target

- `scripts/check-capabilities.sh` and audit `§9c` — validate every `os/*.capabilities`
  against **one** schema; a new required key fails all nine declarations until they
  re-author, which is the "breaking because the schema versions" argument.
- `scripts/gen-porting-matrix.sh` — renders `PORTING-MATRIX.md`'s package-manager table
  *from* the fleet's declarations; a new axis is a new column.
- `.github/workflows/bootstrap-test.yml` — the reusable links-only + stubbed-provision
  legs run in a container image each repo names (`archlinux:latest`, `alpine:3.24`, …);
  an image-based target has a container image (`quay.io/fedora/fedora-bootc`) but its
  package verb needs the `rpm-ostree` daemon, which a container does not run; MicroOS's
  `transactional-update` needs btrfs snapshots, which a container cannot do at all.
- audit `§5f`/`§5h` and the vocabulary register — a new repo must be born on the driver
  and the `make` vocabulary; `scripts/new-os-repo.sh` now writes both (#999).

## 3. What each target is expected to break — pre-research

**Everything in this section is an expectation to be verified in §5 R1, not a finding.**
It is written down first so the research has hypotheses to confirm or refute.

| Assumption (§2) | Silverblue / bootc | Aeon / MicroOS | NixOS |
| --------------- | ------------------ | -------------- | ----- |
| `PKG_INSTALL` is synchronous | **Breaks.** `rpm-ostree install` layers into the *next* deployment; live-apply exists (`--apply-live`) but is partial. Homebrew/toolbox installs are synchronous but not "the package manager" | **Breaks.** `transactional-update pkg in` lands in a snapshot; nothing is live until reboot | **Breaks the model.** The verb is "edit the declaration and rebuild"; `nix profile install` is imperative but is not how a NixOS box is meant to be managed |
| `PKG_UPGRADE` returns with the box updated | **Breaks.** `rpm-ostree upgrade` / `bootc upgrade` stage; reboot applies | **Breaks.** `transactional-update dup` stages; reboot applies | **Holds** for `nixos-rebuild switch` (activates live); `home-manager switch` likewise |
| `PKG_COUNT_PENDING` lists packages | **Different question.** "Is a newer image staged/available?" (`rpm-ostree upgrade --check`, `bootc upgrade --check`) — the answer is one deployment, not N packages | **Different question.** `transactional-update --dry-run dup`? (to verify) | **Different question.** A flake input behind its lock, or a channel behind |
| `PKG_UPGRADE_PARTIAL` (`up -i`) | **Absent by construction** — atomic means whole-image; the schema already models "absent = refuses" | Same | Same |
| `/etc` writable: `chsh`, `/etc/shells`, `blib_install_system_file`, `wsl.conf` | **Mostly holds.** `/etc` is a writable 3-way merge on ostree; `chsh` works. Expect to verify `/etc/shells` and the merge on upgrade | **Holds with a caveat.** `/etc` is an overlay; writes made outside a transaction may be lost on the next snapshot rollback (to verify) | **Breaks.** `/etc` is generated; the login shell is `users.users.<name>.shell`; a hand edit does not survive a rebuild |
| Escalator + keepalive | **Holds** (`sudo` present) | **Holds** (`sudo`) | **Holds** (`sudo`), but there is nothing to escalate *for* if provisioning is declarative |
| Tools on `PATH` by package | **Partially breaks.** Layered RPMs land in `/usr/bin`; toolbox/distrobox tools are not on the host `PATH` (distrobox can export); Homebrew is under `/home/linuxbrew` | **Partially breaks**, same shape; distrobox is the documented answer | **Holds** for declared packages (`/run/current-system/sw/bin`, `~/.nix-profile/bin` are on `PATH`) |
| `SCHEDULER=systemd`, user units | **Holds** | **Holds** | **Holds** — but the *declarative* way is `systemd.user.services` in the config, and a hand-installed unit under `~/.config/systemd/user` still works |
| `--links-only` bootstrap (all of `$HOME`) | **Expected to hold unchanged** | **Expected to hold unchanged** | **Expected to hold unchanged** — unless `home-manager` owns the same files (§5 R3) |
| `bootstrap-test.yml` container legs | **Partially.** links-only and stubbed provision run in `fedora-bootc`; the real verb needs a VM | **links-only only** in a container; the verb needs a VM with btrfs | **links-only** in `nixos/nix`; a real host needs `nixos-rebuild build-vm` |

The row that matters most is the first: **the schema's verbs are imperative and
synchronous, and on two of three targets the truth is "staged, reboot to apply."** That
is a *semantic* break, not a spelling one — which is what makes it a schema question.

## 4. Proposed — the non-mutable host, as a minor

**The verdict, in one sentence:** the fleet reaches Silverblue / bootc and Aeon / MicroOS
by giving `dotfiles-Fedora` and `dotfiles-openSUSE` a second capability declaration and a
staging branch in their own `bootstrap.sh`, reaches NixOS with a tenth repo, and asks
Core for **six optional keys, three consumer changes and one CI input** — no required key
changes meaning, no declaration re-authors, no `bootstrap-lib` change, no major. Every
line of this section is a measured finding from §5, cited by research item.

### 4.1 The schema (R2, R5 — shipped)

Six optional keys shipped; **four** are in `scripts/check-capabilities.sh` and
`examples/os.capabilities.example` today, and all four are read by the §4.2 consumers as
of #1049. The `PKG_PENDING_EXIT_*` row below was retired unread in
[#1128](https://github.com/dotgibson/dotfiles-core/issues/1128) — it is kept here because
§5 cites it by name six times, and a table that never introduces the key would leave those
findings dangling:

| key | meaning | measured on |
| --- | --- | --- |
| `PROVISIONER=atomic\|transactional\|declarative` | absent = mutable; what a consumer branches on | all three |
| `PKG_APPLY` | the verb that makes a staged change live — a reboot on both staged hosts | bootc, MicroOS |
| `PKG_PENDING_EXIT_SOME` / `_NONE` *(retired unread, #1128)* | a count verb that answers by exit status | bootc (`rpm-ostree upgrade --check --unchanged-exit-77`: 77 nothing newer, 0 an update, from a registry, 0.1 s) |
| `PKG_APPLY_PENDING` (+ `_EXIT`) | the STAGED question: is a change waiting for `PKG_APPLY`? | bootc (`rpm-ostree status --pending-exit-77`: 0 idle / 77 queued, user-runnable, 0.1 s); MicroOS (`test -e /run/reboot-needed`) |

Two relaxations: `PKG_COUNT_PENDING` may be absent under `PROVISIONER=declarative` (no
truthful unprivileged verb) and whenever `PKG_APPLY_PENDING` is declared (on an atomic
host the AVAILABLE verb is root-only — *"AutomaticUpdateTrigger not allowed for user"* —
so the maint runner's unattended staging asks it and the nudge reports the staged state).
The three declarations as they would ship are `scripts/research/nonmutable/{bootc,microos,
nixos}.capabilities`, validated. Nothing about the eight required verbs changes on any host.

### 4.2 The consumers (R5)

Each is a branch on a key that is absent on the nine mutable repos, so they see nothing:

1. **`zsh/60-update.zsh`** — `_pkgup_notice` prints **"󰚰 update staged — reboot to apply"**
   when `PKG_APPLY_PENDING` says staged, and skips the count line; `_pkgup_mgr` accepts a
   declaration with no manager on PATH when `PROVISIONER` is set (NixOS today: *"none of
   brew/pacman/dnf/zypper/apt/apk/emerge is on PATH"*); `up` prints `staged — reboot to
   apply: <PKG_APPLY>` after a staged `PKG_UPGRADE`, and `up -n` with no count verb says
   the host stages. Measured today: the atomic declaration turns ten `rpm-ostree status`
   lines into *"10 updates available — run 'up' to apply"*.
2. **`maint/dotfiles-maint.sh`** — `MAINT_UNATTENDED_UPGRADE` under `atomic` means *stage
   only*: `rpm-ostree upgrade` runs as today, then the log says `staged — reboot to apply
   (never run by this runner)`, and the count cache carries the `PKG_APPLY_PENDING`
   verdict as a third line. Under `transactional` the key is absent by design (MicroOS
   ships its own timer and rollback); under `declarative` `nixos-rebuild switch --upgrade`
   activates and the runner treats it as mutable.
3. **`core-doctor`** — a missing tool with `PKG_APPLY_PENDING` staged reads "layered —
   reboot to use"; on `declarative` the hint says "add it to `home.packages` /
   `environment.systemPackages`".

**The "reboot to apply" line** is one sentence in three places, `PKG_APPLY`'s value
printed and never run: the bootstrap's closing hint (*"N package(s) layered into the next
deployment — reboot to apply (`sudo systemctl reboot`), then re-run ./bootstrap.sh
once"*), `up`'s closing line, and the shell-start nudge. The only thing that runs it is
the operator.

### 4.3 The repos (R3, R4)

**`dotfiles-Fedora` and `dotfiles-openSUSE` grow a variant** — the shape
`dotfiles-openSUSE` already uses for Leap, measured end to end on booted guests:

- a **host marker**, not an ID: `/run/ostree-booted` (fedora-bootc:42 reports `ID=fedora`
  and no `VARIANT_ID`); `transactional-update` on PATH beside a read-only `/usr` (MicroOS
  reports `ID=opensuse-microos`, `ID_LIKE` carrying `opensuse-tumbleweed`, so both of the
  repo's existing probes pass). `BOOTSTRAP_PROVISIONER=atomic|transactional` forces the
  marker for CI (R6).
- a **second declaration** (`os/fedora.atomic.capabilities`, `os/opensuse.microos.capabilities`)
  relinked by `bootstrap_wire_pre_loader`, and a flavour-pair test per repo on the model
  of openSUSE's `test/check-flavors.sh`.
- a **staging branch in the provision hook**: `rpm-ostree install --idempotent` over the
  names `dnf repoquery` resolves and `rpm -q` does not already answer (a base-provided
  name refuses the whole layer, even under `--idempotent`); one `transactional-update -n
  --continue pkg in` over the names `zypper se` finds (without `--continue` each call
  restarts from the *booted* snapshot and silently discards the pending one); COPR, the
  carapace RPM and 1Password through the same verbs; `rpm --import` cannot lock a
  read-only rpmdb, so the key goes to `/etc/pki/rpm-gpg` with `gpgkey=file://` on Fedora
  and through `transactional-update run` on openSUSE.

  Two rules the patches learned the hard way, both worth carrying into the repo PRs
  ([#1090](https://github.com/dotgibson/dotfiles-core/issues/1090)). **A per-tool "it is
  staged" hint must ask about that tool**, not about the run's tally: `zypper_install`
  drops names `zypper se` cannot find, so keying yazi's hint on a global counter announced
  it as staged whenever any of the other ~40 packages were — and skipped the advice that
  says what to do instead. The openSUSE patch records the staged names and tests
  membership. **And a repo file is downloaded to a temp path, then installed**, never
  curled straight into `/etc/yum.repos.d`: measured against curl 8.18.0, a 404 writes
  nothing, but a connection dropped mid-body exits 18 and leaves the partial bytes behind
  — and dnf parses every file in that directory, so one broken fragment fails **every
  later dnf call** with *Error in configuration file*. R6 measured that downstream cost
  from the other end (run 34938554648). The old form also ended `|| true`, which swallowed
  the reason twice.
- a **closing line** that says "reboot to apply, then re-run once", because the cargo/go
  tools behind `command -v cargo` guards are skipped on the first run by guards the repos
  already have and picked up on the re-run.

The cost: **118 code lines + an 18-line declaration delta** (Fedora), **65 + 10**
(openSUSE) — both under the brief's ~150 bar — plus the flavour test, one registry line
in `gen-porting-matrix.sh` (`Atomic=os/fedora.atomic.capabilities`, the Leap idiom), and a
one-line alias fix (`dnfi` is wrong on the atomic edition). The patches, with their base
commits, are `scripts/research/nonmutable/r4/dotfiles-{Fedora,openSUSE}.patch`; a repo PR
starts from them. No `install/` list and no `os/*.zsh` layer forks: the atomic edition's
packages *are* Fedora's packages.

**`dotfiles-NixOS` is a new repo**, scaffolded by `new-os-repo.sh` (measured clean on a
NixOS 25.05 guest, R1) with the boundary R3 measured written down: `configuration.nix` /
`home.nix` own packages, the login-shell declaration (`users.users.<name>.shell`,
`programs.zsh.enable`), tpm and PATH; **the driver owns every link and the zsh entry**, and
`home.nix` declares no files and no `programs.zsh`. That line is not a preference: the
driver relinks everything home-manager links, silently; home-manager tolerates the
driver's links (it compares content) but refuses to activate over the driver's
`$ZDOTDIR/.zshrc`, and `-b` cannot back up a foreign symlink. `blib_set_login_shell`
prints the declaration there instead of running `chsh`; that arm is the new repo's first
PR, not a lib change. `scripts/os-repos.txt` grows by **one**.

### 4.4 CI (R6)

Containers hold lint, links-only with its assertions, the stubbed provision and
`packages_check` (bootc: `dnf -q provides`, 38 of 38; MicroOS: Tumbleweed's archive, the
caller's verb unchanged). The stubbed provision walks the **mutable** branch in a
container — there is no `/run/ostree-booted` and `/usr` is writable — so:

- **`bootstrap-test.yml`** gains a `provisioner:` input (`atomic` | `transactional`;
  empty = mutable) that exports `BOOTSTRAP_PROVISIONER` into the provision-stub job, adds
  `rpm-ostree bootc transactional-update snapper btrfs` to its shim list, makes the `rpm`
  shim answer `-q` with **1** (it answers 0 today, and the layer filter then skips every
  name), and runs that job in its own container: the forced run writes the COPR repo file
  through the `curl` shim and every later `dnf` in that container fails.
- **`fleet-bootstrap-matrix.py`** skips a leg whose caller declares `provisioner:` (the
  unstubbed weekly sweep would test the wrong branch) and names it as VM-only;
  **`fleet-coverage.sh`** learns the `real-bootstrap` gate so a variant repo can declare
  `real-bootstrap none the staging verb needs a booted host; scripts/research's VM harness
  covers it on demand` — *not covered*, with the reason, never green off the wrong branch.
- The VM harness (`research-nonmutable-vm.yml`: a bootc disk, a MicroOS cloud image, a
  NixOS `build-vm`, 60–150 minutes a leg) stays a research tool, run on demand.

### 4.5 What breaks

**For the nine mutable repos: nothing.** Every existing declaration validates unchanged
(`§9c`); every consumer change branches on an absent key; the schema does not version;
no re-author. What changes visibly:

- `PORTING-MATRIX.md`'s generated table gains the atomic and transactional columns from
  the two variant declarations (one registry line each) and, once `dotfiles-NixOS`
  exists, its column; `/os-package-availability` does the footnotes.
- `new-os-repo.sh` stamps `PROVISIONER` and `PKG_APPLY` into its capability stub as
  commented examples, and its starter `bootstrap_provision` hook shows the staging shape.
- `bootstrap-test.yml`'s new input and the register's new gate are additive; a caller
  that declares neither is unchanged.
- The two variant repos exit their bootstrap **twice** on a fresh atomic or transactional
  box (stage, reboot, re-run), and the second run builds the cargo tools — the measured
  cost that filled a 20 GB research disk. `README`s say so.

Risks the research measured and the runbook carries: `bootc upgrade` refuses a host with
a layered package (the atomic declaration's `PKG_UPGRADE` is `rpm-ostree upgrade`, and
stays so); a `nix flake metadata` fetch costs 140 s (no flake-lock check in the nudge);
the atuin installer exited 1 on both staged guests, unpatched runs included (an upstream
question, tracked separately).

### 4.6 The runbook

Order matters only where the ledger meets the siblings: Core's consumer and CI changes
ship first, as minors, because a variant repo's `provisioner:` caller needs the input to
exist on `@v7`.

1. **Core — consumers** (§4.2): `60-update.zsh`, `maint/dotfiles-maint.sh`, `core-doctor`,
   with the R5 shim replay as the unit test (the fragments are pure shell over stdout and
   exit status). One PR, one minor. — **[#1049][i1049], shipped `v7.6.0`.**
2. **Core — CI** (§4.4): `bootstrap-test.yml`'s `provisioner:` input and its own
   container, `fleet-bootstrap-matrix.py`, `fleet-coverage.sh`'s `real-bootstrap` gate,
   `new-os-repo.sh`'s stamps. One PR; the reusable workflow rides `@v7`. —
   **[#1050][i1050], shipped `v7.7.0`.**
3. **`dotfiles-Fedora`** — the atomic variant from `r4/dotfiles-Fedora.patch`: the
   declaration with the R5 keys, the hooks, `test/check-flavors.sh`, `dnfi` fixed,
   `bootstrap.yml` gaining `provisioner: atomic` on a `fedora-bootc:42` leg beside the
   `fedora:latest` one, `.github/core-gates.txt` declaring `real-bootstrap none …`. Then
   Core's `gen-porting-matrix.sh` registry line and a regenerated `PORTING-MATRIX.md`. —
   **[dotfiles-Fedora#186][f186]; the matrix column shipped in Core `v7.9.0` (#1068).**
4. **`dotfiles-openSUSE`** — the same from `r4/dotfiles-openSUSE.patch`, on a Tumbleweed
   leg with `provisioner: transactional`; `check-flavors.sh` grows from a pair to a
   triple. — **[dotfiles-openSUSE#191][o191]; the matrix column shipped in Core `v7.8.0`
   (#1062).**
5. **`dotfiles-NixOS`** — `new-os-repo.sh`, the R2 declaration, a `nix/` directory with
   `configuration.nix` fragments and a `home.nix` that declares no files, the
   `blib_set_login_shell` arm, `bootstrap.yml` on `nixos/nix` with links-only and a
   stubbed provision; then `scripts/os-repos.txt` +1 and the first `make sync`. —
   **[#1051][i1051], shipped `v7.9.0` (#1064).**
6. **A Core release** after each of 1–2 (the siblings pin `@v7`, so the reusable input
   must be tagged before a caller uses it), and one after 5 (the fan-out audits the new
   repo). — **`v7.6.0`, `v7.7.0` and `v7.9.0`; each fanned out, and every repo Core
   vendors into is pinned at `v7.9.0`.**

Each step is an issue filed from this document; [#1004][i1004] closed when this section
landed, and [#1053][i1053] — the tracker those issues hung off — closed when the last of
them did, on 2026-09-16.

### 4.7 The open questions, answered

1. *Does the escalator model survive `declarative`?* Yes, as Offense's shape:
   `BOOTSTRAP_SU=lazy`, a provision hook that never escalates because packages are
   declared, and `chsh` replaced by the printed declaration (R1: `chsh` takes under
   `mutableUsers` and is the wrong tool anyway).
2. *Is "reboot to apply" a bootstrap concern or an `up` concern?* Both, and the maint
   runner's — the same sentence in three places (§4.2). The second bootstrap phase is
   "just re-run" (R4, measured): the guards the repos already have skip and then pick up.
3. *Homebrew-on-Linux as the atomic CLI answer?* Not measured, and no longer needed: the
   atomic edition's packages are Fedora's packages, layered, and every one of them
   resolved. Homebrew stays MacBook's row.
4. *Which Fedora?* The research ran on `fedora-bootc:42`, whose marker and verbs are
   Silverblue's and Kinoite's; the variant detects the marker, not the spin, so the
   package list is the one Fedora question it always was.

## 5. The research phase

Six research items, each with a deliverable, measured on real hosts, before any code
changes to Core. Timebox: **three weeks of calendar time**, revisited if a host cannot be
stood up. Findings are recorded **in this file** under each item, the way `docs/archive/V8-PROPOSAL.md`
§6 carried its outcomes inline.

### R1 — Stand up the three hosts and run the fleet against them, unchanged

- **Hosts:** Fedora Silverblue **42** or a `bootc` image (`quay.io/fedora/fedora-bootc:42`
  as a VM, not a container — the verb needs the daemon); openSUSE **Aeon** (or MicroOS
  with a desktop) as a VM with btrfs; NixOS **25.05** via `nixos-rebuild build-vm` from a
  minimal configuration. Disposable, scripted, reproducible — the recipe goes in
  `scripts/research/` beside `verify-atuin-guard.sh`, so it can be re-run.
- **Runs, per host:** `dotfiles-Fedora` (on Silverblue), `dotfiles-openSUSE` (on Aeon),
  and a scaffolded `dotfiles-NixOS` from `new-os-repo.sh` (on NixOS) — first `--links-only`,
  then `--dry-run`, then a real run — recording every step that fails, warns, or lies
  (exits 0 having done nothing).
- **Deliverable:** §3's table with every cell replaced by a measurement, and the list of
  lib functions that need a `PROVISIONER` arm. Expected headline: links hold everywhere;
  provisioning and the login shell break exactly where §3 says.

### R2 — Additive or breaking?

- Prototype `PROVISIONER` as an **optional** key on a branch; fill in a full declaration
  for each host honestly, using only existing keys plus the optional ones §4 sketches.
- **The test:** does any *required* key end up with a value that is a lie on any host? If
  `PKG_INSTALL` must be filled with something that does not install (NixOS), or
  `PKG_COUNT_PENDING` with something that counts the wrong thing without a hint the
  consumer reads, the schema versions. If every required key can be filled truthfully and
  only consumers change, it is additive.
- **Deliverable:** a one-paragraph verdict with the three declarations attached, and —
  if breaking — the schema diff and the count of keys each of the nine repos re-authors.

### R3 — The Nix answer, on the record

The milestone asks for it explicitly: *"home-manager already does declarative per-host
layering natively, and this repo's habit is to document its rejections."*

- Build a `home.nix` that reproduces what `blib_link_core` + the Fedora layer wire, on
  NixOS and on one mutable host (Fedora) — measure how much of Core it can *own* (links,
  packages, the zsh entry) and what it cannot (the numbered-fragment loader, the
  capability contract, `core-doctor`, the tmux/nvim trees as symlinks into a vendored
  `core/`).
- Three possible answers, each acceptable if measured: **adopt** (home-manager becomes
  the declarative provisioner and the fleet's link step on every host), **coexist**
  (home-manager owns packages on NixOS; the driver owns links everywhere; the NixOS repo
  ships both), **reject** (with the measured reason). The expected answer is coexist;
  the point is to have the reason written down.
- **Deliverable:** the paragraph, plus the `home.nix` kept under `scripts/research/`.

### R4 — Repo shape: variant or new repo?

- Silverblue is Fedora (`ID=fedora`, `VARIANT_ID=silverblue`); Aeon is openSUSE
  (`ID=opensuse-aeon`? — to verify). The existing repos' OS guards match `ID`; the
  package lists and `os/*.zsh` layers are 90% right on the atomic edition.
- Options: (a) the existing repo grows a variant — `os/fedora.capabilities` +
  `os/fedora-silverblue.capabilities`, chosen by `VARIANT_ID`, and `bootstrap_guard`
  learns the pair; (b) a new repo per target, scaffolded by `new-os-repo.sh`, vendoring
  Core like the other nine. Measure: how many lines differ between a working Silverblue
  declaration + provision hook and Fedora's today. Under ~150 → variant; above → repo.
  NixOS is a new repo either way.
- **Deliverable:** the diff counts and the recommendation. This also decides whether
  `scripts/os-repos.txt` grows by one or by three, which sets the fan-out cost.

### R5 — `up` and the maint runner on a staged host

- What does the once-a-day nudge say on a host with a staged deployment? What does
  `MAINT_UNATTENDED_UPGRADE` mean when the upgrade needs a reboot the runner must not
  perform? Measure `rpm-ostree upgrade --check`, `bootc upgrade --check`,
  `transactional-update --dry-run`, and a flake-lock check for exit codes, output shape,
  and cost — the same fields `PKG_COUNT_*` and `PKG_PENDING_*` already model.
- **Deliverable:** the declarations for the three, and the list of consumer changes in
  `60-update.zsh` and `maint/dotfiles-maint.sh` — with the "reboot to apply" line
  designed, since it is the one user-visible change on every atomic box.

### R6 — What CI can hold

- Which of the reusable legs run where: `bootstrap-test.yml`'s links-only and
  stubbed-provision in `fedora-bootc` and `nixos/nix` containers (expected: yes);
  `packages_check` against `rpm-ostree` without the daemon (expected: no — fall back to
  `dnf --installroot`-style resolution or `rpm -q --whatprovides` against the image);
  anything at all for MicroOS in a container (expected: links-only only).
- **Deliverable:** the CI matrix a new target repo is born with, and the gap list — what
  only a VM can test, and therefore what the register must mark *not covered* rather
  than green.

### R1 findings — rung one, containers (2026-09-14, run 34811939804)

The harness ran on `main` at v7.4.3 (dotfiles-Fedora at v7.4.3; the NixOS repo scaffolded
by `new-os-repo.sh` with this Core seeded). Reports: the `r1-*` artifacts of that run.
**Everything below is a container, not a booted host** — what a container can and cannot
say is itself the first finding.

**bootc (`quay.io/fedora/fedora-bootc:42`, dotfiles-Fedora unchanged).**

- *What the image is.* `ID=fedora`, `VERSION_ID=42`, **no `VARIANT_ID`** in the bootc base
  image (Silverblue's is set by its own image build — R1's VM leg checks). `rpm-ostree`,
  `bootc`, `dnf`, `toolbox` present; `flatpak`, `distrobox`, `brew` absent. `/usr`, `/etc`,
  `/var` all writable (a container; the read-only `/usr` is a property of the *deployed*
  host). `sudo`, `chsh`, `getent`, `zsh` present; `/etc/shells` already lists zsh.
- *The verbs.* `bootc status` **works in a container** (exit 0, reports the image) —
  `bootc upgrade --check` refuses: *"Detected container; this command requires a booted
  host system"* (exit 1). Every `rpm-ostree` verb refuses: *"This system was not booted via
  libostree"* (exit 1). `dnf5 5.2.18` works. **So the update verbs cannot be measured in a
  container at all** — R5 is VM-only, as expected; `bootc status` is the one read-only probe
  a container can answer and is how a provisioner could detect "bootc image" at build time.
- *The driver, unchanged.* `--help`, `--links-only` (34 links, the managed `~/.zshrc`), and
  `--dry-run` (38-package plan, wrote nothing) all exit 0. The **real run exits 0** and
  installs the whole list through `dnf` — which is the image-build path, exactly the case
  §3 said a container would show; it says nothing about a deployed Silverblue.
- *Two things worth recording anyway.* (1) `--links-only` **changed root's login shell**
  (`chsh` ran, "Shell changed"): with `BLIB_SU=` set and `chsh` present the driver's login-
  shell step is not gated on `--links-only`, only on the escalator — on a NixOS host that
  step would fight the declaration; on any host it is a system write inside a "links only"
  run. Worth a `BOOTSTRAP_LOGIN_SHELL` re-read for the atomic/declarative arm (§4(3)).
  (2) Fedora 42's repos installed **`neovim` 0.11.5** and **`tree-sitter-cli` 0.25.10** —
  both *below* the fleet's floors (≥ 0.12.0, ≥ 0.26.1; `PORTING-MATRIX.md` ³³ and ⁵). A
  side finding for the matrix, not for this proposal, filed separately as #1010 — and
  **answered against the wrong release**. Fedora 42 went EOL on 2026-05-13 and the quay tag
  has been frozen since; it is not one of `dotfiles-Fedora`'s lanes, which that repo's
  `packages.yml` declares as F43/F44 blocking and F45/rawhide advisory. Re-measured
  2026-09-16, the shortfall is real on **F43** (`neovim` 0.11.6, `tree-sitter-cli`
  0.25.10) and absent on F44/F45/rawhide (0.12.5, 0.26.11); footnote ³³ now carries the
  lanes and dotfiles-Fedora#192 the remedy. **The transferable lesson is about this
  harness, not about Fedora:** an image pinned for a *host-shape* question was read for
  *package-version* answers about a release nobody runs. R1–R6's verb findings stand as
  measured on `:42` — that is what the reports say and they should keep saying it — but
  their package versions are not evidence about the fleet. Both research workflows now
  pin `:44`, a blocking lane, so the next run's side findings are about a release
  somebody is on.

**NixOS (`nixos/nix:latest`, a scaffolded `dotfiles-NixOS`).**

- *What the image is.* **No `/etc/os-release`**, no `sudo`/`doas`/`chsh`/`getent`/`zsh`, no
  `/etc/shells`, no `/run/current-system` — this is a mutable container carrying `nix`
  2.35.2 and `nix-env`, not NixOS. The prep's `nix-env -iA nixpkgs.zsh …` did not land a
  `zsh` (the image's channel layout differs; to fix in the harness), so the tool-detection
  half is unmeasured here. **Nothing about NixOS-the-host is learned from this image**; the
  leg proves only the scaffold and the driver on a bare box.
- *The driver, unchanged.* The `new-os-repo.sh` starter (driver form, #999) works
  end-to-end on it: `--help`, `--links-only` (28 links, the managed `~/.zshrc`, the guard
  installed), `--dry-run` (wrote nothing), real run — all exit 0, and with
  `BOOTSTRAP_LOGIN_SHELL=0` **no login-shell step ran** (the `chsh`-less host was never
  asked). This is the shape the NixOS repo would start from; the declaration and the
  provisioner arm are what it lacks.

**MicroOS / Aeon.** **There is no MicroOS container image.** `registry.opensuse.org`
serves `opensuse/tumbleweed`, `opensuse/leap` and the BCI set; every plausible
`opensuse/microos*` / `opensuse/aeon` name is HTTP 404 (measured). That is a finding in
itself — MicroOS *is* the booted-host transaction, and the project ships it as a disk
image only. The leg re-ran as **Tumbleweed with the `transactional-update` package**
(run 34816013743), a labelled stand-in: `transactional-update` 6.1.3 is present and
`snapper list` fails at once (*"org.freedesktop.DBus.Error.FileNotFound"* — no snapper
daemon, no btrfs, nothing to transact); `findmnt` is absent from the base image; no
`sudo`/`doas` in the image but `chsh`, `getent`, `zsh` present. `dotfiles-openSUSE` at
v7.4.4 held its guard (`ID="opensuse-tumbleweed"`, `ID_LIKE="opensuse suse"`),
`--links-only` (34 links) and `--dry-run` (wrote nothing) exit 0; the real run **exits 2**
— openSUSE's declared exit-on-any-miss (`BOOTSTRAP_FAIL_EXIT=2`) after optional installs
that a container cannot complete, which is the contract working, not a target finding.
The qcow2 VM is the only real MicroOS measurement.

**What rung one settles.** (1) `--links-only` and `--dry-run` hold unchanged on both
images — the `$HOME`-only half of the fleet survives, as §3 expected. (2) The update verbs
are unmeasurable without a booted host, on both families that have them; R5 moves entirely
to the VM legs. (3) One driver behaviour to reconsider regardless of target: the
login-shell step runs inside `--links-only`. (4) The scaffold is ready to become
`dotfiles-NixOS` the day the declaration exists.

**Rung two (next):** the VM legs — a bootc disk built from the same image
(`bootc-image-builder` → qcow2 → QEMU/KVM on `ubuntu-latest`), the Aeon/MicroOS qcow2
from `download.opensuse.org`, and `nixos-rebuild build-vm` — each running the same script
over ssh, each answering §3's first three rows for real.

### R1 findings — rung two, booted hosts (2026-09-14, run 34819015395)

Three VMs on `ubuntu-latest`'s KVM (`research-nonmutable-vm.yml`): a **bootc** disk built
from `fedora-bootc:42` with `bootc-image-builder`, the **MicroOS** OpenStack-Cloud qcow2
with a cloud-init seed, and a **NixOS 25.05** guest from `nixos-rebuild build-vm`. Same
script, over ssh. These are the measurements §3 asked for.

**MicroOS (`ID="opensuse-microos"`, `ID_LIKE="suse opensuse opensuse-tumbleweed microos
sl-micro"`; `/` is btrfs **ro**, snapshot subvolume; `/usr` not writable, `/etc` `/var`
`/home` `/root` writable).**

- **The transactional round trip, measured.** `transactional-update -n pkg install git zsh
  …`: opened snapshot 2 from 1, ran `zypper -R <snapshot> install` inside it, closed it —
  *"New default snapshot is #2 … Please reboot your machine to activate the changes"* —
  **21 s wall**, exit 0. Before the reboot `command -v git zsh` found nothing; after it,
  both. §3 row 1 (**`PKG_INSTALL` is synchronous: breaks**) is measured, and the shape of
  the two-phase bootstrap §4(3) sketched is exactly this.
- **The declared verb is refused outright.** `dotfiles-openSUSE` unchanged, guard passed
  (`opensuse` is in `ID`), `--links-only` (34 links) and `--dry-run` exit 0 — and the
  **real run exits 2**: every `zypper in` answers *"Transactional system detected: A
  transactional-wrapper command is not installed. Please use transactional-update to
  modify or update the system"* (rc 5), the per-package fallback records each as a miss,
  and openSUSE's exit-on-any-miss contract fires. So `PKG_INSTALL=sudo zypper in` **is a
  lie on this host today**, and the honest value is `transactional-update -n pkg in`. The
  upstream installers that write under `$HOME` (starship's `curl | sh`) succeeded — after
  the run, `zsh git starship` were on `PATH`. **`chsh` works** (login shell → zsh) and
  `/etc/shells` is writable — the `/etc` overlay holds for this; whether it survives the
  next `transactional-update dup` is R1's remaining MicroOS question.
- `snapper list` works on the host (it could not in a container); `transactional-update`
  6.1.3; `sudo` present.

**bootc (Fedora 42 bootc, `ID=fedora`, no `VARIANT_ID`; as the user: `/usr` `/etc` `/var`
`/home` `/opt` all NOT writable, only `/var/home/<user>`; as root: `/etc` `/var` `/home`
writable, `/usr` `/opt` not).**

- **The update verbs, from a user session.** `rpm-ostree status` and `rpm-ostree status
  --pending-exit-77` answer as the user (exit 0, *"State: idle"*, nothing pending);
  `rpm-ostree upgrade --check` needs authorisation (*"AutomaticUpdateTrigger not allowed
  for user"*); `bootc status` and `bootc upgrade --check` **require root**. As root
  `bootc status` answers; `upgrade --check` fails because this disk's origin is the local
  image it was built from (*"pinging container registry localhost"*) — a registry-backed
  Silverblue image is needed for that one (`bootc switch quay.io/fedora/fedora-bootc:42`
  first; next iteration). So the count verb for `up` is **`rpm-ostree status
  --pending-exit-77`** (user-runnable, exit 77 = pending) with `rpm-ostree upgrade --check`
  behind `sudo` for the "is there one" question — both already modelled by
  `PKG_COUNT_PENDING` + the `PKG_PENDING_EXIT_NONE` gap §5's documentation findings named.
- **The driver, as the user.** `--links-only`: 34 links, and **`chsh` ran and succeeded
  without sudo** (*"Changing shell for research. Shell changed."*) — the setuid `chsh`
  edits `/etc/passwd` on a host where the user cannot write `/etc`. `--dry-run` wrote
  nothing. The **real run exited 1 at the sudo keepalive**: *"sudo: a terminal is required
  to read the password … sudo authentication failed — cannot provision packages"* — a
  harness fact (the layered `sudoers.d` drop-in did not take on the deployed host; the
  next iteration grants it after boot), but also a real one: the driver's keepalive has no
  askpass path, so a non-interactive run on any host with a passworded sudo stops there.
- **The driver, as root.** The real run **exits 1 inside `dnf`** after resolving the full
  38-package transaction — the report's 6 KB cap cut the refusal itself (fixed: head and
  tail are kept now); rung-two iteration 2 records the exact message. Root's login shell
  moved to zsh; `/etc/shells` gained the entry.

**NixOS 25.05 (`ID=nixos`, `VARIANT_ID=""`; everything "writable" to root — `/etc` is a
real directory of generated links, rebuilt on `switch`; `sudo`, `chsh`, `getent`, `zsh`
under `/run/wrappers` and `/run/current-system/sw/bin`; `/etc/shells` lists zsh because
`programs.zsh.enable` was declared).**

- **The scaffolded `dotfiles-NixOS` runs clean end to end** on a real NixOS: `--help`,
  `--links-only` (28 links), `--dry-run` (wrote nothing), real run — all exit 0, nothing
  provisioned (no hook), login shell left alone (`BOOTSTRAP_LOGIN_SHELL=0`). This is the
  starting point for the NixOS repo; what it lacks is the declaration and the arm.
- `nix` 2.28.5, `nixos-rebuild` present, `home-manager` absent (not declared). The
  `chsh`-then-rebuild question (does `mutableUsers` keep a hand-set shell across `switch`?)
  is the next iteration's probe; so is `nix profile install --dry-run`, the imperative verb
  the declaration would otherwise name.

**What rung two settles.** (1) On MicroOS the schema's `PKG_INSTALL` is a *refusal*, not a
slow path: the required verb cannot be filled truthfully with zypper → **R2 leans
breaking-or-conditional** for that family unless `transactional-update -n pkg in` plus a
reboot verb is accepted as the honest value (it fits the existing key; the *reboot* is
what the schema lacks). (2) On bootc the user-runnable verbs exist and the read-only tree
bites the provisioner, not the wiring. (3) `--links-only` is clean on all three booted
hosts — the driver's `$HOME` half needs no arm. (4) `chsh` is the one system write that
worked everywhere it was tried, as a user, without an escalator.

### R1 findings — rung two, iteration 3 (2026-09-14, run 34820719480): the refusals, verbatim

- **bootc, as root: `dnf` resolves everything and refuses at the last step.** The
  unchanged `dotfiles-Fedora` run refreshed metadata, added RPM Fusion, resolved the full
  list — *"Transaction Summary: Installing: 317 packages … 394 MiB"* — and then:
  **`Error: this bootc system is configured to be read-only. For more information, run
  bootc --help.`** Exit 1, after several minutes of work. So `PKG_INSTALL=sudo dnf install
  -y` on Silverblue/bootc is not a slow path and not a partial one: it is a refusal that
  arrives *after* the resolution, which is the worst shape for a bootstrap (the run spends
  the cost and gets nothing). The same fact as MicroOS's *"Transactional system
  detected"*, one distribution over — and the second required verb that cannot be filled
  truthfully.
- **bootc, as the user: the layering verb is gated by polkit.** `rpm-ostree install
  --dry-run tmux` → *"rpmostreed OS operation PkgChange not allowed for user"*; likewise
  `upgrade --check` (*AutomaticUpdateTrigger*). `rpm-ostree status` and `status
  --pending-exit-77` remain user-runnable. So an atomic declaration's install and upgrade
  verbs need the escalator like everyone else's, while its *count* verb does not — the
  same split the mutable repos have. (As root, `rpm-ostree install --dry-run` checked out
  the tree and then **exited 134** — an abort, on a disk whose origin is a local image;
  re-check against a registry-backed image before reading anything into it.)
- **bootc, the user pass, again stopped at the keepalive** (*"sudo: a terminal is required
  to read the password"*) — the post-boot `sudoers.d` grant did not change the outcome in
  a fresh session. Iteration 4 records `sudo -l` and pre-warms the ticket in the same
  session; until then the user-with-sudo measurement on bootc is missing, and the driver
  fact stands: **the keepalive has no non-interactive path** (no `SUDO_ASKPASS`, no `-A`),
  so any unattended run on a passworded-sudo host stops at provisioning. Worth a driver
  change regardless of this proposal.
- **NixOS: `chsh` takes.** `chsh -s $(command -v zsh)` as root → `getent passwd` reads
  `/run/current-system/sw/bin/zsh`; `users.mutableUsers` (default true) let it through.
  Whether the next `nixos-rebuild switch` keeps or reverts it is still unmeasured (a
  `build-vm` guest carries no `/etc/nixos/configuration.nix`, so `nixos-rebuild dry-build`
  exits 1 there — harness, not target). `nix profile install` has no `--dry-run`. The
  scaffold's core guard installed once the shipped tree was `chown`ed (git's "dubious
  ownership" had read as "not a git working tree").
- **MicroOS: the closing report is the contract working.** 40 packages *"not available;
  check with: zypper se --provides …"* — every one a *"Transactional system detected"*
  refusal recorded as a miss — plus atuin's installer failing, carapace's RPM install
  refused the same way, op's key import failing; then *"the rest of the box is wired and
  usable … exiting non-zero (this repo exits 2 whenever an optional install did not
  complete)"*. Starship's `curl | sh` landed in `$HOME`. The `zypper lu` / `zypper in
  --dry-run` probes came back exit 105 — **zypper's "exit on signal": the harness piped
  them into `head -1`** and they died of SIGPIPE, so those two cells are unmeasured;
  iteration 4's probes capture to a file first. (`dnf --assumeno`'s 141 in the user pass
  is the same artifact.)

**§3, measured.** The table §3 guessed, with the cells rung two answered:

| Assumption | Silverblue / bootc | MicroOS | NixOS |
| --- | --- | --- | --- |
| `PKG_INSTALL` is synchronous | **Refused** — `dnf` resolves 317 pkgs, then *"configured to be read-only"* (root); `rpm-ostree install` needs polkit (user) | **Refused** — *"Transactional system detected"*, rc 5, every package; `transactional-update pkg in` = 21 s + reboot | Not a verb — the starter provisions nothing; `nix profile install` exists (no dry-run) |
| `PKG_UPGRADE` returns with the box updated | unmeasured (`upgrade --check` needs a registry-backed origin) | measured in the prep: staged, reboot to apply | unmeasured (`switch` needs a config the VM lacks) |
| `PKG_COUNT_PENDING` lists packages | `rpm-ostree status --pending-exit-77` user-runnable, exit 0/77 (a deployment, not N packages) | `zypper lu` — unmeasured (SIGPIPE artifact) | unmeasured |
| `/etc` writable: `chsh`, `/etc/shells`, system files | user: `/etc` **not** writable, `chsh` **works** (setuid); root: `/etc` `/var` writable, `/usr` not | root: `/etc` writable (overlay), `chsh` works, `/usr` not — but a write made while a snapshot is staged is **discarded on reboot** if the snapshot touched the same file (measured, run 35130669056) | root: everything writable, `chsh` takes; the login shell is **REVERTED** by the next activation for a user the configuration DECLARES, and kept for an imperative one (measured, run 35133704599) |
| Escalator + keepalive | `sudo` present; **keepalive needs a TTY or askpass** | `sudo` present | `sudo` under `/run/wrappers` |
| Tools on `PATH` by package | layered → `/usr/bin` after reboot (unmeasured); `$HOME` installers land | `$HOME` installers land (starship); packages after reboot | declared → `/run/current-system/sw/bin` (855 entries) |
| `--links-only` holds unchanged | **yes** (34 links, user and root) | **yes** (34) | **yes** (28) |
| Guard accepts the host | `ID=fedora` → yes (no `VARIANT_ID` on the bootc base) | `opensuse` in `ID` → yes | n/a (new repo) |

**R2 lean, after rung two.** Two of three families **refuse** the required `PKG_INSTALL`
verb outright, and the honest replacements (`rpm-ostree install`, `transactional-update
-n pkg in`) both *stage* — the schema has no word for "and then reboot". Filling
`PKG_INSTALL` with the staging verb is truthful only if a `PKG_APPLY` (or the driver's
two-phase run) exists to say what happens next. That is one new optional key plus a
consumer change, **not** a change to a required key's meaning — so the additive path is
still open, and R2's prototype declarations are the next thing to write.

**Still open in R1:** `bootc upgrade --check` against a registry-backed image (`bootc
switch quay.io/fedora/fedora-bootc:42` in the guest first); `chsh` across
`nixos-rebuild switch`; `/etc` edits across `transactional-update dup`; the two zypper
cells; the bootc user-with-sudo pass.

### R2 findings — the prototype declarations (2026-09-14)

Written, validated and kept under `scripts/research/nonmutable/` (`bootc.capabilities`,
`microos.capabilities`, `nixos.capabilities`, and a README with the reasoning). The
validator, `scripts/check-capabilities.sh`, gained the four **optional** prototype keys
they need — `PROVISIONER`, `PKG_APPLY`, `PKG_PENDING_EXIT_SOME`, `PKG_PENDING_EXIT_NONE`
— read by no consumer yet, and one conditional rule: `PKG_COUNT_PENDING` may be absent
when `PROVISIONER=declarative`. The shipped example and every fleet declaration validate
unchanged.

**Verdict: additive.** The R2 test was whether a required key ends up a lie on any host:

- `PKG_INSTALL` / `PKG_UPGRADE` — the mutable verbs are refusals on both atomic and
  transactional hosts (R1, measured), but the honest verbs (`rpm-ostree install
  --idempotent`, `transactional-update -n pkg in`, `rpm-ostree upgrade`,
  `transactional-update dup`) fit the existing keys exactly. What they lack is the next
  step, which **`PKG_APPLY`** (a reboot) supplies. No required key changes meaning.
- `PKG_COUNT_PENDING` — on bootc the truthful user-runnable answer is an **exit status**
  (`rpm-ostree status --pending-exit-77`), which `PKG_PENDING_EXIT_SOME=77` describes;
  on NixOS there is no truthful unprivileged verb, so the key is **absent** and the
  validator allows that for `declarative` — `up` already reads an absent count as the
  silent `-1` sentinel. A validator rule, not a re-author.
- Everything else filled in on all three (`nix-env -i`/`-e`, `nix-locate`, `zypper se`,
  `rpm -qf`, `SCHEDULER=systemd` with a user unit directory — the last measured).

So: four optional keys, one conditional relaxation, consumer changes that branch on them,
and **no schema version, no coordinated re-author of the nine**. The major this proposal
was written to plan does not come from the schema. What the atomic and transactional
families *do* need from Core is behavioural: `up` printing `PKG_APPLY` after a staged
upgrade and counting by exit status; `core-doctor`'s hint saying "layered — reboot to
use"; the driver's provision hook running and then saying the same (the two-phase run of
§4(3)); the maint runner never running `PKG_APPLY`. R4's head start is measured too: the
atomic and transactional prototypes touch **12 and 7 keys** of their mutable siblings'
declarations (18 and 10 changed lines, comment-stripped) — small enough for the variant
shape, and R4 still diffs the bootstrap hooks before deciding.

**Still "to verify" inside the files:** `dnf search` on a booted bootc host;
`rpm-ostree upgrade --check` against a registry-backed image; `zypper -q list-updates` on
the MicroOS guest; `chsh` across `nixos-rebuild switch`.

> All but the last are now measured — `zypper -q list-updates` in iteration 4,
> `rpm-ostree upgrade --check` in R5, `dnf search` in run 35130669056. The declarations
> carry the measured values. The NixOS `chsh` cell closed on 2026-09-16 (run 35133704599):
> it reverts for a declared user, and is kept for an imperative one.

### R1 findings — rung two, iteration 4 (2026-09-14, run 34852611338): the tainted cells, and the keepalive explained

- **The keepalive, explained — a driver defect (#1018).** With the harness recording
  `sudo -l` this time: the user holds `(ALL) NOPASSWD: ALL` (the layered drop-in *had*
  taken) beside Fedora's stock `(ALL) ALL`, and `sudo -n true` succeeds. The driver's
  prime is **`sudo -v`**, and sudoers' default **`verifypw=all`** requires *every*
  matching rule to be NOPASSWD before `-v` goes unprompted — so it prompted, there was no
  TTY, and the run ended *"sudo authentication failed"* on a host where every command
  was passwordless. Not a target finding: any Fedora box with a NOPASSWD drop-in beside
  the stock wheel rule behaves the same. Filed as #1018 (prime with `sudo -n true` when
  there is no TTY; honour `SUDO_ASKPASS`; say which of the three failures it was).
- **bootc, root:** `rpm-ostree install --dry-run tmux` → **exit 0** (iteration 3's 134
  was the harness's own SIGPIPE, not the tool); `dnf install --assumeno tmux` → exit 1
  after resolving (the read-only refusal, as in the full run). `upgrade --check` still
  needs a registry-backed origin.
- **MicroOS:** `zypper --non-interactive lu` → **exit 0** on the guest, so the prototype's
  `PKG_COUNT_PENDING=zypper -q list-updates` is measured, not assumed; `zypper in
  --dry-run zsh` also exits 0 — the transactional refusal fires at commit, not at
  resolution, which is one more reason the count verb may stay zypper's.
- **NixOS:** `nix build nixpkgs#hello --dry-run` → exit 0 (it fetched the unstable channel
  to do it); `chsh` took; the shipped scaffold's core guard installed.

**What R1 still owes**, now four cells: `dnf search` on a booted bootc host; `bootc
upgrade --check` against a registry-backed image; `chsh` across `nixos-rebuild switch`;
`/etc` edits across `transactional-update dup`. None changes R2's verdict; each is a
value inside a prototype marked "to verify".

> Since resolved. The registry-backed `bootc upgrade --check` closed in R5 (run
> 34912321933). `dnf search` and the `/etc` edit closed on 2026-09-16 (run 35130669056),
> and `chsh` across a NixOS activation on run 35133704599 — see "R1 findings — the
> remaining cells" below. **All four are now measured**; #1052 is closed.

### R3 findings — the Nix answer, measured (2026-09-14, runs 34861743072 and 34866897223)

The `home.nix` is kept at `scripts/research/nonmutable/home.nix`, the probe beside it as
`scripts/research/nonmutable-home-manager.sh`, and the two legs that apply them in
`research-nonmutable-vm.yml` (a NixOS 25.05 guest, home-manager as the NixOS module for
root, over the starter-scaffolded `dotfiles-NixOS`) and `research-nonmutable.yml` (Fedora
42, single-user nix, standalone home-manager release-25.05 as an unprivileged user, over
`dotfiles-Fedora`). The module tries to own everything the driver wires — every Core zsh
fragment, the OS layer, nvim, tmux, starship, gitconfig, lazygit, atuin, jj, tealdeer, tpm,
the packages, PATH and the zsh entry — as **out-of-store symlinks into the vendored
`core/`**, so the fleet's provenance model is untouched and only *ownership of the link* is
contested. The probe inventories the home, runs the repo's own `bootstrap.sh --links-only`
over home-manager's result, switches again where it can (standalone), and reads who owns
each path after each step. It took four dispatches (#1021, #1023, #1024, #1025: no
`tmuxPlugins.tpm` in nixpkgs 25.05, a quoting bug, a bind-mount owner, and the standalone
`home-manager` CLI vanishing after its own first switch unless the module carries
`programs.home-manager.enable` — that last one is a finding in its own right).

**What home-manager owned, on both hosts: all of it, on the first activation.** Every
inventoried path became a link into `…-home-manager-files/` — a *store hop*:
`mkOutOfStoreSymlink` puts a symlink in the store that points at the checkout, and
home-manager links the home path at that store symlink, so each "out-of-store" link is two
hops (`~/.config/zsh/00-tools.zsh → /nix/store/…-home-manager-files/.config/zsh/00-tools.zsh
→ ~/dotfiles/core/zsh/00-tools.zsh`). The entry it wrote is `$ZDOTDIR/.zshrc` with the
same v4 loader line the driver writes, plus `~/.zshenv` pointing `ZDOTDIR` at it; a
pre-existing `~/.zshrc` (Fedora's `/etc/skel`) it left alone. Packages: 619 links in the
user environment on Fedora, the whole `install/packages.txt` set from one nixpkgs pin. The
mise seed (`home.activation`) fired on Fedora and **not on NixOS**: there the activation
ran at system activation and the checkout it copies from arrived afterwards — a
declarative host orders *configuration first, repo later*, the driver *checkout first, then
link*, and an activation script cannot wait for a clone.

**What the driver did over it (`--links-only`, exit 0 on both).** NixOS: `28 linked · 2
seeded · 0 backed up · 25 relinked · 0 skipped`; Fedora: `34 linked · 2 seeded · 0 backed
up · 28 relinked`. Every home-manager link was **relinked** — the first hop points into
the store, not at the checkout, so `blib_link` sees a symlink with the wrong target and
replaces it, silently and without a backup (a differing symlink is a relink, not a foreign
file). It wrote `~/.zshrc` (backing up Fedora's skeleton one — a backup the tally did not
count, #1026), relinked `$ZDOTDIR/.zshrc` at it, seeded `local.gitconfig` and (NixOS)
`mise/config.toml`, and left two things of home-manager's alone: `tmux/plugins/tpm`, which
`--links-only` never touches, and on Fedora `~/.zshenv`, which that repo does not wire.
The shell booted afterwards on both (`core-doctor` defined), through home-manager's
`.zshenv` and the driver's loader — the two entries compose by accident, because both
resolve to the same v4 line.

**What the second switch did (Fedora, standalone, `-b hm-backup2`): nothing — it
refused.** Exit 1 at `checkLinkTargets`, before a single link was touched. For 27 of the
28 paths the driver had relinked, home-manager printed *"is in the way of … will be
skipped since they are the same"*: its collision check compares **content** (`cmp -s`),
and a direct link into the checkout has the same bytes as its own two-hop one, so it would
have left the driver's links alone for good — in the way, tolerated, never re-owned. The
one it could not tolerate was `$ZDOTDIR/.zshrc`: the driver's is a symlink at `~/.zshrc`
(the v4 loader), home-manager's is its own `initContent` file, different bytes — and `-b`
did not help, because home-manager backs up only a *regular* foreign file, never a foreign
symlink (`[[ ! -L "$targetPath" && -n "$HOME_MANAGER_BACKUP_EXT" ]]`,
`modules/files/check-link-targets.sh`, release-25.05). A home the driver has linked is
therefore one home-manager can no longer activate at all until that link is removed or
`home.file.<entry>.force` is set — and the driver's next run would relink it. That is the
deadlock, and it is over exactly one file: the entry.

**Verdict: coexist, with a hard line — and the line is the entry.** The two tools are not
symmetric: the driver overwrites everything of home-manager's silently; home-manager
tolerates everything of the driver's except the one file whose bytes differ, and on that
one it stops the whole activation. So a home cannot have two link owners, but the fight is
not over the fragments — it is over `$ZDOTDIR/.zshrc`, which means `programs.zsh` must be
off in any `home.nix` a fleet repo ships. *Adopt* is rejected on that measurement, and on
three things home-manager has no hook for: the login shell (`users.users.<name>.shell` on
NixOS, `chsh` elsewhere), the `core/` pre-commit guard (a hook in a checkout, not a home
file), and the ordering above (its activation cannot seed from a checkout that does not
exist yet). *Reject* is wrong too: what home-manager did better was real — the package list
is a pinned nixpkgs set instead of `PKG_INSTALL` over a text file, tpm is a rev-locked
fetch instead of a bootstrap-time clone, PATH entries are declared, and on a mutable host
it is a per-user package manager that needs no escalation at all. So the NixOS repo, when
it exists, ships both with the boundary written down: **`configuration.nix` / `home.nix`
own packages, the login-shell declaration, tpm and PATH; the driver owns every link and the
zsh entry, and `home.nix` declares none of them — no `home.file`, no `xdg.configFile`, no
`programs.zsh`.** The `--links-only` run measured here is that shape's steady state, and
home-manager's own collision check is what keeps it stable. This is R2's
`PROVISIONER=declarative` made concrete: `PKG_INSTALL` / `PKG_REMOVE` stay `nix-env` for
the imperative case, and `core-doctor`'s hint on a home-manager box says "add it to
`home.packages`". The eight mutable hosts take nothing from it: without home-manager the
driver's link step is the only owner, as today.

### R4 findings — repo shape: variant (2026-09-14, runs 34893435585 and 34895922848)

The brief's measure was a line count: how much differs between a *working* Silverblue
declaration + provision hook and Fedora's today, with ~150 as the line between "the
existing repo grows a variant" and "a new repo per target". The declaration half was
measured in R2 (18 and 10 changed lines). The bootstrap half is now two real patches,
kept under `scripts/research/nonmutable/r4/` with their base commits, applied and run on
the booted guests by `scripts/research/nonmutable-variant.sh` through the VM legs'
`r4=true` input: apply, validate the declaration, dry-run, the real run, a reboot, the
re-run.

**The counts.** `dotfiles-Fedora`: **118 code lines** changed in `bootstrap.sh` (155 with
comments) plus the **18-line** declaration delta; `dotfiles-openSUSE`: **65 + 10**. Both
under the bar after two iterations, and neither is a rewrite — every hunk is a branch on
one flag. What a variant needs, on the evidence of writing and running it:

- **a host marker, not an ID.** fedora-bootc:42 reports `ID=fedora` and *no*
  `VARIANT_ID` (measured), so the Fedora guard passes unchanged and `VARIANT_ID` cannot
  be the test; `/run/ostree-booted` is. MicroOS reports `ID=opensuse-microos` with
  `ID_LIKE` carrying `opensuse` and `opensuse-tumbleweed` (measured), so the openSUSE
  guard *and* its Tumbleweed probe both pass; the marker there is `transactional-update`
  on PATH beside a read-only `/usr`. (Aeon's `ID` is still unmeasured; the marker makes
  it moot.)
- **a second declaration, relinked by `bootstrap_wire_pre_loader`** — the idiom
  `dotfiles-openSUSE` already uses to select Leap's. A declaration is data and cannot
  probe; the hook can. Measured on both guests: the shell reads the variant file
  (`PROVISIONER=atomic` / `transactional`), across the reboot and the re-run. Nothing in
  Core learns a new file name; `gen-porting-matrix.sh`'s registry already takes a
  labelled list of declarations per repo (that is how Leap renders today).
- **a staging path in the provision hook**: `rpm-ostree install --idempotent` over the
  names `dnf repoquery` resolves and `rpm -q` does not already answer; one
  `transactional-update -n --continue pkg in` over the names `zypper se` finds. COPR, the
  carapace RPM and 1Password go through the same verbs.
- **a closing line**: "N layered — reboot to apply, then re-run once", because the
  cargo/go tools behind `command -v cargo` guards are skipped on the first run by the
  guards the repos already have, and picked up on the re-run.

**Did it work? Yes — and the first dispatch measured three things the hunks had wrong,
each a fact about the host rather than about the shape:**

- **bootc**: `rpm-ostree install --idempotent` refuses a name the base image already
  provides (*"curl is already provided by curl-8.11.1-8.fc42 … Use --allow-inactive"*),
  and that one name failed the whole 38-package layer; `--idempotent` forgives packages
  already *layered*, not base ones. lazygit (via the COPR repo file) and the carapace RPM
  did layer: `rpm-ostree status --pending-exit-77` went from 0 to **77** after the run,
  the reboot booted the new deployment (`LayeredPackages: lazygit`, `LocalPackages:
  carapace-bin rpmfusion-free-release`), `lazygit` was on PATH afterwards, the re-run was
  idempotent (exit 0, `35 linked · 2 relinked`) and the loader booted (`core-doctor`
  defined). The fix is `rpm -q` before layering.
- **MicroOS**: the 47 filtered packages went into snapshot 3 in one 20-second
  transaction — and the *next* `transactional-update` call (the carapace RPM) opened
  snapshot 4 **from the booted snapshot 2**, so the reboot booted 4 with none of them
  (`tools on PATH: zsh git`). That is transactional-update's documented default: without
  `--continue` every call restarts from the running system and silently discards the
  pending snapshot. Every call now carries `--continue`. The rest held: the dry run
  named the snapshot verbs, the declaration relinked, the closing line said "47
  transacted — reboot to apply", the reboot booted the new default, the re-run was
  idempotent.
- **both**: `rpm --import` cannot take the rpmdb lock on a read-only root (*"can't
  create transaction lock on /usr/share/rpm/.rpm.lock"* on bootc, `/usr/lib/sysimage/rpm`
  on MicroOS), so the 1Password key import — the one step both repos run before adding
  its repo — fails and the repo is refused. Fedora's variant installs the
  fingerprint-verified key under `/etc/pki/rpm-gpg` and points the repo's `gpgkey` at it
  (rpm-ostree imports a repo's key when it layers from it); openSUSE's imports inside
  the pending snapshot via `transactional-update run`.

Two asides the runs surfaced, not R4's: the atuin installer exited 1 on both guests
(unpatched runs too — a `setup.atuin.sh` question, not a variant one), and the
declaration relink flaps twice per run (`blib_link_os_layer` links the mutable file, the
hook relinks the variant — the same two lines Leap prints today). **Iteration 2**
(base-provided names dropped, `--continue`, the key import routed), run 34895922848:
**the shape works end to end on both hosts.** bootc: **34 packages layered in one
transaction** (310 RPMs, 412 MB), the only miss the atuin installer; `--pending-exit-77`
went 0 → 77; after the reboot twelve of the thirteen probed tools were on PATH (`zsh tmux
nvim git fd bat eza zoxide fzf cargo gcc lazygit`); the re-run found "every requested
package is already in the base image or layered" and started the cargo builds — which ran
the 20 GB research disk out of space (a harness limit, and a cost note: the atomic
edition's cargo fallbacks sit on top of a full second deployment). MicroOS: **47
transacted**, `--continue` chained the carapace and 1Password transactions onto the same
pending snapshot (3 → 4 → 5), the reboot booted snapshot 5 with the same twelve tools
live, the 1Password repo refreshed and installed on the re-run, and the only miss left is
`python3-pip` (a Tumbleweed naming question for `install/packages.txt`, not a variant
one). The re-run re-transacted the list (snapshots 6–8) because the filter checked
availability, not installation — the `rpm -q` skip the Fedora hunk already had is in the
openSUSE patch now (the +2 in its count).

**Verdict: variant, for the two hosts that have a sibling; a new repo for NixOS.**
`scripts/os-repos.txt` grows by **one**, not three, and the fan-out cost with it. The
variant's real cost is not the diff but what sits beside it: a flavour-pair test per
repo (openSUSE's `test/check-flavors.sh` is the template — the two declarations must
differ in exactly the allowed ways), a CI leg that can exercise the staging path (R6),
and one registry line in `gen-porting-matrix.sh`. What the variant shape rules out is a
per-target `install/` list or OS layer: the atomic edition's packages *are* Fedora's
packages, and `os/fedora.zsh` needs nothing (its `dnfi` alias is wrong there — a
one-line follow-up, not a fork). NixOS stays a new repo because nothing of it is shared:
no package list in Fedora's format, no `dnf`-shaped verbs, and (R3) a different owner
for packages and the shell declaration.

### R5 findings — `up` and the maint runner on a staged host (2026-09-14, runs 34903663184, 34911196631 and 34912321933)

A mutable host asks one question once a day — *is there something newer?* — and `up`
answers it with `PKG_UPGRADE`, which returns with the box updated. A staged host asks
**two**: *is there something newer upstream* (AVAILABLE), and *is a change already
staged, waiting for a reboot* (STAGED). R2's prototypes folded the second into
`PKG_COUNT_PENDING` (`rpm-ostree status --pending-exit-77`, `PKG_PENDING_EXIT_SOME=77`);
R5 measured every candidate verb for both questions on all three guests — as the user
and as root, with exit status, output shape and cost (`scripts/research/nonmutable-r5.sh`,
the VM legs' `r5=true`) — then staged something small and asked again, and ran Core's
own consumers against the variant declarations. The bootc guest was first switched to a
registry-backed origin (a registry on the runner; `bootc switch` pulled and queued it in
13 s), so the upgrade checks had a real remote.

**AVAILABLE, measured.**

| host | verb | as user | as root | cost |
| --- | --- | --- | --- | --- |
| bootc | `rpm-ostree upgrade --check [--unchanged-exit-77]` | exit 1, *"AutomaticUpdateTrigger not allowed for user"* | exit **77** = unchanged (a note: *"--check and --preview may be unreliable"*) | 0.1 s idle, 2.6 s with a staged deployment |
| bootc | `bootc upgrade --check` | exit 1, *"must be executed as root"* | exit 0, *"No changes in: docker://10.0.2.2:5000/research-bootc:latest"* — and after one layered package: exit 1, *"Deployment contains local rpm-ostree modifications; cannot upgrade via bootc"* | 0.3 s |
| bootc | `dnf -q check-update` | exit 100, 30 lines | — | 1.4 s |
| MicroOS | `zypper -q list-updates` | exit 0, a table (0 rows on the fresh image) | same | 0.6 s |
| MicroOS | `zypper --non-interactive dup --dry-run` | exit 5, *"Root privileges are required"* | exit 0, 26 lines — the real AVAILABLE answer for a `dup` host | 0.7 s |
| MicroOS | `transactional-update --dry-run` | — | **does not exist** (usage, exit 1); the manual was right | — |
| NixOS | `nix-channel --list` | nothing (channels are per user) | `nixos https://nixos.org/channels/nixos-25.05` | 0.1 s |
| NixOS | `nixos-rebuild dry-build` | — | exit 1 (a `build-vm` guest has no `/etc/nixos/configuration.nix`) | 0.1 s |
| NixOS | `nix flake metadata github:NixOS/nixpkgs/nixos-25.05 --json` | exit 0, 956 bytes | — | **140 s** (it fetches the tarball) |
| NixOS | `nix-channel --update` | — | exit 0 | 18.8 s |

Two of these decide the design. On bootc the AVAILABLE question has **no unprivileged
answer**: both checks refuse a user, and `dnf check-update` does run (1.4 s) but counts
RPM updates against the deployment's rpmdb, which is not how an image host updates — a
false nudge. And once the variant has layered a package, **`bootc upgrade` refuses the
host outright**; the atomic declaration's `PKG_UPGRADE=sudo rpm-ostree upgrade` (R2) is
the only verb that upgrades a layered deployment, and it answered from the registry in
2.6 s.

**STAGED, measured.** Staging `htop` for real (`rpm-ostree install --idempotent`: 28.7 s;
`transactional-update -n --continue pkg in`: 3.1 s; NixOS has no staged state — `nix-env
-iA` activates in 3.7 s and `/run/booted-system` still equals `/run/current-system`):

| host | verb | as user | cost | answer |
| --- | --- | --- | --- | --- |
| bootc | `rpm-ostree status --pending-exit-77` | **yes** | 0.1–0.2 s | exit **0** idle, **77** queued for next boot (both measured, run 34911196631) |
| bootc | `rpm-ostree status --json` | yes | 0.1 s | `deployments[].staged` |
| MicroOS | `test -e /run/reboot-needed` | **yes** | 0.0 s | exit 0 once a snapshot is closed |
| MicroOS | `rebootmgrctl status` | yes | 0.0 s | *"Reboot not requested"* / requested |
| MicroOS | `btrfs subvolume get-default /`, `snapper list` | **no** (`btrfs` off the user's PATH; *"No permissions"*) | — | root only |
| NixOS | `/run/booted-system/kernel` vs `/run/current-system/kernel` | yes | 0.1 s | the one reboot-needed case NixOS has |

**What Core's consumers say today** (run on the bootc guest under an interactive
loader against the R4 declaration, and replayed locally against the other guests' exact
stdout and exit statuses; `_pkgup_count`, the cached nudge, `up -n`): on the atomic
declaration the count verb's ten status lines become **"󰚰 10 updates available — run 'up'
to apply"** and `up -n` lists `State:` / `Deployments:` as packages; on the transactional
declaration the count is 0 and the nudge is **silent** while a snapshot sits waiting for a
reboot; on NixOS `_pkgup_mgr` finds no manager and `up` refuses (*"none of
brew/pacman/dnf/zypper/apt/apk/emerge is on PATH"*). Wrong, silent, and refused — the three
shapes the consumer changes below fix.

**The registry-backed upgrade check — R1's open cell, closed** (run 34912321933: the
guest rebooted onto the registry-backed deployment, then a v2 image was pushed under the
same tag):

| moment | `rpm-ostree upgrade --check --unchanged-exit-77` (root) | `bootc upgrade --check` (root) |
| --- | --- | --- |
| nothing newer | exit **77**, 0.1 s | exit 0, *"No changes in: docker://10.0.2.2:5000/research-bootc:latest"*, 0.3 s |
| v2 pushed | exit **0**, *"AvailableUpdate: Total layers: 68"*, 70 ms | exit 0, *"Update available for: … Digest: sha256:2c7d…"*, 157 ms |
| after `rpm-ostree upgrade` (staged the v2 in 5.7 s; `--pending-exit-77` went 0 → **77**) | still exit 0 (compares against the *booted* image) | *"No changes"* again (the staged deployment counts) |

So on an atomic host the AVAILABLE verb for a *privileged* caller is `rpm-ostree upgrade
--check --unchanged-exit-77`: it answers by exit status (77 = nothing newer, 0 = an update
is available — the `PKG_PENDING_EXIT_NONE=77` shape R2 wrote down), in under a tenth of a
second, and from a real registry. `bootc upgrade --check` answers by text with exit 0
either way, and refuses any host with a layered package. Neither answers a user.

**The design: two keys for two questions.** No required key changes meaning (R2's
verdict holds). `PKG_COUNT_PENDING` stays the AVAILABLE question — `zypper -q lu` on
MicroOS as declared, and **absent** on the atomic host: its honest verb is root-only, so
the maint runner's unattended `rpm-ostree upgrade` (safe: inert until the reboot) does
the asking. **`PKG_APPLY_PENDING`** (+ `PKG_APPLY_PENDING_EXIT`, 1–255; absent = "exit
0 means staged") is the STAGED question: `rpm-ostree status --pending-exit-77` / `77` on
bootc, `test -e /run/reboot-needed` on MicroOS, cheap enough to ask live on every shell
start. Declaring it is the second way the count verb may be absent (the validator, the
example and the prototypes carry it as of this write-up; the two guest declarations
validate). NixOS declares neither: nothing stages there, and the kernel comparison is a
two-line script a NixOS repo can ship if it wants the nudge.

**The consumer change list** (each a branch on a key that is absent today, so the nine
mutable repos see nothing):

1. `zsh/60-update.zsh` `_pkgup_notice`: when `PKG_APPLY_PENDING` says staged, print
   **`󰚰 update staged — reboot to apply`** (muted: `— run 'up' again after`) and skip the
   count line — a staged host has nothing to "run `up`" for.
2. `_pkgup_mgr`: accept a declaration with no manager on PATH when `PROVISIONER` is set;
   the name `up` prints becomes `PROVISIONER`'s.
3. `up`: after `PKG_UPGRADE` returns 0 under `atomic` / `transactional`, print
   `staged — reboot to apply: <PKG_APPLY>` instead of the mutable "done"; `up -n` with no
   count verb says "this host stages — run `up`, then reboot"; `up -i` already refuses
   (no `PKG_UPGRADE_PARTIAL`), `up -y` already degrades (no `PKG_ASSUME_YES`).
4. `maint/dotfiles-maint.sh`: `MAINT_UNATTENDED_UPGRADE` under `atomic` means *stage
   only* — `system: upgrade` runs `rpm-ostree upgrade` as today and then logs
   `staged — reboot to apply (never run by this runner)`; the count cache gets the
   `PKG_APPLY_PENDING` verdict as a third line. Under `transactional` the key is absent
   by design (MicroOS ships its own timer and rollback); under `declarative` the upgrade
   is `nixos-rebuild switch --upgrade`, which activates — the runner treats it as mutable.
5. `core-doctor`'s install hint: a missing tool with `PKG_APPLY_PENDING` staged reads
   "layered — reboot to use", not "install with `PKG_INSTALL`".
6. `scripts/check-capabilities.sh` + `examples/os.capabilities.example`: done here.

**The "reboot to apply" line, designed.** One sentence, three places, the same words,
`PKG_APPLY`'s value printed and never run: the bootstrap's closing hint (R4: *"N
package(s) layered into the next deployment — reboot to apply (`sudo systemctl reboot`),
then re-run ./bootstrap.sh once"*), `up`'s closing line (*"staged — reboot to apply:
`sudo systemctl reboot`"*), and the shell-start nudge (*"󰚰 update staged — reboot to
apply"*). The only thing that runs it is the operator.

### R6 findings — what CI can hold (2026-09-15, runs 34933037546 and 34945498882)

The reusable legs a target repo is born with are `bootstrap-test.yml`'s (lint,
links-only, the opt-in provision-stub and packages-check), the weekly unstubbed
`real-bootstrap.yml` sweep derived from the same caller, `lint-call.yml`, and the
capability validator. All of them run in a **container** the caller names. R6 ran each
leg's own recipe — the same shell, the same shim set, the same resolver loop — inside the
three images (`fedora-bootc:42`, the Tumbleweed stand-in, `nixos/nix`) against the
siblings with the R4 variant applied (`scripts/research/nonmutable-r6.sh`, the container
workflow's `r6=true`), and once more with the host marker **forced**.

**The one fact that shapes the matrix:** a container is not the host. `fedora-bootc:42`
has no `/run/ostree-booted` and a writable `/usr`; the Tumbleweed image has no
`transactional-update` (measured). So every container leg walks the variant's *mutable*
branch — the dnf / zypper path — and never reaches the staging path R4 built. That is
correct behaviour for the variant (the image-build context *is* mutable, R1 rung one)
and useless as a test of it. The R4 patches therefore carry one seam,
`BOOTSTRAP_PROVISIONER=atomic|transactional`, which forces the marker; with the staging
verbs shimmed beside the reusable job's own shims, the provision-stub leg walks the
staging path and its closing line in a container.

**Measured, per leg and image:**

| leg (the reusable job's recipe) | `fedora-bootc:42` + `dotfiles-Fedora` variant | Tumbleweed + `dotfiles-openSUSE` variant | `nixos/nix` + the scaffolded `dotfiles-NixOS` |
| --- | --- | --- | --- |
| markers in the image | `/run/ostree-booted` absent, `/usr` writable | `transactional-update` present (prep installed it), `/usr` writable | none |
| `lint` (bash -n, `--help`) | exit 0 | exit 0 | exit 0 |
| `links-only` + the job's assertions | exit 0, 34 linked, assertions hold | exit 0, 34 linked, assertions hold | exit 0, 28 linked, assertions hold |
| `provision-stub`, the job's shims as they are | exit 0; intercepted `dnf`×6, `cargo`×7, `curl`×5, `go`×3 — **the dnf path** | exit 2 (the repo's strict default over stubbed optional tools); intercepted `zypper`×5 — **the zypper path** | exit 0; intercepted nothing (the starter's provision hook has nothing to stub yet) |
| `provision-stub` + **`BOOTSTRAP_PROVISIONER`** forced + the staging verbs shimmed | exit 0; intercepted `rpm-ostree`×2, `rpm`×39; closing line *"1 package(s) layered into the next deployment — reboot to apply"* — **the staging path, in a container** | exit 2; intercepted `transactional-update`×2, `rpm`×47; closing line *"1 package(s) transacted into the next snapshot — reboot to apply"* | n/a |
| `packages_check` with the caller's own verb | `dnf -q provides`: 38 asked, **0 unresolved**, 89 s — the same archive, the same verb, the same answer as `fedora:latest` (run 34945498882, once the resolver ran ahead of the stubbed legs) | `zypper --non-interactive install --dry-run --allow-downgrade`: 47 asked, 1 unresolved (`gawk`, already in the image — the verb's known false negative), 27 s | no per-name resolver exists |

One thing the forced run measured about the *stub*, not the host: the reusable shim set
answers `rpm -q` with exit 0, so the variant's "already in the base image" filter (R4)
skipped every name and only the COPR / RPM layers reached `rpm-ostree` — "1 package(s)
layered", not 38. A `provisioner:` input therefore also makes the `rpm` shim answer `-q`
with **1**; otherwise the leg proves the closing line and not the layer.

And one thing the forced run did to the *image*: the atomic branch fetches the COPR repo
file with `curl -o` into the writable `/etc/yum.repos.d`, and the reusable shim honours
`-o` by writing the word `shim` — after which every `dnf` call in that container fails
with *"Error in configuration file"* (measured, runs 34935739494 and 34938554648: the
resolver leg reported 38 of 38 unresolved until it was moved ahead of the stubbed legs).
The reusable job never sees this because nothing runs the package manager after its
stubbed bootstrap; a `provisioner:` leg that shares a container with anything else must
run last, or the stubbed run must be given its own.

**The matrix a target is born with**, and the gap list:

| leg | mutable host today | atomic / transactional target | declarative target (NixOS) |
| --- | --- | --- | --- |
| `lint` (shellcheck, syntax, `--help`) | container | container | container |
| `links-only` + assertions | container | container — unchanged, the wiring is pure shell | container |
| `provision-stub` | container | container, **only with `provisioner: atomic` / `transactional`** (`bootstrap-test.yml` input → `BOOTSTRAP_PROVISIONER` + the staging verbs shimmed); without it the leg tests Fedora's path, not the edition's | container, with `nix-env` / `nixos-rebuild` shimmed |
| `packages_check` | container (`dnf -q provides`, `zypper … --dry-run`) | container — the archive is the same (bootc reads Fedora's repos; MicroOS reads Tumbleweed's), so the caller's verb answers unchanged | **none**: no per-name resolver that fits the caller's `<cmd> <name>` shape; `nix eval nixpkgs#<name>` needs flakes, network and ~seconds per name |
| `real-bootstrap` (unstubbed, weekly) | container | **VM only** — the container's `dnf` / `zypper` install for real (R1 rung one), which is the mutable path again; the staging verb needs the `rpm-ostree` daemon / btrfs snapshots | container (`nix-env -i` works in `nixos/nix`); `nixos-rebuild switch` is VM only |
| the reboot and the re-run (R4 phase 2) | n/a | **VM only** (`research-nonmutable-vm.yml` is the only place it exists) | VM only |
| `up` / the nudge on a staged host (R5) | n/a | **VM only** for the verbs; the consumers are pure shell over stdout + exit status and can be unit-tested with shims (R5 did) | n/a |
| capability validator | Core CI | Core CI (both declarations of a variant; a flavour-pair test per repo) | Core CI |

**What the register must say.** `scripts/fleet-coverage.sh` derives coverage from
`uses:` lines and lets a repo declare `own` / `none` in `.github/core-gates.txt`. A variant
repo calling `bootstrap-test.yml` with `provisioner:` set is *covered* for links-only and
the stubbed staging path; its `real-bootstrap` cell is **not covered** and must say so —
`real-bootstrap none the staging verb needs a booted host; the VM harness under
scripts/research covers it on demand` — rather than reading green off a container run
that exercised the wrong branch. That is the sentence the brief asked for: the register
marks the VM-only legs *not covered*, with the reason, instead of green.

**What Core changes for it** (the R6 entries for the §4 rewrite): `bootstrap-test.yml`
gains a `provisioner` input (`atomic` | `transactional`; empty = mutable) that exports
`BOOTSTRAP_PROVISIONER` into the provision-stub job and adds `rpm-ostree bootc
transactional-update snapper btrfs` to its shim list; `fleet-bootstrap-matrix.py` skips a
leg whose caller declares `provisioner:` (the unstubbed sweep would test the wrong path)
and the sweep's summary names it as VM-only; `fleet-coverage.sh` learns the
`real-bootstrap` gate so the `none` declaration has a row to sit in. The VM harness
(`research-nonmutable-vm.yml`) stays a research tool, not a gate: 60–150 minutes a leg
on a `ubuntu-latest` runner with KVM is a weekly measurement at most.

### R1 findings — the remaining cells (2026-09-16, runs 35130669056 and 35133704599)

The harness is `scripts/research/nonmutable-r1-cells.sh` behind `r1cells=true`
(#1052, landed in #1075). bootc and MicroOS answered on the first dispatch; the NixOS leg
was lost to a harness defect and answered on a second (#1078). Two of the three cells
were, by this point, claims a
**shipped** declaration already made — not prototype values.

**`dnf search` on a booted bootc host — the declaration is true, and the miss is the
finding.** Asked of a stock repo set before any bootstrap had run (R6's lesson: a forced
provision run writes a COPR repo file and breaks every later `dnf`), and asked **as the
user**, because `PKG_SEARCH` is declared with no escalator:

| verb | as | exit | cost | lines |
| --- | --- | --- | --- | --- |
| `dnf -q makecache` | user | 0 | 19.3 s | 1 |
| `dnf search zsh` (hit) | user | **0** | 1.2 s | 33 |
| `dnf search dotgibson-no-such-package` (miss) | user | **0** | 1.4 s | 3 |
| `dnf search --refresh zsh` | user | 0 | 2.5 s | 37 |
| `dnf -q provides $(command -v zsh)` | user | 0 | **59.4 s** | 25 |
| `rpm -qf $(command -v zsh)` (`PKG_OWNS`) | user | 0 | 0.0 s | 1 |

So the read-only half of `dnf` is untouched by the read-only root — only the *transaction*
is refused, and `dotfiles-Fedora/os/fedora.atomic.capabilities`'s `PKG_SEARCH=dnf search`
is honest as shipped. An unprivileged user can also populate the metadata cache, so the
verb needs no escalator on an atomic host any more than on a mutable one.

**The new fact is that a miss also exits 0.** Hit and miss are indistinguishable by exit
status on dnf5; a consumer must read the output. Nothing in Core reads `PKG_SEARCH`'s
status today — it is rendered into `PORTING-MATRIX.md`'s verb table and otherwise
documentation — so this changes no code, but it is the kind of thing a future "is it
available?" consumer would get wrong by assuming the shell convention.

**An `/etc` edit across a transactional update — the documented loss case, confirmed, and
it lands on the driver's own two writes.** The collision was forced rather than waited for:
a snapshot opened first with `transactional-update run`, both halves written, the update
run with `--continue`, then a reboot. Measured on the booted snapshot afterwards:

| written | after the reboot | verdict |
| --- | --- | --- |
| running `/etc`, before the snapshot | `running-before` | carried (the baseline — it was already inside the snapshot) |
| the snapshot only | `snapshot` | live — the guest really booted the snapshot this run wrote |
| running `/etc`, **after** the snapshot opened | `running-after` | **carried** — *"changes applied to the currently running system will be visible in the new system"*, measured |
| **both** the snapshot and the running `/etc` | `snapshot` | **the loss case, confirmed** — the later running edit is gone |
| `/etc/shells`, all three moments | pre-snapshot line and snapshot line survive; **post-snapshot append gone** | the loss case, on `blib_set_login_shell`'s own write |
| the `chsh`'d login shell | `/bin/bash` (the snapshot's) | **shadowed** — the driver's later `chsh` is gone |

**Why this matters beyond the cell.** On a transactional host `PKG_INSTALL` *is* a staging
verb, so every provisioning run leaves a snapshot open behind it — and the driver then
writes `/etc/shells` and runs `chsh` into a copy of `/etc` that the next boot discards,
with no error anywhere. The `/etc` overlay's documented asymmetry is not a footnote for
this fleet; it is the shape of a silent bootstrap failure on the transactional edition.
Filed as **[dotfiles-openSUSE#199][os199]** rather than fixed here, because the remedy
belongs in that repo's transactional arm — order the writes before the staging verb,
re-apply them after `PKG_APPLY`, do them inside the transaction (`transactional-update run
chsh …`), or print the declaration the way `dotfiles-NixOS` does. Whichever it picks, the
arm has to say out loud that an `/etc` write made while a snapshot is staged is not
durable; that is the part no reader can infer from the code.

[os199]: https://github.com/dotgibson/dotfiles-openSUSE/issues/199
[os201]: https://github.com/dotgibson/dotfiles-openSUSE/pull/201

**Two facts about `transactional-update` fell out of the same run.** `dup` **refuses
entirely when any enabled repo fails to refresh** — zypper exit 4, *"dist-upgrade … must
not continue if enabled repositories fail to refresh"* — and it **deletes its own snapshot
on the way out** (`Removing snapshot #7`). So on this guest the `dup` never completed, and
the transition the `/etc` markers actually crossed was the `run` snapshot. That is a
weaker claim than "across a `dup`" and is recorded as such; the `/etc` overlay mechanism
does not depend on which verb opened the snapshot, but the run does not prove a `dup`
specifically. Opening the snapshot *before* the update is the only reason the experiment
survived the failure at all.

**What the NixOS leg cost, and why.** The second generation was built with `-A system`,
which builds a real machine and asserts a root filesystem and a bootloader this
configuration never declares — `-A vm`'s `vmVariant` supplies both implicitly. Worse, that
*optional* fidelity step ran under `set -e` and took the *required* probe down with it.
Both fixed in #1078 (`-A vm`, system read back out of the runner script; the block
best-effort with the probe outside it), and the cell answered on the re-dispatch below.

**`chsh` across a NixOS activation — it reverts, but only for a user the configuration
DECLARES.** Measured on run 35133704599, across a *real* second generation (the booted
system moved from `kc86xh82…` to `vc05czvb…`, one `environment.etc` entry apart), not a
replay. Both users were `chsh`'d to the same path and then the generation was activated:

| who | declared? | after `chsh` | after the activation | verdict |
| --- | --- | --- | --- | --- |
| `root` | declared (`users.users.root.shell`) | `/root/.nix-profile/bin/zsh` | `/run/current-system/sw/bin/bash` | **REVERTED** |
| `research` | imperative (`useradd`; `users.mutableUsers`) | `/root/.nix-profile/bin/zsh` | `/root/.nix-profile/bin/zsh` | **kept** |

So `users.mutableUsers = true` does not mean "hand edits stick". It means the merge
*leaves undeclared users alone* while **rewriting the shell of every declared user to the
declared value on each activation** — and the imperative user survived the activation
intact, so this is the users-groups merge doing its job, not a blunt reset.

**That is the measurement `dotfiles-NixOS/bootstrap.sh` was missing**, and it is sharper
than the comment it validates. `chsh` "would work here … and is still wrong" is true, but
the *wrong* half applies precisely to the accounts a NixOS configuration declares — which
on any real box is the operator's own. An undeclared user would keep a `chsh`, which is
exactly the case that would have made the repo's rule look like superstition if anyone had
tested only that one. `/etc/shells` was not regenerated to include the new shell either,
so the §3 guess *"`/etc` is generated … a hand edit does not survive a rebuild"* is
confirmed for the login shell specifically.

Two side notes. `chsh` warned *"is an invalid shell"* (the target is not in `/etc/shells`)
and **took anyway**, exit 0 — a warning, not a refusal. And `switch-to-configuration test`
exited **4** while activation itself ran normally: the non-zero came from
`home-manager-root.service` failing, R3's module, not from the activation. A reader
checking that verb's status on a home-manager box should not read 4 as "activation failed".

**Why `nixos-rebuild` has always exited 1 on these guests, finally recorded.** R1 has
carried *"`nixos-rebuild dry-build` exits 1 — harness, not target"* since iteration 3
without a cause. Running the full `switch` after the verdict gives it: the **bootloader**
half, exactly as predicted, and for a specific reason —

```text
installing the GRUB 2 boot loader on /dev/disk/by-id/virtio-root...
grub-install: warning: File system `ext2' doesn't support embedding.
grub-install: error: will not proceed with blocklists.
Failed to install bootloader
```

The activation half had already completed; the login shells were unchanged afterwards, so
the failed half ran no second activation. A `build-vm` guest can therefore be *activated*
but never *switched*, which is why `test` is the honest verb for this measurement and why
no future harness should read a `switch` failure here as a fact about NixOS.

### Findings so far — documentation, 2026-09-14 (before any host was measured)

Read off the upstream manuals while the first R1 harness run was in flight (the harness
is `scripts/research/nonmutable-host.sh` + `.github/workflows/research-nonmutable.yml`,
landed in #1005). These are what the tools *document*, not what a host *did*; each is
re-checked by R1's probes and marked measured when it is.

**rpm-ostree / bootc (R5).** The verbs the schema would call already exist and already
model "staged" as a first-class state:

- `rpm-ostree upgrade --check` — *"just check if an upgrade is available, without
  downloading it or performing a package-level diff"*; `--unchanged-exit-77` — *"exit
  status 77 to indicate that the system is already up to date. This tristate return
  model is intended to support idempotency-oriented systems automation tools like
  Ansible"*; `rpm-ostree status --pending-exit-77` — *"exit status 77 if a pending
  deployment is available."* `rpm-ostree install` *"has no effect on your running system,
  and will only take effect when you reboot"*; `-A`/`--apply-live` exists. *"The only
  writable directories are `/etc` and `/var`"*; at upgrade *"the process takes the new
  default `/etc`, and adds your changes on top."* ([man/rpm-ostree.xml][rpo],
  [administrator handbook][rpo-hb])
- `bootc upgrade` — *"Download and queue an updated container image to apply. This does
  not affect the running system … A queued update is visible as `staged` in `bootc
  status`."* `--check` downloads only the manifest; the update is applied at shutdown by
  `ostree-finalize-staged.service`, or by `bootc upgrade --apply`, which *"currently always
  reboots the system"* (`--soft-reboot=auto` where available); `--download-only` /
  `--from-downloaded` split staging from applying. ([bootc-upgrade(8)][bootc])
- **What this means for the schema.** `PKG_COUNT_PENDING=rpm-ostree upgrade --check
  --unchanged-exit-77` answers with **exit 77 = nothing pending, exit 0 = an update is
  available** — an exit code that *means* "none", the dnf-exits-100 shape inverted. The
  schema's `PKG_COUNT_EXIT_TRUSTED` says "non-zero = could not answer", which would read
  77 as *unknown*. So even the additive path needs one more optional key — a
  `PKG_PENDING_EXIT_NONE=77` (an exit status meaning "none pending") — or the count verb
  is wrapped. First schema gap, found before a host was touched. A `PKG_APPLY` verb has an
  obvious value on both (`bootc upgrade --apply`, `systemctl reboot`).

**transactional-update (R5, R1).** `pkg install`/`pkg in` install into a new snapshot;
`dup` is `zypper dup --no-allow-vendor-change` and `up` is `zypper up`, both *into the
snapshot*, both needing a reboot to activate. **There is no dry-run or check mode** —
so `PKG_COUNT_PENDING` cannot be a `transactional-update` verb at all; it would be plain
`zypper --non-interactive lu` (read-only against the running system's repo cache — to
verify it works on the read-only root). `apply` *"mounts /usr, /etc and /boot of the (new)
default snapshot into the currently running system"* but *"is not one atomic operation"*
and services are not restarted. Exit codes: 0 ok, 1 a command failed and the snapshot was
deleted, 2 `apply` failed. `/etc` is an overlay per snapshot under `/var/lib/overlay`:
*"configuration file changes applied to the currently running system will be visible in
the new system, but not vice versa"*, with a documented loss case when a file changes both
during an update and afterwards in the running system — the caveat §3 guessed at, and the
reason `blib_install_system_file` and `chsh` on MicroOS need R1's real run, not a container.
([transactional-update(8)][tu])

**NixOS (R3, R1).** `users.users.<name>.shell` — *"The path to the user's shell … Don't
forget to enable your shell in `programs` if necessary, like `programs.zsh.enable =
true;`"* — and an assertion refuses a shell whose `programs.<shell>.enable` is false
(*"might make logging in as that user impossible"*). `/etc/shells` is generated from the
configured users' shells. `users.mutableUsers` (default true) merges the existing
`/etc/passwd` with the generated one on activation — so a `chsh` may *work* and then be
reverted or contradicted by the next `nixos-rebuild switch`; which, is exactly what R1's VM
leg measures. `blib_set_login_shell` on NixOS therefore prints the declaration rather than
running `chsh`, as §4(3) sketched — and the declaration is two lines, not one.
([nixpkgs users-groups.nix][nix])

**Repo shape (R4).** Aeon's `/etc/os-release` reads `ID="opensuse-aeon"` with
`ID_LIKE="suse opensuse opensuse-tumbleweed opensuse-microos microos"`
([openSUSE bug 1228361][aeon-id]); Silverblue is `ID=fedora` with `VARIANT_ID=silverblue`
(to verify on the host). `dotfiles-Fedora`'s guard matches on `ID=fedora`, so Silverblue
passes it unchanged; `dotfiles-openSUSE`'s matches `ID=opensuse*`, which `opensuse-aeon`
satisfies — both existing repos will *run* on their atomic editions and reach the
provisioning verb before anything refuses. That is the case for the **variant** shape
(R4 option a) before a line is diffed; the diff count decides.

[rpo]: https://github.com/coreos/rpm-ostree/blob/main/man/rpm-ostree.xml
[rpo-hb]: https://coreos.github.io/rpm-ostree/administrator-handbook/
[bootc]: https://github.com/bootc-dev/bootc/blob/main/docs/src/man/bootc-upgrade.8.md
[tu]: https://kubic.opensuse.org/documentation/man-pages/transactional-update.8.html
[nix]: https://github.com/NixOS/nixpkgs/blob/nixos-25.05/nixos/modules/config/users-groups.nix
[aeon-id]: https://lists.opensuse.org/archives/list/bugs@lists.opensuse.org/message/JCQCE4KZE6VRZIOQQNSF4W4C7D2B4CXV/

### Exit criteria

The research phase is done when this file carries, under R1–R6, measured answers and:

1. a **verdict** — additive (minor: new keys, new repos, consumers learn them) or breaking
   (the schema versions, nine re-authors, a major);
2. the **three declarations** as they would ship, validated by `check-capabilities.sh`;
3. the **lib change list** with each function's new arm named;
4. the **repo-shape decision** (R4) and the **Nix decision** (R3) recorded.

Then this file's status line changes to PROPOSED, §4 is rewritten as a proposal with a
"What breaks" section and a per-repo runbook, and the milestone's issues are filed from it.

**Met, 2026-09-15.** (1) additive — R2, unchanged by R3–R6. (2) the three declarations
under `scripts/research/nonmutable/`, validated, with the R5 keys. (3) the lib change list
is **empty for the variant**: every hunk R4 needed lives in the repo's own `bootstrap.sh`
hooks and declarations, through functions the lib already has (`blib_link`,
`blib_note_fail`, the closing hook); what Core changes is consumer-side — `60-update.zsh`,
the maint runner, `core-doctor` (R5's list), `bootstrap-test.yml`'s `provisioner` input,
`fleet-bootstrap-matrix.py` and `fleet-coverage.sh` (R6's), and the validator (done). The
one lib arm the research named — `blib_set_login_shell` printing the NixOS declaration
instead of running `chsh` — belongs to the NixOS repo's first PR, not to the variant.
(4) R4: variant for Fedora and openSUSE, a new repo for NixOS; R3: coexist.

**R1's last cells closed 2026-09-16** (runs 35130669056 and 35133704599, #1052), and with
them the research phase has no unmeasured value left in it. Two consequences outlive the
phase and are tracked outside this file, so that a reader finishing here does not mistake
"all measured" for "nothing outstanding":

- **[dotfiles-openSUSE#199][os199]** — the `/etc` loss case is not just a documented
  caveat: `blib_set_login_shell`'s two writes are measurably discarded when a snapshot is
  staged, which a provisioning run on that host always leaves behind. A repo-side fix, and
  the one defect the research turned up that the schema cannot express.
- **The `blib_set_login_shell` NixOS arm** named in (3) above now has its measurement
  rather than its documentation: `chsh` is reverted by the next activation for a user the
  configuration *declares*, and kept for one it does not. Still the NixOS repo's PR, but
  no longer on the strength of the manual alone.

Neither reopens the verdict. Both are consumer- or repo-side, which is what *additive*
predicted.

**Both discharged, 2026-09-16 — and with them this file.** dotfiles-openSUSE#199 was fixed
in [dotfiles-openSUSE#201][os201]: the transactional arm resolves zsh, appends
`/etc/shells` and `chsh`'s **inside** the pending snapshot (one
`transactional-update … --continue run sh -c`, the shape the 1Password key import there
already used for the same reason), and its `bootstrap_wire_post_loader` sets
`BOOTSTRAP_LOGIN_SHELL=0` so Core's host-side step does not follow with the write the next
boot would discard. The `blib_set_login_shell` NixOS arm shipped with the repo itself
([#1051][i1051], `v7.9.0`): `dotfiles-NixOS/bootstrap.sh` sets `BOOTSTRAP_LOGIN_SHELL=0`
and its closing hook prints the `users.users.<you>.shell` declaration instead — which is
what the measurement asked for, `chsh` being reverted by the next activation for a user
the configuration declares. Two repo-side fixes for two repo-side findings; the schema
never moved.

## 6. What breaks — if it had been the major

Recorded when the research opened, so the cost was visible before it decided; **not
paid**: R2 found the schema additive, and §4.5 is the list that applies.

- **Every OS repo re-authors `os/*.capabilities`** under a versioned schema; the
  fan-out's audit (`§9c`) is red fleet-wide until they do — the same coordinated event
  `docs/archive/V5-PROPOSAL.md` §9 planned and never had to run. The v5 migration runbook is the
  template.
- **`PORTING-MATRIX.md`'s generated table** gains a column and the footnotes gain three
  targets' package availability — `/os-package-availability` does the footnotes.
- **`bootstrap-test.yml`** grows a `provisioner` input so a stubbed provision on an atomic
  image stubs `rpm-ostree` too, and the register learns that some legs are VM-only.
- **`new-os-repo.sh`** stamps the new key in its capability stub (which today copies
  Fedora's dnf verbs and says so).

## 7. Non-goals

- **Windows.** `dotfiles-Windows` vendors no `core/` and has no capability declaration;
  nothing here changes that.
- **Containers as the fleet's home** (toolbox/distrobox as the primary target). A
  container is a mutable host inside an immutable one; the existing repos already work
  there. The question this document asks is about the *host*.
- **Replacing the vendoring model with Nix.** R3 found home-manager *can* own every link
  (measured) and that it must not (the entry deadlock, §5 R3 findings); either way `core/`
  stays the vendored source of truth and `core.lock` the provenance. A declarative
  provisioner is a provisioner, not a distribution mechanism.
- **The nvim split.** Its own document, `docs/archive/NVIM-SPLIT-PROPOSAL.md`.

## 8. Open questions

Answered in §4.7 from the measurements; kept here as they were asked.

1. **Does the escalator model survive `declarative`?** If nothing needs root on NixOS,
   `BOOTSTRAP_SU=lazy` (Offense's shape) may already be the answer — a repo whose hook
   never escalates.
2. **Is "reboot to apply" a bootstrap concern or an `up` concern, or both?** The two-phase
   bootstrap in §4(3) assumes both; R1 says whether the second phase is needed in practice
   (layered RPMs *are* visible after reboot, so phase two may be "just re-run").
3. **Homebrew-on-Linux as the atomic CLI answer.** Both Fedora's and openSUSE's atomic
   editions point at it for CLI tools. If R1 finds it covers `install/packages.txt` on
   both, the atomic declaration may be `PKG_INSTALL=brew install` — MacBook's row — and the
   "schema break" shrinks to `PKG_UPGRADE` and the reboot. That would be a finding worth
   the whole phase.
4. **Which Fedora?** Silverblue (GNOME) vs Kinoite vs a plain `bootc` server image; the
   package list differs, the provisioning model does not. Pick the one the author would
   run.
