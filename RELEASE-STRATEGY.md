# Release Strategy

How and when changes ship across the seventeen-repo fleet. This is the **policy
layer** that ties together the machinery already in the tree — `core.version`,
`scripts/release.sh`, `scripts/sync-core.sh`, the `core.lock` provenance stamp,
`scripts/fleet-drift.sh`, and the weekly bots — into one cadence, one tagging
discipline, and one safe-rollout path. When a rule here drifts from `README.md`
or `CONTRIBUTING.md`, those win; fix this.

> Looking for the **exact commands** to cut a release (Core, the OS-repo rollout, or
> htpx)? See **`RELEASE-RUNBOOK.md`** — the step-by-step recipe. This doc is the *why*
> and *when*; the runbook is the *what to type*.
>
> Looking for the **three-layer model**, the load-order chain, or why Core is vendored
> rather than submoduled? See **`ARCHITECTURE.md`** — this doc assumes that shape and
> describes only how it is released.

The short version: **Core is the only thing released on a planned cadence. The OS
and Role repos are consumers that pull a named Core version when they choose to —
and that tag their own installable work as it lands.** Core releases are cut **at most
once a week** when `[Unreleased]` holds content a host should receive — the same day,
as a patch, for a security fix, a broken box or a dead fan-out — and as a major whenever it
holds a breaking bullet (`tag-release.sh` enforces the `X.0.0`) — tagged `vX.Y.Z`, proven
green by the audit before they fan out, and rolled out canary-first so a bad Core can
never reach all nine operating systems at once. A consumer's own tag needs no cadence:
CI cuts it when that repo's installable state moves.

## 1. The unit of release

**Core is the fleet's unit of change.** Every repo also carries a `vX.Y.Z` of
its own, but only Core's is a coordinated release with a curated changelog:

- **Core** (`dotfiles-core`) carries the SemVer in `core.version` (read it there
  rather than trusting a number copied into prose). It is the single source of truth,
  vendored into each OS repo's `core/`. A defect here fans out N-way, so Core is the
  thing that earns a version number, a tag, and a changelog.
- **OS-native repos** (`dotfiles-{MacBook,Fedora,Arch,Debian,openSUSE,Alpine,Gentoo}`)
  and **Role repos** (`dotfiles-Offense`, `dotfiles-Defense`) carry **two version
  lines, and they answer different questions.** `core.lock` — generated, recording
  `core_version`, `core_sha` and `core_ref` — answers *"what Core does Alpine run?"*
  offline and exactly. Their own `vX.Y.Z` tag, cut in CI by `auto-tag.sh`, answers
  *"what does this repo's own installable state look like?"* Neither substitutes for
  the other, and asking the second question of `core.lock` is how the tag line went
  wrong (below).
- **`dotfiles-Windows`** vendors **no** `core/` subtree (so no `core.lock`) and carries
  only the second line — advanced by an automatic patch when the assets it mirrors move
  (`nvim/` from `dotfiles-nvim` since #1124, `starship/` from Core), or by a deliberate
  minor/major a human cuts for host work (see the runbook §3).
- **`dotfiles-web`** documents the system; it ships when its content is true,
  not on this cadence.

**What an OS repo's own tag does *not* mean, and used to.** Until #696 every
consumer's `auto-tag.yml` fired on `paths: ['core/**']` — the vendored subtree and
nothing else. So the tag advanced when *Core* moved and at no other time: measured on
`dotfiles-Fedora`, seven Core syncs produced seven releases and six native commits
produced none, including a package-name gate that had never run on any PR. `v1.3.68`
meant "68 Core syncs received", which `core.lock` already says precisely and offline.
The release *notes* were always right — `auto-tag.sh --notes-file` groups Conventional
Commits over the whole range — so it was the trigger and the granularity that were
wrong, never the content. Consumers now watch their **installable surface** (a denylist;
`.github/workflows/auto-tag-call.yml` documents the shape and
`scripts/fleet-release-triggers.sh` is the register that keeps the fleet to it), and
`bump: minor|major` is reachable from each repo's `workflow_dispatch` rather than
existing only as an input nobody passed.

**Core is still the only thing released as a coordinated event**, and that is
deliberate: nine independently *planned* release cycles would multiply the review
surface ninefold, and `core.lock` beats any repo tag at "what Core am I on?". But the
old justification for it — that the OS layer is a thin shim over package manager,
clipboard, and paths — stopped being true when the OS repo took ownership of
`os.capabilities` (#663/#667), the dispatch table deciding how `up`, `clip`, `maint-*`
and `core-doctor` behave on that box. A wrong entry there is a host-visible defect Core
cannot cause and Core's version cannot describe. That layer earns a version line that
moves when *it* moves.

## 2. Release cadence

Three tracks moving at three speeds. Conflating them is what causes cascade
failures — keep them separate.

| Track | Trigger | Frequency | Tagged | Blast radius |
| --- | --- | --- | --- | --- |
| Continuous integration | every merge to `main` | per-merge | no | none until synced |
| Routine pin bumps | the freshness bot | weekly (Mon 06:00 UTC) | no | one PR to review |
| Tagged Core release | host-facing content in `[Unreleased]` | at most weekly; out-of-band for the four triggers below | `vX.Y.Z` | the whole fleet |

### Continuous (per-merge)

`main` is always green: `ci.yml` runs the audit on every push and PR, and the
fan-out gate in `sync-core.sh` refuses to vendor a red tree. Merging to `main`
is **not** a release — nothing reaches a host until a sync happens. This is what
lets you commit freely without fear of breaking a live machine.

### Routine (weekly, automated)

The weekly bots **report first** — they open a PR or a deduped issue and never
vendor anything on their own. They run on two offset slots so the reviews don't
all land at once:

- **Mondays 06:00 UTC** — `freshness.yml` (rolls the zsh-plugin pins forward as a PR, and
  **reports** how far `nvim.lock` trails `dotfiles-nvim` without opening one) and
  `fleet-drift.yml` (flags any OS repo lagging the latest **released**
  Core tag — not `main`'s tip, which would report every unreleased commit as drift).
- **Tuesdays 07:00 UTC** — `claude-routines.yml` (`/doc-audit` + `/tool-scout`),
  deliberately offset a day behind freshness so its findings issue lands after
  that week's pin PR.

Plugin pin bumps are batched into the weekly freshness PR, never landed per-tool, so the
fleet sees one reviewed step a week rather than a trickle of unaudited churn. A quiet week
means nothing needs doing. **The editor pin is the exception and moves on the other
cadence**: since the editor was extracted, `nvim.lock` advances only when a Core release
adopts a `dotfiles-nvim` release (`docs/archive/NVIM-SPLIT-PROPOSAL.md` §7(3)), because taking every
editor release weekly would reimport the churn the extraction removed. The Monday job
reports the lag so that pace cannot decay into never.

### Tagged releases: a weekly ceiling, plus out-of-band

Cut a tagged Core release **when `[Unreleased]` holds something a host should receive**
and the audit is green. A section that holds a `**BREAKING` bullet is cut as `X.0.0`
(`tag-release.sh` refuses anything else); one that does not is a minor or a patch by the
bump table. What this subsection decides is **when** — and there are two speeds.

**Routine: at most one release a week.** Features, ordinary fixes, new tools and doc
changes that ship in the vendored tree wait on `main` and go out together. Cut after
Monday's freshness PR has merged, so that week's pin bumps bake on `main` before they are
frozen into a tag. The week is a **ceiling, not a calendar**: a week with nothing a host
would notice cuts nothing, and nobody owes a release because Friday came round.

**Out-of-band: cut now, as a patch, whatever the day.** Four triggers, and only these
four, jump the week:

1. **A security fix.** `SECURITY.md` keeps a report private until its fix has been synced
   out to the OS repos, so the exposure window runs from the fix merging to the fan-out
   landing. Do not let it wait for the week.
2. **A regression biting a real box** — a shell that fails to start, a loader or binding
   that breaks, a `bootstrap.sh` that fails. If a host is already broken, batching
   protects nothing.
3. **A fan-out that died.** `sync-fanout.yml` runs the full audit with the fleet cloned,
   and its `workflow_dispatch` has no skip, so the only way past a red fan-out is a new
   patch that fixes the gate (`v7.20.1` was exactly this, the same day as `v7.20.0`).
4. **A sync PR held red by a Core defect.** A repo that cannot take the release it was
   offered is stuck on the last one; the fix is a patch, not a wait.

An out-of-band release takes whatever else is on `main` with it. That is safe — `main` is
always green — but it is why **breaking work waits in the Breaking Backlog milestone, not
on `main`**: a `**BREAKING` bullet in `[Unreleased]` would turn an urgent one-line patch
into an `X.0.0`.

**What never needs a release on its own.** A change only to paths that do not vendor out
— Core's own `scripts/`, `.github/`, the repo-meta docs (anything outside `core.manifest`
and `core.vendor`) — reaches no host. It rides the next release whenever that comes and
never justifies one by itself; the gate that proves it is CI on `main`, not a tag.

**How the practice got here.** An early version of this section promised a *"predictable
monthly rhythm"*; the tags never showed one. From `v1.0.0` on 2026-06-18 to `v7.3.0` on
2026-09-09, Core cut **78** `vX.Y.Z` releases in 87 days — one every day or two — including
**seven majors**, the last three (`v5.0.0`, `v6.0.0`, `v7.0.0`) within ten days of each
other. `docs/archive/V8-PROPOSAL.md` §6 recorded the gap, and the next rewrite made the
section say *on demand*, with no limit. Then the pace changed on its own: 22 tags in
September, 3 in October, none in November, 6 in the first half of December
(`v7.17.0`–`v7.20.1`). Pure on-demand was describing bursts, not a rule.

Why a weekly ceiling, and not a calendar or no limit at all:

- **Small releases are still the point.** The risk a calendar was meant to contain — Core
  drifting far enough from the synced fleet that a sync becomes a big catch-up — is
  contained by releasing often, and a week of `main` is still a release with a handful of
  entries that can be reasoned about and rolled back in minutes.
- **The cost that is left is human, and it is per release.** Each release opens one sync
  PR per repo in `scripts/os-repos.txt` (fifteen today). Before the upkeep tiers, every one of
  them was a hand merge — 130 sync PRs in the 90 days to 2026-12-15. Eleven of the fifteen now
  merge themselves (below), which leaves **four hand merges per release**; the ceiling
  caps that at four a week, where the September bursts ran to dozens.
- **Nothing urgent pays for the ceiling.** The four out-of-band triggers are exactly the
  cases where waiting has a cost, and they skip it.
- **Batching is still real, at the major.** The discipline §2 is built around — one
  coordinated event that pays the per-repo migration once — applies to breaking work,
  and `docs/archive/V5-PROPOSAL.md` and `docs/archive/V8-PROPOSAL.md` are the record of
  how that content is gathered. Minors do not need it and do not wait for it.

### How a release reaches the two upkeep tiers

`PORTING-MATRIX.md` (*Upkeep tiers*, decided 2026-12-15) splits the fan-out targets in two,
and each release reaches them differently:

| Tier | Repos | Sync PR | Behind the canary? |
| --- | --- | --- | --- |
| **Full upkeep** | `dotfiles-MacBook`, `dotfiles-Debian`, `dotfiles-Offense`, `dotfiles-Defense` | merged by hand, canary first (§3) | yes |
| **Community-maintained** | `dotfiles-Arch`, `-Fedora`, `-NixOS`, `-Alpine`, `-Gentoo`, `-openSUSE`, `-FreeBSD`, `-Void`, `-Termux`, `-OpenBSD`, `-NetBSD` (`# community` in `scripts/os-repos.txt`) | auto-merges (squash) once that repo's required checks pass | **no** |

`dotfiles-Windows` is in neither row: it vendors no `core/`, so no sync PR reaches it, and
a Core change it should mirror is ported by hand in PowerShell — and its own caller bump
is the one no gate catches (`RELEASE-RUNBOOK.md`, the major-release cost list).

Three consequences for cadence:

- **The community tier is the fastest path for an out-of-band fix.** A security patch
  lands on eleven repos with nobody touching them, as soon as their checks are green; the
  hand-merged four are the ones to chase.
- **The community tier is not behind the canary.** Auto-merge fires when the fan-out
  opens the PR, not after `dotfiles-MacBook` has baked, so for those eleven the gates are
  the release PR's CI and the fan-out's own fleet-cloned audit — nothing else. That is
  why every release, out-of-band ones included, must be green before it is tagged — and
  why running the fleet-fed checks before the tag, with the siblings cloned
  (`scripts/gen-porting-matrix.sh --check --fleet DIR`), is worth the minute it costs:
  the release PR's own CI skips them, and the fan-out does not.
- **Rolling a community repo back means releasing forward.** Re-pulling an older tag by
  hand (§3, step 5) still works, but the next fan-out will auto-merge over it; the
  durable fix is a patch release, which those eleven take by themselves.

### SemVer, mapped to dotfiles

The policy is one sentence: **choose the bump by blast radius on a host, not by how big
the diff looks.** `release.sh` enforces clean `X.Y.Z` (no pre-release suffix) and a
matching dated CHANGELOG heading around that decision.

The bump table itself lives in **`RELEASE-RUNBOOK.md` §1.0** — one copy, beside the
commands that act on it, with the three tiebreakers for the ambiguous cases and the note
that `tag-release.sh` now *enforces* the MAJOR rule rather than merely advising it.

### The next major is triggered, not planned

A major is cut **when the Breaking Backlog milestone is non-empty and a release is due** —
never scheduled, and never derived from a roadmap theme. That milestone is the queue: work
that needs a host to *adapt* waits in it, and the batching this section describes happens
when it fills, not when a version number comes round.

**An empty Breaking Backlog means there is no major to scope.** That is a healthy state,
not a gap, and it is the state Core has been in since `v7.0.0` discharged the last item
that had been waiting for one. Three roadmap themes have now predicted a major and
measured as minors once they were written down and costed:

- *"one source, generated outward"* — shipped as minors; the milestone's own closing note
  is *"a milestone can be right about the destination and wrong about the vehicle."*
- *"the non-mutable host"* (`docs/archive/NON-MUTABLE-HOST-PROPOSAL.md`) — named the right next major,
  then R2 measured the `os.capabilities` schema **additive**: six optional keys, and not
  one repo re-authored its declaration. Shipped as four minors, `v7.6.0`–`v7.9.0`.
- `docs/archive/V8-PROPOSAL.md`'s own bundle — closed `DECIDED — no major comes out of this proposal`
  after all three of its changes shipped as minors.

A fourth candidate, retiring the bash 3.2 floor for `lib/*.sh` (#1153), was measured
*before* it entered the milestone and was declined outright. `PORTABILITY.md` §1 carries the
numbers.

The tiebreaker that did the work every time is the second one in `RELEASE-RUNBOOK.md`
§1.0: *if nothing a host already uses changes meaning, it is at most a MINOR — even if the
diff is large.* Applied honestly, it dissolves most candidates, and a candidate that
dissolves under it was never major content.

Those proposals are **closed records**. Read them for the reasoning; do not reopen them
hunting for content. When a break does arrive, `RELEASE-RUNBOOK.md` §1.1 carries the cost
list for cutting it.

## 3. Safe deployment: testing Arch without breaking Alpine or macOS

This is the core safety question, and the three-layer model (`ARCHITECTURE.md`) answers
most of it *by construction* before any tagging discipline is added.

### A change "meant for Arch" is one of two things

1. **OS-specific** (a `pacman`/AUR tweak, an Arch path). It belongs in
   `dotfiles-Arch`'s own `os/` layer and goes in **no** Core release. Alpine,
   macOS, and the rest literally never see it — they vendor Core, not each
   other's OS layers. This is total isolation for free; it is also the "is it
   Core?" test doing its job. **If a change is not identical on every machine,
   it is not Core, and it cannot reach another OS.**
2. **Actually Core** (identical everywhere). Then it is *supposed* to reach all
   nine — so the safety you want is not isolation but a **staged rollout** with
   a rollback per OS, below.

### Why a host cannot be broken behind your back

A Core change reaches a live host only after **three independent opt-in gates**,
in order. Core never pushes to a machine:

1. It is merged and **tagged** in `dotfiles-core` (and `release.sh` + the
   `sync-core.sh` gate both require a green audit first).
2. The target OS repo **receives** it (the fan-out PR `sync-fanout.yml` opens, or
   a `make sync` from Core) and commits the new `core.lock`.
3. The host **re-bootstraps or re-sources** to pick up the new files.

Skip any one and the host stays on what it had. An Alpine container that never
runs step 2 is unaffected by anything you tag, forever.

### Pin OS repos to a tag, not to `main`

Today `core.lock` records a `core_sha` on `main` — meaning "whatever `main`
happened to be at sync time." Tighten this so each OS repo vendors a **named
tag**:

```sh
# from a dotfiles-core checkout — pin ONE repo to a specific Core release
git checkout v<X.Y.Z>
CORE_BRANCH="$(git rev-parse v<X.Y.Z>^{commit})" ./scripts/sync-core.sh dotfiles-<Repo>
```

The `git checkout` is **not** optional, and neither constraint behind it is visible from
the script's usage:

- `sync-core.sh` refuses (exit 1) unless the local `HEAD` **is** the commit being
  vendored — "the audit above validated your LOCAL tree, not what will vendor." Hence the
  checkout; pinning from elsewhere needs `SYNC_SKIP_AUDIT=1`, which skips the very audit
  that makes a fan-out trustworthy.
- Pass the **peeled commit**, never `refs/tags/vX.Y.Z`. Releases are annotated tags, and
  the script resolves its pin with `git ls-remote`, which hands back the *tag object* —
  a SHA that is never the `HEAD` a tag checkout leaves you on, so the gate above could
  never pass and the lock would record the tag object rather than the commit.
  `git rev-parse v<X.Y.Z>^{commit}` is the same shape `sync-fanout.yml` passes.
- `core_version` is read from the **working tree's** `core.version`, not from the pinned
  commit. Pin `refs/tags/v5.3.0` while sitting on `main` and the lock records
  `core_version=5.4.1` beside `core_sha=<the v5.3.0 commit>` — a silently wrong lock.
  (`core_tag` is safe either way: it describes the resolved SHA.)

**The normal path is not this.** Every release opens a fan-out PR in each repo
(`sync-fanout.yml`), and adopting the release is merging that PR. Hand-run the recipe
above only for a deliberate single-repo pin or rollback. Either way, `sync-core.sh` is the
**only** sanctioned writer of `core.lock` — never a raw `git subtree pull`, which moves
`core/` but not the lock and leaves `core-integrity.sh` reporting `TAMPERED` (see
`VENDORING.md`), and never a per-repo `make core-lock`: three consumers carried an
independent generator of a format Core owns and all three had drifted from it, so #593
retired them into redirects that write nothing. The one sanctioned second writer is
`dotfiles-Offense`, which vendors Core on its own schedule and stamps the lock from what it
pulled; `VENDORING.md` has the contract.

Now "what Alpine runs" is a frozen, named version, and rolling one OS back touches no
other repo. `sync-core.sh`
stamps the release into each `core.lock` as a `core_tag` field (`git describe`
of the vendored commit), so the named version is recorded automatically and
`make fleet-drift` reports against it, not just the SHA.

**Rolling back is the same recipe at an older pin** — `git checkout v<previous>`, then the
same `CORE_BRANCH=...` sync naming only the affected repo. It needs no un-merging: `core/`
is materialized wholesale from the pinned tree, so the repo ends up byte-identical to that
release whatever it was carrying before, and it touches no other repo. Push the resulting
commit, then confirm with `make core-integrity` and `make fleet-drift`.

### The staged rollout for a Core release

1. **Tag** `vX.Y.Z` in Core. The audit is green (enforced by `release.sh` and
   the fan-out gate).
2. **Canary** into one low-risk repo first — `dotfiles-MacBook` (the reference
   implementation) or a throwaway Alpine/Arch container. Bootstrap it and smoke
   test: shell starts, load order intact, no broken bindings.
3. **Bake** on the canary for a few days. Real use surfaces what CI cannot.
4. **Fan out**: on release, the `sync-fanout` workflow
   (`.github/workflows/sync-fanout.yml`) opens a `core.lock`-bump PR against every
   repo in `scripts/os-repos.txt`, pinned to the released commit — so the fan-out is
   now "merge the PRs," canary first, instead of a remembered `make sync` (which
   still works locally). `make fleet-drift` confirms every repo converged on the new
   tag. The PRs for full-upkeep repos are opened, never auto-merged — the opt-in
   gates above are intact. The exception is the **community-maintained** repos
   (`# community` in `scripts/os-repos.txt`): their sync PR is set to auto-merge,
   so it lands by itself once that repo's ruleset-required checks pass. A red sync
   still never lands; it waits for a hand fix like any other PR.
5. **Roll back per OS** if needed: re-pull the previous tag in just the affected
   repo. Alpine rolling back to `v3.5.0` does not touch macOS on `v3.6.0` — the
   repos are independent consumers.

### Pinning reusable workflows (the `@vN` policy)

The fleet's reusable workflows — `auto-tag-call.yml`, `bootstrap-test.yml`,
`claude-routines-call.yml`, `core-integrity-call.yml`, `lint-call.yml`,
`notify-failure-call.yml`, `notify-web-call.yml` — are called cross-repo from each
OS repo. Pinning the caller's `uses:` ref trades off two
things: **determinism** (a mutable `@main` can change a repo's CI with zero diff in
that repo — a real supply-chain concern for an *integrity* guard) against
**auto-propagation** (a guard/bootstrap improvement should reach every repo without
hand-bumping N callers).

The policy resolves both with a **moving major tag**: callers pin to **`@vN`** (e.g.
`@v2`), and `tag-release.sh` force-advances `vN` to each new `vN.x` at release time
(alongside the immutable `vX.Y.Z` tag). So a caller's behavior can change **only via a
Core release** (deterministic between releases), yet patch/minor guard fixes still fan
out automatically; a major bump is the one intentional, reviewed caller edit. This is
GitHub's own recommended pattern for reusable workflows.

- **Authoring:** new callers use `@vN` for the current major (not `@main`, not a bare SHA).
  A minority SHA-pin instead, trading the auto-fan-out for immunity to a moved tag, and what
  that costs depends on whether the repo is in the fan-out:
  - **Inside it** (`dotfiles-MacBook`, `dotfiles-Defense` today): since
    [#482](https://github.com/dotgibson/dotfiles-core/issues/482) `sync-core.sh` moves the pin
    in the same commit that stamps `core.lock`, so the trade costs nothing at release time —
    but it does require the fleet App to hold **Workflows: write**, because the sync branch
    then carries a `.github/workflows/*` change (`GITHUB-APP-AUTH.md`).
  - **Outside it** (`dotfiles-Windows`): it vendors no `core/`, so it is absent from
    `scripts/os-repos.txt`, nothing moves its pin, and it needs a hand bump.

  Don't trust a frozen count of who pins what — `RELEASE-RUNBOOK.md` §"Step 5, by bump type"
  carries a one-liner that derives it from the callers.
- **Bootstrapping a major:** `vN` is created/advanced by `make publish`; the very first
  `vN` can also be stamped by hand (`git tag -fa vN vN.0.0^{commit} -m vN && git push -f origin vN`  — peel the release
  tag with `^{commit}`, or the alias becomes a *nested* tag pointing at a tag rather than
  the direct-to-commit alias `make publish` creates).
- **Trade vs. exact-SHA pinning:** a SHA is maximally deterministic but needs a manual
  caller bump fleet-wide on every change — rejected as too high-churn for a first-party,
  same-owner reusable workflow. `dotfiles-Windows` takes the opposite side of that trade for
  its one caller, and pays exactly that cost — its pin only advances when a human bumps it, so
  it lags Core by however long that goes unnoticed.

### What CI must prove before a tag

The pre-tag gate is already most of the way there and should be treated as
release-blocking:

- `ci.yml` runs the full audit on push and PR across four userlands: the
  **Ubuntu** (glibc) and **macOS bash 3.2** matrix legs, plus container legs for
  **Alpine** (`audit-alpine` — musl + busybox) and **Arch** (`audit-arch` — the
  rolling GNU toolchain, newer than Ubuntu LTS). So a Bashism that breaks the
  Mac, a busybox-applet assumption that breaks Alpine, or a coreutils deprecation
  that will bite Arch first is all caught before a tag. All four legs are **required
  checks** in the `main` ruleset (`audit (ubuntu-latest)`, `audit (macos-latest)`,
  `audit-alpine`, `audit-arch`), which binds admins too, so a red on any one blocks the
  merge. `scripts/fleet-protection.sh --rulesets-only` confirms the ruleset binds
  `main` and how many checks it requires.
- `ci.yml`'s `fleet-gates` job runs the audit's **fleet-wide gates against the real
  siblings**. The four legs above check out Core alone, so a gate that reads a sibling skips
  there. That is how #1210 merged green and then refused the v7.14.0 fan-out (#1239).
  The job clones the fleet beside Core, audits the PR's base and head against the same clones
  (`scripts/fleet-gate-delta.sh`), and fails only on a failure the PR **adds**. A red means
  "land the sibling fix first". A failure already on `main` is a warning there, and a HOLD in
  `/release-readiness`.
- `bootstrap-test.yml` exercises the bootstrap path.
- The behavioral suite (`test-core.sh`) checks load order and function units
  cross-shell.

## 4. Tooling that backs this policy

The pieces this policy leaned on are now wired:

- **`core_tag` in `core.lock`.** `sync-core.sh` stamps `git describe` of the
  vendored commit into each repo's `core.lock`, and `make fleet-drift` surfaces
  it — so the dashboard reports drift against named releases, not just SHAs.
- **Per-OS container smoke in CI.** `ci.yml` runs the shell-scope audit on
  **Alpine** (`audit-alpine`, musl + busybox) and **Arch** (`audit-arch`, the
  rolling GNU toolchain) on top of the Ubuntu + macOS matrix — closing the
  "passed on Fedora, assumed elsewhere" gap before a tag.
- **`make tag` / `make publish`.** `scripts/tag-release.sh` commits `core.version` + `CHANGELOG`
  and creates the annotated `vX.Y.Z` tag (re-running the audit gate), so
  `make release VERSION=X.Y.Z && make tag` stages and commits; `make publish` finishes
  it AFTER the PR merges. The tag is created only then, at the release commit on
  `origin/main` — never on a commit that is not yet on `main` (see RELEASE-RUNBOOK.md
  §"Why the tag comes last").
- **Auto-published GitHub Release.** `.github/workflows/release.yml` fires on a
  `vX.Y.Z` tag push and publishes the Release, its body taken from the curated
  `CHANGELOG.md` section — gated on the tag matching `core.version`.

### Where GitHub Releases come from (four paths)

Almost every tag becomes a **Release** automatically, by one of four routes — the
exception is a deliberate `dotfiles-Windows` minor/major, which a human tags and
releases by hand (last row). The automatic split is forced by GitHub's rule that
**a tag pushed by `GITHUB_TOKEN` cannot trigger another workflow** (anti-recursion),
so a CI-cut tag can't rely on a separate `on: push: tags` workflow:

| Repo | Tag cut by | Release created by | Notes source |
| ---- | ---------- | ------------------ | ------------ |
| **dotfiles-core** | you (`make publish`, after the PR merges) | `release.yml` (`on: push: tags`) — fires because *you* pushed the tag | curated `CHANGELOG.md` section |
| **Core-vendoring consumers** (×10 — eight OS-native plus `dotfiles-Offense`/`-Defense`; `scripts/os-repos.txt` is the list) | `auto-tag.sh` in CI when the repo's **installable surface** moves — a Core fan-out or its own work (#696) — or on a `workflow_dispatch` naming `bump` | `auto-tag.sh --release`, **in the same job** (the token-pushed tag can't trigger `release.yml`) | grouped Conventional-Commit notes (`auto-tag.sh` → `--notes-file`; `--generate-notes` only as the empty-range fallback) |
| **dotfiles-Windows** — auto patch | `auto-tag.sh` in CI on an `nvim/`/`starship/` sync | same as OS repos, but SHA-pinned (calls `auto-tag-call.yml` at a commit, not the moving `@vN` alias) | grouped Conventional-Commit notes (same `auto-tag.sh` `--notes-file` path) |
| **dotfiles-Windows** — deliberate minor/major | **you**, by hand for host work (`git tag` → push) | **you** (`gh release create --notes-file`) — Windows' caller is push-only, so its auto-tag never fires on a CHANGELOG commit or a tag push, and only ever patches | curated `CHANGELOG.md` section |

So: Core releases read like the changelog; OS-repo and Windows **auto-patch** releases get
grouped Conventional-Commit notes generated by `auto-tag.sh` (they carry no curated per-tag
CHANGELOG of their own), and those auto
paths are idempotent and need no manual tag/Release push. The one exception is a **deliberate
`dotfiles-Windows` minor/major** for accumulated host work: there is no `release.yml` on that
repo, so a human promotes its `CHANGELOG.md` and cuts the tag + Release by hand. Both Windows
flows are in `RELEASE-RUNBOOK.md` §3.
