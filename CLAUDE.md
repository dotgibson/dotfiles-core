# CLAUDE.md — dotfiles-core

Project memory for Claude Code. This file is auto-loaded every session, so it is
the shared context that keeps every routine (and every ad-hoc edit) reasoning
from the system's real rules instead of guessing. Keep it short and true; when a
rule here drifts from `README.md` / `CONTRIBUTING.md`, those win — fix this.

The rules every repo shares — and that each OS and Role repo imports from its vendored
`core/` — live in [`CLAUDE.fleet.md`](CLAUDE.fleet.md):

@CLAUDE.fleet.md

## What this repo is

`dotfiles-core` is the **single source of truth** for the Core layer of a
**seventeen-repo dotfiles system** built on a three-layer model. Core is authored
**once here** — with one exception, the editor — and vendored into each OS repo's
`core/`, so a defect here fans out N-way. Treat every change as if it ships to all
of them, because it does.

| Layer         | Lives in                                                                                                        | Examples                                                           |
| ------------- | --------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------ |
| **Core**      | **this repo**, vendored into each OS repo's `core/`                                                             | zsh modules, tmux, git, starship — and `nvim/`, vendored **in**    |
| **OS-native** | `dotfiles-{MacBook,Windows,Fedora,Arch,Debian,openSUSE,Alpine,Gentoo,NixOS,FreeBSD,Void,Termux,OpenBSD,NetBSD}` | package manager, clipboard, paths                                  |
| **Role**      | `dotfiles-Offense` (offensive), `dotfiles-Defense` (defensive)                                                  | offensive engagement + defensive detection tooling on the OS layer |

Plus two repos that are not config layers: `dotfiles-web`, the public Astro
showcase/docs site (the system's public face), and `dotfiles-nvim`, which **owns the
editor** — the one repo Core vendors _from_ rather than _to_ (see the `nvim/` rule
below). The canonical Core-vendoring fleet is `scripts/os-repos.txt`;
`dotfiles-Windows` is a machine repo but vendors no `core/` (its host config is
replicated from scratch in PowerShell, not ported), and `dotfiles-nvim` is absent
because the arrow points the other way.

## The rules that bite

- **Is it Core?** It belongs here **only** if it is identical on every machine
  **and** not OS-specific **and** not offensive. Changes with the OS → the OS
  repo. Changes with the operator → `dotfiles-Offense`. (See `CONTRIBUTING.md`.)
- **The manifest is the contract.** `core.manifest` is the canonical inventory.
  Adding a Core file means adding its path to `core.manifest` in the same change;
  `scripts/audit-core.sh` enforces this both directions. Repo-meta and dev tooling
  (docs, `.github/`, `.claude/`, `scripts/`, `theme/palette.toml`) live in the
  audit's allowlist instead.
- **Never edit vendored `core/` in an OS repo.** That tree is a copy of this repo
  and is overwritten on the next sync. Fix it **here**, then fan out.
- **Never edit `nvim/` here — it is vendored _in_.** Core is the consumer on this one:
  `nvim/` is a copy of [`dotfiles-nvim`](https://github.com/dotgibson/dotfiles-nvim)
  pinned by `nvim.lock`, and `audit-core.sh` §9q fails on any hand-edit — the same way a
  hand-edited `core/` reads TAMPERED in an OS repo. Editor changes go **upstream**, where
  the gate can install the committed plugin pins, start Neovim and run `:checkhealth`;
  none of which Core's runners can do. Then bump the pin here, `nvim/` and `nvim.lock` in
  **one** commit (a window where the tree moved and the lock did not reads as drift):

  ```bash
  scripts/sync-nvim.sh --ref vX.Y.Z   # the normal bump — pin an exact editor release
  make check-nvim                     # how many releases behind is the pin? (no writes)
  ```

  The pin moves **with a Core release and nowhere else** (`docs/archive/NVIM-SPLIT-PROPOSAL.md` §7(3));
  adopting every editor release would reimport the churn the extraction removed. The weekly
  `freshness.yml` `nvim-pin` job **reports** the lag and opens no PR, so "at Core's pace"
  cannot decay into "never".

- **Load order is load-bearing.** `tools → capabilities → ui → options → history →
aliases → git → functions → fzf → bindings → plugins → op → maint → update → os →
role → local`
  (bands: Core 00-69, OS-native 70-84, Role 85-94 on Offense/Defense, host-local 95-99)
  (the canonical order in `core.manifest`). Don't reorder casually.
- **One marker grammar, one region library.** Every generator that rewrites a _region_ of
  a hand-authored file speaks `core:<ns>:gen <id>` … `core:<ns>:end <id>`, in the host
  file's comment syntax (`#`, `<!-- -->` or `/* */`), and the grammar, the walker, the
  structural preflight and the install live once in `scripts/lib/gen-region.sh` (#1129).
  `<ns>` is **provenance** — it names the repo whose generator owns the region, which is
  why `dotfiles-Offense`'s own `gen-views.sh` is correctly `companion:` and not `core:`.
  A new region generator calls `region_init <ns> <prog> <syntaxes>` and supplies a
  renderer; it does not write a marker regex. **All four are on it** — `gen-theme.sh`,
  `gen-aliases.sh`, `gen-porting-matrix.sh` and `gen-desktop-parity.sh` — so there is no
  second marker regex left in the repo to drift from this one. Each generator's **registry**
  is a `BLOCKS` TSV whose first column is the block id (#1144): a _placement_ registry
  (`id path repo`) where blocks span files and sibling repos (`gen-theme.sh`,
  `gen-desktop-parity.sh`), a _descriptor_ registry (`id …`) where one document's rows say
  how to render each block (`gen-aliases.sh`, `gen-porting-matrix.sh`). The library reads
  the shared prefix — and the behavioural suite reads any registry through it — while the
  namespace, the program name and a registry hint are still parameters.
  **Do not change a marker string casually**: `core:theme` is a cross-language contract
  that `dotfiles-Windows`' own `gen-theme.ps1` also speaks, and Core neither calls nor
  gates that script. A marker that lives in a _sibling_ repo cannot be changed in one
  commit at all — `core:desktop-parity` took three, Core accepting both forms in between
  (#1143), because whichever side moves first reds the other.
- **Colour is generated, not typed.** `theme/palette.toml` is the only place a hex is
  authored. `zsh/`, `tmux/`, `starship/`, `lazygit/`, `lib/ux.sh` and `examples/` carry
  **generated** `# core:theme:gen` blocks — hand-editing one is a gate failure
  (`audit-core.sh` §9d). Edit the palette, run `make gen-theme`. Comments name palette
  tokens, never hexes, so prose cannot drift from the code it describes.
  **The rule now spans two repos, and `nvim/` is not one of the generated dirs above** —
  it never was: the editor holds zero hex literals and asks the plugin
  (`nvim/lua/gerrrt/utils/palette.lua`), which is why it needed no block. What it needed
  was the _assertion_, and that is what crossed the boundary: `dotfiles-nvim` vendors
  `theme/palette.toml` **out** of here and runs the tokyonight-pin and `M.style` checks
  that `gen-theme.sh --refresh` can only make with a live Neovim — so they now run on every
  pin bump instead of nowhere. Core still authors the palette; the two repos vendor from
  each other, on different files.
- **`aliases.md`'s tables are generated, not typed.** `scripts/gen-aliases.sh` renders
  them from `zsh/20-aliases.zsh`, `zsh/25-git.zsh` and `zsh/30-functions.zsh` into
  `<!-- core:aliases:gen … -->` blocks — hand-editing a table, or adding an alias without
  listing it in the script's `BLOCKS` registry, is a gate failure (`audit-core.sh` §9g).
  Edit the zsh source (a trailing `# comment` on an alias line is its Note column), run
  `make gen-aliases`. The prose around the tables stays hand-written.
- **`PORTING-MATRIX.md`'s generated blocks are generated, not typed.** `scripts/gen-porting-matrix.sh`
  renders the package-manager table from each sibling OS repo's `os/*.capabilities`, the
  package-name table from its `install/packages.txt` (Debian's through its `pkg-filter.sh`
  tiers, `# min:` floors shown as `≥`), and one **fleet-version table per tool** from this
  repo's own `scripts/fleet-package-versions.tsv` — all into
  `<!-- core:porting-matrix:gen … -->` blocks, registered in the script's `BLOCKS` registry
  (`id scope tool` — `scope` says whether a block needs the sibling clones, `tool` which tool a
  fleet-version block enumerates). Read the registry rather than assuming a count. Every region
  generator's registry is a `BLOCKS` TSV whose first column is the block id, and
  `scripts/lib/gen-region.sh` documents the two column sets (#1144). Hand-editing any block is a gate
  failure (`audit-core.sh` §9h). A cell the repo installs is derived; the ²¹ "available, not
  installed" names and the `asset`/`cargo`/`AUR` routes are asserted in the script's
  `PKG_ROWS` registry, and a repo starting to install one fails the gate until the cell is
  flipped to `=`. Fix the OS repo (or the registry), run `make gen-porting-matrix` — from a
  worktree, `scripts/gen-porting-matrix.sh --fleet DIR`.
  **Only the two fleet-fed tables need the siblings**, so an absent clone is an environment
  SKIP for those alone; the fleet-version blocks read an in-repo file and are gated on every
  leg through `--local`, which is also how you repair them without a fleet (#1046). A tool
  with a floor in that TSV and no block to render it is a hard failure, not a quiet one
  (#1082). The ~1,500 footnote lines stay hand-written — apart from the fleet-version
  blocks, which sit inside footnotes ⁵, ³³, ³⁴ and ³⁹; `/os-package-availability` refreshes the
  prose.
- **The desktop-bar `PARITY.md` pair is generated, not typed.** The Zebar ↔ sketchybar
  contract is authored once in `desktop/PARITY.shared.md` and rendered between the
  `<!-- core:desktop-parity:gen parity -->` and `<!-- core:desktop-parity:end parity -->` markers into
  `dotfiles-Windows/desktop/PARITY.md` and `dotfiles-MacBook/sketchybar/PARITY.md` by
  `scripts/gen-desktop-parity.sh` — hand-editing either copy inside the markers is a gate
  failure (`audit-core.sh` §9i, plus the weekly `parity-check.yml`; an absent sibling clone is
  an environment SKIP, not red). Edit the source, run `make gen-desktop-parity`. Anything a
  single host adds lives **outside** the markers, marked `deliberate` in the
  `aligned`/`deliberate`/`gap` vocabulary — that is where Windows' psmux battery-scale note
  sits. Keep the source a **prettier fixed-point** (`prettier --parser markdown`): the vendored
  nvim formats markdown with prettierd, and a one-sided format is how the pair drifted 3.5 KB apart
  in the first place (#693).
- **The README hero tape is generated, not typed.** `assets/demo.tape` is rendered by
  `scripts/gen-hero-tape.sh` from three sources — `assets/hero.tape.in` (the shared body),
  `assets/hero-repos.txt` (the per-repo `cd` path and signature command) and
  `theme/palette.toml` (the `Set Theme` block) — so hand-editing the tape is a gate failure
  (`audit-core.sh` §9j). Edit the template or the registry, run `make gen-hero-tape`. §9k
  caps the rendered gif at 1.5 MiB, weighing whatever the tape's `Output` line names, and §9l
  dates the gif against the tape by **git history** — a rewritten tape beside a stale gif is
  red, and re-rendering needs `vhs` plus a Nerd Font on a host matching the row (`assets/README.md`
  has the exact commands). The tape exports `DOTFILES_NO_AUTOTMUX=1` before sourcing the zshrc,
  and the generator refuses a row whose OS layer auto-attaches tmux without honouring it — every
  OS layer's guard must read that knob. Ten OS/role repos are registered (FreeBSD, Void, Termux, OpenBSD and NetBSD are not yet) and
  `make gen-hero-tape-fleet` writes their tapes; **all ten gifs are committed** in their
  repos (#948: eight filmed on rootless chroots — `assets/README.md`, "Filming a sibling
  hero without its box" — and MacBook's on a Mac; dotfiles-NixOS#8: NixOS's on NixOS-WSL,
  because its guard wants `nixos-rebuild` on `$PATH` — "Filming the NixOS hero"). A
  registered tape with no gif is a skip, not a red, so a re-render that has not landed yet
  never blocks the gate.
- **Exec bits are asserted.** `bin/`, `scripts/`, `tmux/scripts/`, `maint/` runners
  are `+x`; the sourced `zsh/*.zsh` modules must stay non-executable.
- **A user-visible change lands in `CHANGELOG.md` under `[Unreleased]`** in the
  same commit, with a [Conventional Commits](https://www.conventionalcommits.org/)
  message (`type(scope): summary`).

## The one gate

`scripts/audit-core.sh` is the single definition of "Core is healthy" (manifest
drift, exec-bits, syntax, shellcheck, luacheck, markdownlint, behavioral suite).
CI, pre-commit, and `make audit` all call it. **Green it before you push** — a red
tree must never be vendored out.

```bash
make audit          # the full gate
make audit-changed  # only what your diff touches (fast loop)
make sync           # fan Core out to every OS repo (after a green audit)
```

The gate's own **sections** live in `scripts/audit/NN-name.sh` — one numbered fragment per
subject — and `scripts/audit-core.sh` is the dispatcher that globs them in `NN` order and
**sources** them into its own shell (one set of counters, one summary, one exit code, one
EXIT trap, the same CLI). Adding a section is adding a file; there is no registry to update.
The `NN-` prefix is load-bearing (`scripts/audit/05-shape.sh` fails the run if you leave one
off, or if two fragments wear the same section id), and the fragments are sourced libraries,
so they are `100644`, not `+x`. **Section ids are stable across the split** (`§5c`, `§5f`,
`§9e` …): `CONTRIBUTING.md`, `VENDORING.md`, `PORTABILITY.md`, `core.vendor` and the
CHANGELOG all cite gates by id, so cite the **id**, never a line number. Same shape, same
reason, and the same ShellCheck arithmetic as the behavioral suite below.

The **behavioral suite** the gate delegates to is `scripts/test/NN-name.sh` — one numbered
fragment per subject — and `scripts/test-core.sh` is the dispatcher that globs them in `NN`
order and **sources** them into its own shell (one `$SANDBOX`, one set of counters, one
summary). Adding a section is adding a file; there is no registry to update. The `NN-` prefix
is load-bearing (the glob skips anything without it, and `scripts/test/05-suite-shape.sh`
fails the run if you leave one off), and the fragments are sourced libraries, so they are
`100644`, not `+x`. They were one 18,747-line file until #699, where its ShellCheck cost was
65% of the whole lint gate on every CI leg.

Run `make` with no target for the discoverable list of entry points.

To cut a release, follow `RELEASE-RUNBOOK.md` (exact commands for Core, the OS-repo
rollout, `dotfiles-Windows`, htpx and `dotfiles-nvim`); `RELEASE-STRATEGY.md` is the
policy behind it.

## Maintenance routines (`.claude/`)

On-demand routines that automate the judgment-heavy chores `audit-core.sh` can't:

- `/doc-audit` — cross-check prose against reality across the fleet (docs ↔
  manifest ↔ code ↔ each OS repo). Delegates to the `doc-consistency` subagent.
- `/tool-scout` — research the modern-CLI stack for newer/better tools and major
  features worth adopting. Delegates to the `tool-scout` subagent.
- `/freshness-triage` — review open dependency-bump PRs (zsh plugins, actions) against
  upstream changelogs and flag breaking changes. The editor's plugin bumps are triaged in
  `dotfiles-nvim`; what is left here is whether `nvim.lock` is due to move.
- `/runtime-freshness` — decide whether the **pinned** language runtimes in
  `mise/config.toml` (python/ruby/java/lua) are due to cross a pin, weighing EOL
  calendars and tooling compatibility against the maint job's `mise outdated --bump`
  nudge. Report-first.
- `/modernize` — scout the next CI modernization floor (newly-EOL runners, deprecated
  action runtimes, new hardening dimensions) and propose bumps to `modern-baseline.yml`.
- `/release-readiness` — go/no-go before a Core release: unreleased work, audit status,
  version coherence, fleet drift → a READY-to-cut-vX.Y.Z / HOLD verdict.
- `/release-notes` — draft the next release's notes from Conventional Commits (git-cliff, or
  the first-party `gen-release-notes.sh`) for curation into `CHANGELOG.md`.
- `/shell-review` — read the week's changed `zsh`/`bash` for runtime footguns lint can't catch
  (tmux/terminal-state, docs-vs-reality overclaims, quoting, `set -e`/subshell/`exec` traps,
  idempotency, startup-cost regressions).
- `/drift-triage` — interpret `fleet-drift`'s red rows into ranked, per-repo remediation (how
  many releases behind, what's missing, the exact `make sync` / `nvim-sync.ps1` to run).
- `/os-package-availability` — audit an OS repo's package list for renamed/dropped/moved
  packages vs upstream + `PORTING-MATRIX.md`. Shipped as the reusable
  `.github/workflows/claude-routines-call.yml`, which each OS repo consumes as a 3–5 line
  `@v7` caller (the `lint-call.yml` idiom) instead of a per-repo copy.

Each routine **reports first** and only proposes changes; nothing is vendored out
without a green `make audit`.
