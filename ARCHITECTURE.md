# Architecture

The strategic view of the dotfiles system: how the layers are drawn, how Core
fans out to every machine, and why the model is built this way. For the
operational detail (how to consume Core, the manifest contract, the audit gate)
see [`README.md`](README.md) and [`CONTRIBUTING.md`](CONTRIBUTING.md); this
document is the altitude above them.

## The problem this solves

A dotfiles setup that serves more than one machine eventually faces the same
fork in the road: either every machine keeps its **own copy** of the shared
config (and they drift), or the shared config is **centralized** (and you fight
submodules, or collapse everything into one unportable monorepo).

This system centralizes — but vendors the result so a clone is self-contained.
The shared config is authored once, in `dotfiles-core`, and physically copied into
each machine repo. There is no N-way reconciliation, no `git submodule update
--init`, and no per-machine drift to chase after the fact.

Two designs it deliberately rejects, because both break at fleet scale:

- **One `.zshrc` full of `case "$OS"` branches.** Every host parses every other host's
  logic; BSD-vs-GNU coreutils, systemd-vs-OpenRC and Windows paths do not reduce to clean
  conditionals; and a single typo in the shared file breaks _all_ hosts at once. The blast
  radius is the whole fleet for every edit.
- **`common/` plus `os/<name>/` in one monorepo.** Better — but every host still clones
  every other OS's files, there is no per-OS release isolation (you cannot pin Alpine to an
  older shared version without pinning everyone), and Windows is PowerShell rather than a
  Unix tree, so it does not fit the layout at all.

## The three-layer model

Every file in the fleet has exactly one home, decided by a single question: what
does this change _with_?

| Layer         | Lives in                                              | Changes with         | Examples                                                            |
| ------------- | ----------------------------------------------------- | -------------------- | ------------------------------------------------------------------- |
| **Core**      | `dotfiles-core`, vendored into each OS repo's `core/` | nothing — identical  | zsh modules, tmux base, git, starship, mise — and a vendored Neovim |
| **OS-native** | one repo per platform                                 | the operating system | package manager, paths, clipboard backend                           |
| **Role**      | `dotfiles-Offense` (red) · `dotfiles-Defense` (blue)  | you as an operator   | offensive engagement tooling · defensive detection/hunt tooling     |

The boundary rule, stated as a test:

- If it changes when the **operating system** changes, it is **OS-native** — it
  belongs in the platform repo.
- If it changes when **you as an operator** change, it is **Role** — it belongs
  in a role repo (`dotfiles-Offense` for offense, `dotfiles-Defense` for defense).
- Everything left over is **Core**, and it lives in `dotfiles-core` only.

Core is not "the Neovim config" or "the shell config" — it is the entire
machine-independent surface: the zsh module chain, the tmux base, git, starship, and
mise, plus the smaller configs that are equally identical everywhere (atuin, lazygit,
jujutsu, the seeded sesh starter, the stock-vim fallback, and the shared bash libs),
taken together. `core.manifest` is the exhaustive list; this sentence is the shape, not
the inventory.

Neovim is in that surface but is no longer **authored** in it. Since
[#1123](https://github.com/dotgibson/dotfiles-core/issues/1123) `nvim/` is a vendored
copy of [`dotfiles-nvim`](https://github.com/dotgibson/dotfiles-nvim) pinned by
`nvim.lock` — the editor is still identical on every machine and still reaches them
through Core, so the layer test's answer is unchanged; what moved is who writes it. See
"Vendoring topology" below.

`PORTABILITY.md` is the companion rule set: once something _is_ Core, that document
defines what it may assume about the machine it lands on. `VENDORING.md` is the same
contract read from the consuming OS repo's side.

### The deliberate exceptions: zero

The test above is absolute, and as of #763 Core has **no standing exception to it**. This
section stays because the two that existed are worth not rediscovering — both as a record
of what the `os.capabilities` declaration was for, and as the shape any future carve-out
would have to justify itself against.

**The first was `zsh/60-update.zsh`**, the `up` verb, and it was the larger one. It knew how
seven package managers count and apply updates, including a `grep -qi tumbleweed
/etc/os-release` to choose `zypper dup` over `zypper up`. The defence was that `up` is **one
verb with N backends**, structurally identical to `bin/clip`, and that every machine having
the same muscle memory was worth the cost. The defence of the _verb_ was right and still
holds; the defence of the _implementation_ expired, because one verb with N backends is what
a dispatch table is for. Since #664 the verb is a dispatcher — it resolves what to run
through `_pkgup_verb` from the OS layer's `os.capabilities` declaration — and since #763
there is nothing behind that dispatcher at all.

**The second was `zsh/55-maint.zsh`**, the scheduler control surface, and #665 had already
cut it down to one block: the scheduler and the directory its unit lives in became
**declared** values (`SCHEDULER`, `SCHEDULER_UNIT_DIR`), leaving the macOS LaunchAgents
literal in a single built-in fallback rather than at six call sites. That block was the last
OS-absolute path in Core, and `audit-core.sh` §5c carried a per-line exception for it.
Both are gone; §5c now scans that file like every other manifested file.

The launchd plist and the systemd unit **templates** stay in Core deliberately, and were
never the exception. They are portable text parameterised by paths, selected by
`_maint_scheduler` — the correct cross-OS shape. Pushing them into the OS repos would put
one systemd unit in seven copies with no owner, which is the hand-maintained N-way drift
`VENDORING.md` records as the #449 failure. What belongs to the OS layer is _where_ the
unit goes, not _what it says_. `_maint_scheduler`'s own probe stays too, and the distinction
is the useful one: `/run/systemd/system` and `crontab` are **capability probes** — what can
this box run — which is the shape `PORTABILITY.md` blesses everywhere. The directory that
scheduler keeps its unit in was OS knowledge, and only OS knowledge had to go.

Three things about the demolition are worth knowing rather than rediscovering:

- **Why authoring and deleting were two changes.** #667 authored the declarations; #763
  deleted the fallbacks. Authoring a declaration puts a _file in a repo_; what a box reads
  is a _symlink_, and only `bootstrap.sh` creates it. Those are separate events — a Core
  release fans out to the OS repos, and each machine re-bootstraps on its own schedule after
  that. Between them `$_CORE_CAP` is empty, so deleting the fallbacks alongside the
  declarations would have broken `up` on every box that had pulled and not yet re-run
  `./bootstrap.sh --links-only`. So the gate on #763 was evidence that the fleet had
  re-bootstrapped, not the declarations existing. Neither `make fleet-drift` nor
  `audit-core.sh` §9c can supply it: both report whether a repo **declares**, and what
  matters is whether a **box has relinked**. The check is per host.

  **The host now records it** ([#1154](https://github.com/dotgibson/dotfiles-core/issues/1154)).
  Every `bootstrap.sh` run that wires the whole tree ends by writing
  `${XDG_STATE_HOME:-~/.local/state}/dotfiles-core/bootstrap.lock`. That is host state, not a
  vendored file, in `core.lock`'s `key=value` shape, and it is read, never sourced. It records
  the `core_sha` and `core_tag` the box last relinked against, the `lib_version` of the
  bootstrap lib that ran, the `mode` (`full` / `links-only`) and when. `--dry-run`, a
  `--only`/`--skip` partial wiring and a run that aborts before the end leave the previous
  stamp as it was.

  `core-doctor` compares the stamp with the checkout's `core.lock`, and prints
  `relinked at v7.11.0 — repo vendors v7.12.0, run ~/dotfiles-Fedora/bootstrap.sh --links-only`
  when they differ. The fix names the checkout whose Core the shell loaded, because a box with
  an OS and a role checkout has two bootstraps and only one of them is the answer (#1211). The shell-start nudge says "relink pending" in the same case, and only then. So the
  evidence a contract change like #763 needed is one command per box:

  ```bash
  core doctor --json | jq -e '.relink.status == "current"'
  ```

  A box bootstrapped before the stamp existed reads `unknown`, never red. For those, the
  fallback is still the live probe, where a non-zero count means the capability symlink is
  live:

  ```bash
  CORE_CAP_LOUD=1 zsh -i -c 'print -r -- ${#_CORE_CAP}'
  ```

  There is deliberately no fleet-wide roll-up. The hosts are personal machines with no inbound
  path, and a per-box `--json` is enough for a release gate. The stamp has to exist **one
  release before** the major that relies on it. Any break that changes what `bootstrap.sh`
  links ships its second half only when the stamps say the fleet has relinked.

  **A box with two checkouts keeps the newer Core**
  ([#1211](https://github.com/dotgibson/dotfiles-core/issues/1211)). An OS repo and a role repo
  stacked on it (Debian + Offense) each vendor Core, and each bootstrap links the whole Core
  surface from its own `core/`. So the last one to run used to decide which Core the shell
  loaded, and running the OS repo's after the role repo's could swap in an older release that
  the doctor then read as `current`. `blib_main` now reads the linked `loader.zsh`. If it
  belongs to another checkout whose `core/core.version` is newer than this one's, the run
  leaves every Core link as it is, still wires its own OS or role layer, and leaves the stamp
  naming the checkout the links still point into. `--force-core` relinks anyway. When either
  version cannot be read, the run relinks as before, because nothing proves a downgrade.

  A host that had not relinked when #763 landed did not lose data or silently misbehave. It
  lost `up`, `maint-install` on systemd/launchd, the doctor's install hint and the maint
  runner's count, and each of them said so and named `--links-only`.

- **What an undeclared box does now.** It degrades **visibly**, at each caller's own error
  message, which is what deleting the fallbacks bought: `up` says no upgrade verb is
  declared and names `--links-only` as the fix, `maint-install` refuses on systemd/launchd
  rather than writing a unit to a guessed directory, `core-doctor` prints no install line,
  and `core-status`'s OS row says the declaration is not linked. What it no longer does is
  quietly run a row Core kept for whichever package manager happened to be on `PATH`.
- **The scheduled runner went with them, and it held the last `/etc/os-release` read.**
  `maint/dotfiles-maint.sh` is not a sourced zsh module, so §5c's OS-absolute-path rule
  never covered it and neither did the two exceptions above — but it carried the same
  fallback for the same reason: a seven-arm `have brew / checkupdates / pacman / dnf /
zypper / apt-get / apk` count ladder behind its `cap_declared` test, a four-arm `sudo -n`
  apply ladder, an `/etc/os-release` read for the Kali refusal, and a `have pacman || have
emerge` probe standing in for "is this a rolling distro" — a probe for a BINARY asserting
  a claim about a DISTRO, true on any box with pacman installed for other reasons. All of
  it is gone. Each of those judgements now belongs to the repo that can actually make it:
  Kali declines by declaring no `MAINT_UNATTENDED_UPGRADE`, and a box that cannot read its
  repo's judgement refuses rather than applying a full system upgrade unattended on a guess.
- **The line between interactive and unattended apply has not moved.** `60-update.zsh`
  never applies unattended — `up` is a verb you run. Scheduled apply lives one file over,
  in `maint/dotfiles-maint.sh`, and is **opt-in and deliberately narrowed**: off unless
  `maint-install --auto` (or `MAINT_SYSTEM_UPGRADE=1`), and even then refused on Kali
  (engagement boxes) and on Arch/Gentoo (rolling distros that must not upgrade unattended).
  The same switch lets the run install a newer dotfiles **release** first
  (`maint/dotfiles-release.sh`), which it puts back if the shell then fails to start.
  That file dispatches
  through the same declaration in #665; what Core will not do, either way, is apply
  _by default_.

## The fleet

Seventeen repositories make up the configuration system (one Core plus sixteen machine
repos), plus two that configure no machine: `dotfiles-web`, which documents the system,
and `dotfiles-nvim`, which owns the editor Core vendors.

| Repository          | Layer            | Vendors `core/`?         | Notes                                                             |
| ------------------- | ---------------- | ------------------------ | ----------------------------------------------------------------- |
| `dotfiles-core`     | Core             | n/a (source)             | Single source of truth; fanned out to the rest.                   |
| `dotfiles-MacBook`  | OS-native        | yes                      | Homebrew; reference implementation, synced first.                 |
| `dotfiles-Fedora`   | OS-native        | yes                      | dnf; the template the other Linux repos stamp from.               |
| `dotfiles-Arch`     | OS-native        | yes                      | pacman + AUR, rolling release.                                    |
| `dotfiles-Debian`   | OS-native        | yes                      | apt; Ubuntu 24.04 LTS — the only frozen target.                   |
| `dotfiles-openSUSE` | OS-native        | yes                      | zypper; Tumbleweed (`dup`) + Leap (`up`) aware.                   |
| `dotfiles-Alpine`   | OS-native        | yes                      | musl + busybox + doas; the lean outlier.                          |
| `dotfiles-Gentoo`   | OS-native        | yes                      | emerge from source; USE flags, full atoms.                        |
| `dotfiles-NixOS`    | OS-native        | yes                      | nix + home-manager; the one declarative host.                     |
| `dotfiles-FreeBSD`  | OS-native        | yes                      | pkg; never updates the base system.                               |
| `dotfiles-Void`     | OS-native        | yes                      | xbps + runit, glibc edition; rolling.                             |
| `dotfiles-Termux`   | OS-native        | yes                      | Android, in the Termux app. No admin rights, no nightly job.      |
| `dotfiles-OpenBSD`  | OS-native        | yes                      | pkg_add + doas. Terminal only; never updates the base system.     |
| `dotfiles-NetBSD`   | OS-native        | yes                      | pkgin. Terminal only; never updates the base system.              |
| `dotfiles-Offense`  | Role / offensive | yes                      | Core + the offensive role layer (OS band from `dotfiles-Debian`). |
| `dotfiles-Defense`  | Role / defensive | yes                      | Core + OS layer + the defensive detection/hunt role layer.        |
| `dotfiles-Windows`  | Native host      | no                       | pwsh / scoop / winget; Core is reimplemented, not ported.         |
| `dotfiles-web`      | Showcase (none)  | no                       | Astro docs site; the system's public face.                        |
| `dotfiles-nvim`     | Editor (source)  | no — Core vendors **it** | Owns `nvim/`; Core pins it in `nvim.lock`.                        |

The canonical Core-vendoring fleet is `scripts/os-repos.txt` — fifteen repos. Two repos are
deliberately absent from it, for opposite reasons. `dotfiles-Windows`' host layer is
replicated from scratch in PowerShell rather than ported one-to-one from the Unix Core,
so it carries no vendored `core/` subtree and `sync-core.sh` must never fan out into it.
`dotfiles-nvim` is absent because **the arrow points the other way**: Core vendors the
editor tree _from_ it, so it has no `core/` and no `core.lock` and never will. Listing
either would enlist it in every gate that reads that file — the fan-out,
`core-integrity`, `fleet-drift`, `fleet-vocabulary` — each of which would then demand a
vendored tree that does not exist. `scripts/os-repos.txt` states both exclusions at the
point of definition.

`dotfiles-Debian` and `dotfiles-Offense` are both Debian-family and both drive apt, which
is not duplication: `dotfiles-Offense` targets Kali, a _rolling_ sid derivative, and exists
for the offensive role layer alone — it ships no `os/` directory and no OS band, and takes
band 80 from `dotfiles-Debian`, which accepts `ID=kali` as a first-class target beside
Ubuntu and Debian. `dotfiles-Debian` is the OS-native layer for the whole family, and the
_frozen_ Ubuntu LTS is why it carries version floors and a large pinned-asset set that no
rolling target needs.

## Vendoring topology

Core flows outward — authored here, copied out. It also flows **inward** on exactly one
tree, and the two directions meet in this repo:

```text
                    ┌──────────────────────┐
                    │    dotfiles-nvim     │  owns the editor; its own gate
                    │  (releases vX.Y.Z)   │  starts Neovim and :checkhealth
                    └──────────┬───────────┘
                               │  make sync-nvim — nvim/ read-tree'd at nvim_sha
                               ▼                  (provenance in nvim.lock)
                    ┌──────────────────────┐
                    │     dotfiles-core    │  single source of truth
                    │  (core.manifest =    │  for everything else
                    │   the contract)      │
                    └──────────┬───────────┘
                               │  make sync — core/ materialized at core_sha
     ┌────────┬────────┬───┴────┬────────┬────────┬────────┐
     ▼        ▼        ▼        ▼        ▼        ▼        ▼
  MacBook  Fedora    Arch    Debian  openSUSE  Alpine   Gentoo
   (+ Offense and Defense, which each stack a Role layer — offensive / defensive — on top of an OS layer)

   dotfiles-Windows  ──  no subtree; Core reimplemented natively in PowerShell
                         (but it takes nvim/ from dotfiles-nvim directly)
```

**The inbound line, in one paragraph.** `nvim/` is not authored here: it is a vendored
copy of [`dotfiles-nvim`](https://github.com/dotgibson/dotfiles-nvim), refreshed by
`scripts/sync-nvim.sh` and pinned by `nvim.lock` — an _inbound_ lock, and the direction is
why it looks different from `core.lock`. `core.lock` is written **by** this repo **into**
each OS repo, so its source is implicit; `nvim.lock` is written **into** this repo by a
source it does not control, so it must name that source (`nvim_repo`, `nvim_branch`)
alongside the revision. `dotfiles-Offense` carries the same shape for the same reason, in
`companion.lock`, for the `offensive/companion` tree it vendors from `dotgibson/htpx`;
Core is simply on the receiving end for the first time. The editor then rides the ordinary
fan-out — `nvim/` is a `core.manifest` entry like any other — so it reaches a machine in
**three** hops, `dotfiles-nvim` → `dotfiles-core` → that repo's `core/`. `dotfiles-Windows`
is the exception that skips the middle hop, consuming the editor's release line directly
since [#1124](https://github.com/dotgibson/dotfiles-core/issues/1124).

Two consequences worth stating plainly. Audit **§9q** compares `nvim/`'s committed tree
against `nvim.lock`'s recorded tree hash — offline, always on — so a hand-edit here is
caught exactly the way a hand-edited `core/` is reported TAMPERED in an OS repo; the rule
"never edit a vendored tree" now cuts both ways. And the traffic is not one-way even on
this pair: `dotfiles-nvim` vendors Core's `theme/palette.toml` back out, so each repo is
the other's upstream on a different file.

Each machine repo vendors Core under `core/` once — from a **released tag, never
`main`**. The automated fan-out pins every repo to the exact commit a release tag
points at, so a tree vendored from `main` is not a commit any `core.lock` would
record, and `core-integrity` reports the fresh tree as TAMPERED.

**One-time only**, to create a `core/` that does not exist yet — initial vendoring is
**never** the update path (`sync-core.sh` skips a repo with no `core/`, which is the one
thing it cannot create). `scripts/new-os-repo.sh` is the sanctioned greenfield path: it
materializes the **filtered** vendor set (`core.manifest` ∪ `core.vendor`) through the
same producer the fan-out uses, so the tree is already the shape the first sync will
stamp `core.lock` for. Neither path writes that lock — until the first `make sync`,
`core-integrity` reports the **missing lock**, not a tree verdict. The manual fallback,
for any repo that has no `core/` — scaffolded some other way, or by the scaffold with
`--no-vendor` — is a subtree add, which copies the **whole** upstream tree; the first
sync replaces it with the filtered set and stamps the lock. **Commit the repo first**: a
`--no-vendor` scaffold has an unborn, uncommitted tree, and `subtree add` needs a clean
`HEAD` (the recovery command the scaffold prints does this for you):

```bash
git subtree add --prefix=core https://github.com/dotgibson/dotfiles-core refs/tags/v7 --squash
```

`refs/tags/v7` is the moving major alias — the latest release in the v7 line. Pin a
specific `vX.Y.Z` instead when you want the tree frozen at a known version.

That leaves the repo with `core/` but **no `core.lock`**, so stamp provenance from a
Core checkout before treating the repo as vendored (`sync-core.sh` is the only
sanctioned writer of that file):

```bash
# in dotfiles-core — from a THROWAWAY worktree, so your own checkout stays on its branch
git fetch origin refs/tags/v7 && wt="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-core-sync.XXXXXX")/core" &&   # one chain: a failed fetch stops here, never reusing a stale FETCH_HEAD
  { git worktree add --detach "$wt" FETCH_HEAD || { rmdir "$(dirname "$wt")"; false; }; } && {   # a failed add removes the parent it just made, and stops
  out="$( (cd "$wt" && CORE_BRANCH="$(git rev-parse 'HEAD^{commit}')" CORE_COLOR=never REPOS_ROOT="$OLDPWD/.." ./scripts/sync-core.sh dotfiles-<Distro>) 2>&1)" || true; printf '%s\n' "$out"
  last="$(awk '/^ *repos: /{l=$0} END{print l}' <<<"$out")"; if grep -Eq '^ *repos: +updated 1 +skipped 0 +failed 0 +\(of 1 targeted\)$' <<<"$last"; then rc=0; else rc=1; fi   # the LAST repos: row is the verdict (see below); `|| true` and the `if` keep `set -e` from skipping the cleanup
  git worktree remove --force "$wt" && rmdir "$(dirname "$wt")" && (exit "$rc")   # cleanup only once the add succeeded; the sync's status is the verdict
}
```

The **summary line is the verdict**, not the exit status: the script that runs here is the
RELEASED `sync-core.sh` inside the worktree at the tag, which exits 0 after a per-repo
failure (the fan-out relies on that) and may predate `--strict`; a matching `core.lock`
line is no proof either, since it can be written before a later pin, commit or
verification step fails. Every release since **v4.1.0** prints `repos:  updated N   skipped
N   failed N`, and `updated 1   skipped 0   failed 0` for the one target is the only outcome
that counts. v4.0.2 and older print a per-check count with no `repos:` prefix, which this
verdict cannot judge (a successful sync would read as a failure). **The binding floor is
higher than that, though: v4.15.1.** This recipe materializes `core/`, and releases v4.1.0
through v4.15.0 sync with `git subtree pull --squash`, which on a tree with no subtree
metadata dies with _"can't squash-merge: 'core' was never added"_ — so on those pins the
registration command below cannot stamp `core.lock` at all. v4.15.1 is the first release
whose sync materializes. An exact freeze older than that is out of scope for the recipe —
and `new-os-repo.sh` refuses such a `CORE_BRANCH` before it writes anything.

Three things matter: `sync-core.sh` refuses unless Core's `HEAD` is the commit being
vendored, and the pin must be the **peeled commit** — the release tags are annotated, so
`refs/tags/v7` resolves to the tag object, which is never that `HEAD` (the worktree is
detached at the peeled commit, so `HEAD^{commit}` is it); `REPOS_ROOT` is passed because
the worktree's parent is not where your OS repos live; and it is a worktree rather than
`git checkout v7` because the very next step edits **this** repository to register the
new one, and a detached checkout would strand that commit. See `RELEASE-STRATEGY.md`
§"Safe deployment".

After a Core change, the same helper fans it out to the whole fleet:

```bash
./scripts/sync-core.sh            # materialize main's tree into every os-repos.txt target
./scripts/sync-core.sh --dry-run  # preview, change nothing
```

Because `core.lock` records the exact Core commit, a tagged clone of any
OS repo carries the precise Core it was tested with — the human-readable SemVer
lives in `core.version` and is vendored alongside it so a machine can report
which Core it runs.

The cardinal rule that follows from this topology: **never edit a vendored
`core/` tree in an OS repo.** It is a copy and is overwritten on the next sync.
Fix Core here, then fan it out.

## Load order is load-bearing

The zsh fragment chain is sourced in one canonical order, declared in
`core.manifest` and driven by `zsh/loader.zsh` — which globs the numbered
`NN-*.zsh` fragments in `$ZSH_CFG` and sources them by their `NN` prefix:

```text
00-tools → 02-capabilities → 05-ui → 10-options → 15-history → 20-aliases → 25-git
      → 30-functions → 35-fzf → 40-bindings → 45-plugins → 50-op → 55-maint → 60-update
      → 80-os → 85-<role> → 99-local
```

The order encodes real dependencies: `02-capabilities` reads the OS layer's capability
declaration before any consumer (the earliest is `30-functions`), as early as it can go
while still following `00-tools`; `00-tools` initializes atuin and `35-fzf`
defines its widgets before `45-plugins` loads zsh-vi-mode (which fires the binding
hook); `10-options` runs `compinit` before `45-plugins` (fzf-tab and carapace need
it — and so do the tool-native `gh`/`uv`/`ty` completions Core registers on the line
immediately after carapace, late enough that a tool's own completion still overrides
carapace's bridged one); `25-git` loads after `20-aliases` so its comprehensive git set is the single
source of truth. The chain ends with the OS layer (`80-os`), any role stage
(`85-*`), then `99-local`, so a machine can override Core last without editing it.
Bands: Core `00`–`69`, OS-native `70`–`84`, role `85`–`94`, host `95`–`99`. Do not
reorder casually.

**Bands are a convention, not a partition.** Ordering is a pure numeric sort on the `NN`
prefix, with a lexical tiebreak when two fragments claim the same number (a
misconfiguration, but a deterministic one), and the loader carries **no owner metadata** —
every layer symlinks into one flat `$ZSH_CFG`. So a band is where a fragment usually
lives, not a fence it cannot cross: any layer may claim a Core gap when it genuinely needs
to insert mid-chain, and the fifteen slots in the OS band are a default home rather than a
ceiling. This is why the bands were never renumbered to "fit" — there is nothing to fit.

**Byte-compiled `.zwc` wordcode is the one piece of generated state that stays in the
config tree.** Everything else mutable lives under XDG — history in `$XDG_STATE_HOME`, the
compdump in `$XDG_CACHE_HOME`, plugins in `$XDG_DATA_HOME` — but zsh's automatic wordcode
pickup fires only when `file.zwc` sits _beside_ the sourced `file`. Relocating it to
`$XDG_CACHE_HOME` would either break the fast path or force sourcing a digest, which
`source` cannot use as wordcode. `$ZSH_CFG` is a real, writable directory of symlinks
rather than an immutable tree, so wordcode-beside-source is safe and stays there.

## The one gate

`scripts/audit-core.sh` is the single definition of "Core is healthy" — manifest
drift in both directions, exec-bit assertions, shell and Lua syntax, shellcheck,
luacheck, markdownlint, and a behavioral test suite. CI, the pre-commit hook, and
`make audit` all call it. A red tree must never be vendored out, so it is green
before any sync. Its sections live in `scripts/audit/NN-name.sh`, sourced in order by
the dispatcher, under section ids (`§5c`, `§9e` …) that the docs cite and that the
split did not renumber.

```bash
make audit          # the full gate
make audit-changed  # only what the current diff touches
make sync           # fan Core out to every OS repo (after a green audit)
```

The manifest is the contract that the gate enforces: a file is Core **only** if
it is listed in `core.manifest`. Repo-meta and dev tooling (this document, the
other root docs, `.github/`, `.claude/`, `scripts/`) live in the audit's
allowlist instead — present in the repo, but never symlinked onto a machine.

## Why this model

- **Clone-and-go.** Vendoring copies the actual files, so a fresh clone of any
  machine repo just works — no submodule flags, no recursive init. These are
  public showcase repos people browse, so the first-run experience matters.
- **Author once, fan out.** A Core fix is written in one place and synced to
  every machine, instead of being hand-applied N times and drifting.
- **One home per file.** The boundary test means there is never a question of
  where a change goes — and never two copies of the same setting to keep aligned.
- **Honest by construction.** The manifest plus the audit gate make "what is
  Core" machine-checkable, so the docs and the code cannot quietly disagree.
