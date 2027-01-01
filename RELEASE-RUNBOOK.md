# Release Runbook

The **exact commands**, in order, to cut a release anywhere in the fleet. This is the
hands-on companion to `RELEASE-STRATEGY.md` — that doc is the *policy* (what is
versioned, when, why); this is the *recipe* (what to type). When they disagree,
`RELEASE-STRATEGY.md` wins; fix this.

Five flows live here. Four are versioned on a **planned cadence** (Core,
dotfiles-Windows, htpx, dotfiles-nvim); the OS-repo rollout is the consumer side of the
Core line — each repo tags itself for it, and for its own work, without a cadence of its
own. Note the last row's direction: `dotfiles-nvim` and htpx are the two repos Core's
fleet vendors **from**, so their releases fan *inward*:

| Flow | Versioned thing | Trigger | Fans out to | Section |
| --- | --- | --- | --- | --- |
| **Core** | `dotfiles-core` (`core.version`) | `make release` + push tag | the 15 OS repos' `core/` | [1](#1-cut-a-core-release) |
| **OS-repo rollout** | each repo's own `vX.Y.Z` (Core stamped in `core.lock`) | merging the fan-out PRs — or any push touching that repo's installable surface; `bump` by dispatch | the live hosts (on bootstrap) | [2](#2-roll-a-core-release-out-to-the-os-repos) |
| **dotfiles-Windows** | `dotfiles-Windows` (own `vX.Y.Z`) | mirror-sync `nvim/`+`starship/` (auto-patch) **or** a manual CHANGELOG promotion + tag (minor/major) | the Windows host (on bootstrap) | [3](#3-cut-a-dotfiles-windows-release) |
| **htpx** | `htpx` (`CHANGELOG.md`) | push a CHANGELOG bump to `main` | `dotfiles-Offense` (`companion.lock`) | [4](#4-cut-an-htpx-release) |
| **dotfiles-nvim** | `dotfiles-nvim` (own `vX.Y.Z`) | `make release` + push tag, in that repo | `dotfiles-core` (`nvim.lock`, at a Core release) and `dotfiles-Windows` (its own `nvim.lock`, weekly bot) | [5](#5-cut-a-dotfiles-nvim-release) |

These lines are independent and update different files, so they never collide: a Core
release bumps each OS repo's `core.lock` (and earns each of them a patch tag of its own); an htpx release bumps Offense's `companion.lock`;
a dotfiles-nvim release bumps Core's `nvim.lock` and dotfiles-Windows' own;
and `dotfiles-Windows` carries its own version, advanced **two ways** — an automatic patch when
the assets it mirrors move (`nvim/` from `dotfiles-nvim` since #1124, `starship/` from Core),
and a deliberate minor/major a human cuts for host work (both flows in §3). It vendors no
`core/` subtree.

---

## 1. Cut a Core release

Run these in a clean `dotfiles-core` checkout. `vX.Y.Z` is the new version; **pick the
bump first** with §1.0, then run the cut in §1.1 (see `core.version` for the current
number — the current major is what the `@vN` alias points at, e.g. `v3` while on `3.x`).

### 1.0 Pick the bump: major, minor, or patch

Choose by **blast radius on a host, not by how big the diff looks** — that sentence is
the policy, and `RELEASE-STRATEGY.md` §2 states it. **This table is the single copy of how
it maps to a bump**; it lives here, beside the commands that act on it:

| Bump | `X.Y.Z` moves | Cut it when… | Concrete triggers |
| --- | --- | --- | --- |
| **PATCH** | `Z` → `Z+1` | a fix or doc change with **no interface change** | a bug fix; a zsh-plugin bump, or an `nvim.lock` bump whose editor release was itself a patch; a doc correction |
| **MINOR** | `Y` → `Y+1`, `Z` → `0` | **additive** and backward-compatible | a new zsh module, alias, function, or keybinding that **displaces nothing** a host already relies on |
| **MAJOR** | `X` → `X+1`, `Y`,`Z` → `0` | a host must **adapt** to keep working | reordering the load chain; removing/renaming a public alias, binding, or function; changing the `bootstrap.sh` symlink contract; dropping a `core.manifest` path |

When it's ambiguous, decide with these three:

- If a host that blindly re-bootstraps could **break, or lose a command it relied on**,
  it's **MAJOR** — even if the diff is a single line.
- If nothing a host already uses changes meaning, it's at most **MINOR** — even if the
  diff is large (a whole new module is still just additive).
- "Is this fix visible to a user?" is **not** the MAJOR test — a visible fix is still a
  **PATCH** as long as no interface is added, removed, or renamed.

**This one is now enforced, not just advised.** `tag-release.sh` refuses to cut a release
whose `CHANGELOG.md` section carries a `**BREAKING` bullet or a `BREAKING CHANGE:` footer
unless the version is `X.0.0`. It has no bypass, deliberately: the failure it prevents is
not merely "a break filed under the wrong number" but the alias move in step 5 —
`MAJOR` is derived from the version, so a breaking change tagged `X.Y+1.0` **force-moves
`vN` onto it** and pushes the break to every caller still pinned `@vN`, which is the whole
fleet. If the check fires and you believe the entry is not breaking, reword the entry;
that is the decision it is asking you to make explicitly.

Two consequences to remember before you type anything:

- **Flag a MAJOR loudly in the CHANGELOG.** It forces action on every OS repo at rollout
  (they must adapt), so the `[Unreleased]` → `[vX.Y.Z]` section should call the break out
  explicitly, not bury it under "changed".
- **The cut commands are identical for all three bumps except one step** — the moving
  `@vN` major-alias handling in §1.1 step 5. Read that callout; it's the only place major
  and minor/patch diverge mechanically.

### 1.1 Run the cut

```bash
# 0. Start from a clean, green, up-to-date main.
git checkout main && git fetch origin && git pull --ff-only origin main
make audit                          # the one gate — must be green before tagging

# 1. Branch BEFORE staging. `make tag` commits onto whatever branch you are standing on,
#    and the release commit's home is the release branch, never main — main is protected
#    and takes the commit through the PR in step 4. Staging from main leaves that commit
#    sitting on your local main, one ahead of origin, where it must never be pushed;
#    branching first means there is nothing to clean up afterwards.
git checkout -b release/vX.Y.Z

# 1b. Adopt the editor, if it has moved. THIS release is the only place the pin moves
#     (docs/archive/NVIM-SPLIT-PROPOSAL.md §7(3)), so a behind nvim.lock is a thing to DO here, not a
#     reason to hold the release. `make check-nvim` names the newest release; pass it to
#     --ref. nvim/ and nvim.lock land in ONE commit, or audit §9q reds the window between
#     them. Skip the whole step when the pin is already current.
make check-nvim                     # exits 2 and prints the target tag when behind
scripts/sync-nvim.sh --ref vN.N.N   # stages both paths; commits nothing
git commit -m "chore(nvim): vendor dotfiles-nvim vN.N.N" -- nvim nvim.lock

# 2. Stage the release (bumps core.version + promotes CHANGELOG [Unreleased], regenerates
#    the vendored CHANGELOG.recent.md digest, re-audits).
make release VERSION=X.Y.Z
git diff                            # sanity-check: THREE files. core.version, the CHANGELOG
                                    # heading — and CHANGELOG.recent.md, which is GENERATED.
                                    # Read the CHANGELOG hunk; the ~50 KB digest hunk beside
                                    # it is mechanical (audit §9e proves it matches).

# 3. Commit the release (re-audits). Creates NO TAG — that is deliberate, see below.
make tag

# 4. Land the release COMMIT via a PR (squash — see "Why the tag comes last" below).
#    No --no-follow-tags needed any more: step 3 creates no tag, so a plain push has
#    nothing to carry. (The flag was load-bearing only while a pre-merge tag existed.)
git push origin release/vX.Y.Z
gh pr create --base main --head release/vX.Y.Z --title "release vX.Y.Z"
#    ... review, let CI go green, then "Squash and merge" ...

# 5. After the PR merges, publish the tags. `make publish` refuses unless origin/main
#    actually carries this core.version, so it cannot tag a release that has not landed.
#    It creates vX.Y.Z at the RELEASE COMMIT — the commit that set core.version to this
#    value, not origin/main's tip — force-moves the vN alias to the same commit, and pushes
#    both atomically. The distinction bites whenever main has advanced since the release
#    merged: core.version does not change again until the NEXT release, so "main carries
#    this version" stays true for every commit that lands afterwards, and tagging the tip
#    would sweep work still sitting under [Unreleased] into the release that release.yml
#    then describes from the [vX.Y.Z] section. `make publish` says so when it happens
#    ("origin/main has advanced N commit(s) since the release").
git checkout main && git pull --ff-only origin main
make publish
```

#### Why the tag comes last

`make tag` used to commit **and** tag in one step, leaving a local `vX.Y.Z` on a commit
that was not yet on `main`. That window is unsafe, and no amount of `--no-follow-tags`
discipline closes it: the flag governs *your* push, while the tag lives in shared `.git`
state that any other process can push.

It happened. During the v4.11.0 cut a concurrent session pushed its own branch with
`push.followTags` set, carried the release tag to origin, and fired `release.yml` +
`sync-fanout.yml` against an unmerged commit — publishing a Release and opening eight
vendor PRs across the fleet, all pointing at a commit that was never on `main`. Nothing
merged (`sync-fanout` opens PRs and never merges them, which is what made it recoverable),
but the version number had to be retired: release tags are immutable by ruleset, so
`v4.11.0` could not be re-pointed and the next release became `v4.11.1`.

So the invariant is structural now, not procedural:

> a `vX.Y.Z` tag only ever exists on a commit that is already on `origin/main`.

Phase 1 creates no tag, so there is nothing for a stray push to carry. Phase 2 proves
`origin/main` carries the version before it tags anything. This also makes the merge
method irrelevant to the tag — `make publish` tags `origin/main` whatever shape the merge
took, which is why the squash question below is a non-issue.

#### Abandoning a cut

If you stage a release and then change the version (a bump reclassified from MINOR to PATCH,
say), do **not** patch the branch in place — the branch name encodes the version and would
then lie. Restage instead. Since step 3 no longer creates a tag, the only artefact to undo
is the branch:

```bash
git checkout main                    # already clean — step 1 kept the cut off main entirely
git branch -D release/vX.Y.Z         # drop the staged release commit
```

There is deliberately **no `git tag -d` step**. Before `make publish` no `vX.Y.Z` exists
and `vN` still points where origin has it, so abandoning cannot leave a tag stranded on a
commit you just dropped — the failure the old recipe had to warn about (a plain
`git fetch --tags` only *updates* tags origin already knows, so a newly minted `vN` on a
MAJOR survived the fetch, pointing at a dead commit).

> **Exception — a `make publish` that failed part-way.** The sentence above covers
> abandoning *before* publish. `--publish` creates the immutable `vX.Y.Z` locally, then
> moves `vN`, then pushes both atomically; if it dies between the first and last of those,
> a local `vX.Y.Z` is left behind with **nothing pushed**. That is the safe side of the
> failure — no tag reached origin, so neither `release.yml` nor `sync-fanout.yml` fired.
>
> **Just re-run `make publish`.** The local leftover does not block the retry: the publish
> path checks only whether the tag exists **on origin**, and then force-creates the local
> tag with `git tag -fa`, overwriting the leftover. (The "tag already exists" guard that
> *does* consult a local tag belongs to phase 1, the commit path — not to `--publish`.)
>
> The check worth running first is about origin, not your clone:
>
> ```bash
> git ls-remote --tags origin 'refs/tags/vX.Y.Z'   # no output = never published, retry freely
> ```
>
> If that prints a SHA the release published: the tag is immutable, the version is spent,
> and the fix is a new patch release rather than a retry. Seen for real in v4.12.2, where
> the alias move aborted under `tag.gpgsign`
> ([#506](https://github.com/dotgibson/dotfiles-core/issues/506)).

If the release branch was already pushed and a PR opened, close the PR and delete the
remote branch too — `git push origin --delete release/vX.Y.Z`.

Nothing on origin needs unwinding as long as you have not run `make publish`: phase 1
creates no tag at all, so no Release was published and no fan-out fired. Confirm with
`git ls-remote --tags origin 'refs/tags/vX.Y.Z'` — empty is what you want. The abandoned
`release/vX.Y.Z` branch on origin is inert; delete it or leave it, the fleet ignores it.

**If that check is *not* empty**, the tag reached origin some other way — a hand-run
`git push --tags`, or a concurrent session pushing from this checkout with
`push.followTags = true` while a stray local tag existed. Then `release.yml` has already published a Release and
`sync-fanout.yml` has opened `core.lock` PRs across the fleet, and abandoning is no longer a
local matter: close the fan-out PRs first (that is the live risk — a merged one vendors a
bad commit), then retract the published Release.

Note the tag itself is probably **not** deletable: the tag ruleset blocks deletion and
force-push on `v*.*.*` with no bypass actors, which is the guarantee working as specified.
So the realistic recovery is to **retire the number** — mark the Release retracted and
de-list it, then cut the next patch version. That is what v4.11.0 → v4.11.1 was.

#### Step 5, by bump type — the moving `@vN` major alias

Reusable-workflow callers in the fleet pin to `@vN` by default (currently `@v7`), and step 5
is where that alias moves. A minority SHA-pin instead, and they split into two kinds that
behave very differently at release time — count them rather than trusting a number frozen
into this doc:

```bash
# SHA-pinned Core callers, per repo (0 = takes the moving @vN alias)
for r in $(grep -v '^#' scripts/os-repos.txt | grep .) dotfiles-Windows; do
  printf '%-20s %s\n' "$r" \
    "$(grep -rlE 'dotgibson/dotfiles-core/\.github/workflows/[^@]+@[0-9a-f]{40}' \
       "../$r/.github/workflows" 2>/dev/null | wc -l | tr -d ' ')"
done
```

- **SHA-pinned and inside the fan-out** — `dotfiles-MacBook` and `dotfiles-Defense` today.
  Since [#482](https://github.com/dotgibson/dotfiles-core/issues/482) `sync-core.sh` moves
  these pins in the same commit that stamps `core.lock`, so they need **no** hand bump. This
  is why the fleet App needs **Workflows: write** — their sync branches carry a
  `.github/workflows/*` change (`GITHUB-APP-AUTH.md`).
- **SHA-pinned and outside the fan-out** — `dotfiles-Windows`, which vendors no `core/` and
  so is absent from `scripts/os-repos.txt`. Nothing moves its pin; it is the one that must be
  bumped **by hand**. See the straggler note in §2.

What you do with the alias depends on the bump you chose in §1.0
(policy: `RELEASE-STRATEGY.md` §"Pinning reusable workflows"):

- **PATCH or MINOR** — the major number is unchanged, so `vN` stays the **same** alias. Step 5
  as written force-advances it to the new tip, and every caller pinned `@vN` picks the change
  up automatically on its next run. **No caller edits.** This auto-fan-out of guard/bootstrap
  fixes is the whole reason the alias moves.
- **MAJOR** — you are minting a **new** major, so step 5's alias is `vN+1`, created fresh at
  the **release commit** — not at the merged tip. **Leave `vN` frozen:** do *not* run the alias line against the outgoing
  major — advancing it would push the breaking change onto every caller still pinned `@vN`.
  Then bump the callers that should adopt the new major from `@vN` to `@vN+1` **by hand** —
  that fleet-wide `uses:` edit is the single intentional, reviewed change a MAJOR is meant to
  be, and it's tracked as part of rollout (§2), not this step.

  The v4→v5 cut is the worked example: `git tag -fa v5 v5.0.0^{commit} -m v5 && git push -f
  origin v5`, with `v4` left frozen at v4.19.0 and the callers moved `@v4` → `@v5` by hand.

  **Target the peeled release tag, never `origin/main`.** This line read `origin/main` until
  #467's cleanup found it, and it is the copyable one, so it is the one that does damage: if
  main has advanced since the release merged, it points `vN+1` at later unrelated work while
  the immutable `vN.0.0` points at the release — two refs for one release, disagreeing, and
  every caller pinned `@vN+1` follows the wrong one. `^{commit}` is required for the same
  reason `RELEASE-STRATEGY.md` gives: the release tags are annotated, so an unpeeled name
  resolves to the tag object and makes the alias a *nested* tag rather than the
  direct-to-commit ref `make publish` creates. You should not be typing this at all — it is
  the hand fallback for a `make publish` that could not run; `make publish` resolves the
  release commit itself (`scripts/tag-release.sh` :: `RELEASE_SHA`).

> `make publish` handles the alias itself, safely for either case: `tag-release.sh`
> derives it from the version (`MAJOR="v${VERSION%%.*}"`), so a MAJOR cut force-moves the
> **new** alias (creating it) and never touches the outgoing one. Both refs go up in one
> `--atomic` push, so the alias cannot be left stale behind a published `vX.Y.Z`. It does
> **not**, however, bump the fleet's callers from `@vN` to `@vN+1` — that hand edit is still
> yours on a MAJOR.

#### Cutting a MAJOR — the full cost list

The alias handling above is the *mechanical* difference between a major and a minor. It is
not the whole cost, and the rest is easy to discover one item at a time, late. This is the
one place they are gathered. The list came out of `docs/archive/V8-PROPOSAL.md` §7 — written for a major
that never happened, and kept because, in its own words, the costs *"belong to **any**
major, and the next one will need exactly this list."* Work it top to bottom.

1. **The `@vN` → `@vN+1` caller sweep — and it goes FIRST.** Bump every repo's `uses:` and
   merge that sweep **before** that repo's `core.lock` fan-out PR. §9n
   (`scripts/audit/80-fleet-claims.sh`) reads each sibling's live `uses:` and reds
   `make audit` until the sweep completes, so this one reports itself — but only where the
   fleet is cloned beside Core. Otherwise it records an environment SKIP and you are on
   your own. The two SHA-pinned-inside-the-fan-out repos need no hand bump (above).
2. **`dotfiles-Windows` is the one hand bump no gate catches.** It vendors no `core/`, is
   deliberately absent from `scripts/os-repos.txt`, and SHA-pins its `auto-tag` caller, so
   nothing advances it automatically and no audit section can see it. The cost of
   forgetting is recorded in [#805](https://github.com/dotgibson/dotfiles-core/issues/805):
   a full major behind, for five releases. Here "checked" has to mean a person looked.
3. **Core's own in-tree `vN` strings.** Three always-on gates key off `core.version`'s
   major, and all three go red the moment it bumps — **§8a** (`ref:` keys in Core's own
   workflows), **§8a-bis** (the copyable `@vN` caller examples in workflow headers) and
   **§8a-ter** (the first-vendor pin recipes in `ARCHITECTURE.md`, `VENDORING.md`,
   `PORTING-MATRIX.md`, `sync-core.sh` and `new-os-repo.sh`). Count them before you start,
   rather than trusting a number frozen into this doc — `docs/archive/V8-PROPOSAL.md` §7 said *"roughly
   thirty"* and was stale within a fortnight:

   ```bash
   # in-tree strings carrying the OUTGOING major (CHANGELOG excluded — it is history)
   N="$(cut -d. -f1 core.version)"
   grep -rnE "@v$N\b|ref: v$N\b" \
     --include='*.yml' --include='*.yaml' --include='*.md' --include='*.sh' . \
     | grep -v CHANGELOG | wc -l
   ```

4. **The ordering rule, when the vendored tree changes shape.** If the major changes what
   `core_lock_expected_tree` returns, the caller bump **must** precede the fan-out merge —
   otherwise the *outgoing* major's integrity verifier reports `TAMPERED` against an
   untouched tree and the fan-out PR cannot merge. That is not hypothetical; it is what
   `v6.0.0` did, and §2 writes it up in full. Item 1 already puts the sweep first, which is
   safe in both directions — this is why it is not optional.
5. **The fleet App's installation list is not in git.** A repo in `scripts/os-repos.txt`
   that the `dotgibson-fleet-sync` App cannot reach 403s at the *end* of a release, once
   the tag is already immutable — measured at `v7.9.0`, in
   [#1071](https://github.com/dotgibson/dotfiles-core/issues/1071). `make fleet-app-scope`
   is the probe; run it **before** the cut, not after.

Two costs this list deliberately does **not** carry, because they are conditional:
a **host re-bootstrap** is required only if the major adds or moves a linked overlay
(`v5.0.0` needed one; `v6.0.0` and `v7.0.0` did not), and the fifteen fan-out PRs land as a
consumer **minor** in each repo, reachable only by dispatch — §2 has both.

### What happens automatically after the tag

1. `release.yml` publishes the GitHub Release — the body is the curated `CHANGELOG.md`
   section for the tag (extracted with one awk pass), **not** git-cliff. (`make
   release-notes` is a separate git-cliff helper for manually *drafting* a body; it is
   not what CI publishes.)
2. `sync-fanout.yml` opens a `core.lock`-bump PR in every repo in `scripts/os-repos.txt`,
   each vendoring `vX.Y.Z` by materializing `core/` at that commit (#587). **It opens PRs, never merges.**
   (Requires the fleet GitHub App — the `FLEET_APP_CLIENT_ID` variable + `FLEET_APP_PRIVATE_KEY`
   secret, both org-level — installed on every target repo. There is no PAT fallback;
   see `GITHUB-APP-AUTH.md`. "Installed on every target repo" is now *checked* rather than
   assumed: the job preflights the App's reach against this run's targets before the first
   clone, and `make fleet-app-scope` / the weekly `fleet-app-scope.yml` ask the same question
   between releases. It was assumed once, and v7.9.0 403'd on the tenth push
   ([#1071](https://github.com/dotgibson/dotfiles-core/issues/1071)).)

Then continue to section 2 to roll it out.

> There is no one-step shortcut, deliberately. `make tag PUSH=1` used to tag and push
> together, but it tagged the **pre-merge** commit — the exact hazard the two-phase split
> exists to remove — so the flag was withdrawn and now fails with a pointer to `make publish`.

---

## 2. Roll a Core release out to the OS repos

The fan-out from section 1 leaves one open PR per OS repo. Roll them out **canary-first**,
never all at once (per `RELEASE-STRATEGY.md`).

**On a MAJOR, step 1 comes before any merge**, and that position is load-bearing — the
callout below is why. On a PATCH/MINOR there is no step 1: the moving `@vN` alias already
carried the change, so start at step 2.

1. **MAJOR only — bump every repo's `uses:` from `@vN` to `@vN+1`, and merge that
   sweep BEFORE its `core.lock` PR** (one PR per repo, or both changes in the same PR).
   This is the deliberate caller edit from §1.1 step 5.
2. Merge **`dotfiles-MacBook`** first (the canary). Let it bake — and note that "baked"
   means a real shell on a re-bootstrapped host, not a green PR: merging lands files,
   nothing more (step 4).
3. Then merge the remaining Linux/Role repos' `core.lock` PRs.
4. On each host, the change lands when you re-run `./bootstrap.sh` (or pull).

**Finding the stragglers for step 1 is checked, not remembered** — as of #804.
`audit-core.sh` **§9n** reads each sibling in `scripts/os-repos.txt` and reports any live
`uses: …/<file>@vN` whose major is not `core.version`'s, so `make audit` goes red until the
sweep is complete. Run it with the fleet cloned beside Core (it is an environment skip
otherwise, and `--require-siblings` reds that). A SHA pin is deliberately **not** judged —
see below.

`make fleet-drift` still won't surface stragglers, and it is worth knowing why so the two
are not confused: it compares each repo's recorded `core.lock` provenance against Core
(and `dotfiles-Windows`' `nvim.lock` against Core's own `nvim.lock`), not its workflow
`uses:` pins. Different axis, different gate.

§9n's scope has a blind spot worth knowing, and it is deliberate: **`dotfiles-Windows` is not
in `os-repos.txt`** (it
vendors no `core/`), and it SHA-pins its `auto-tag-call` caller on purpose rather than tracking
the moving `@vN` alias — so it is invisible to **§9n** AND unmoved by the alias. Widening the
gate to a repo the fleet list does not contain would put the list and the gate in
disagreement, so the list stays the one place scope lives and this one stays a hand check.
Check it on a major, and whenever an `auto-tag-call` change should reach it. #805 is what
that blind spot costs when it is not checked: a full major behind, for five releases.
Repos that SHA-pin *and* sit inside the fan-out (`dotfiles-MacBook`, `dotfiles-Defense`)
need no hand bump: since #482 `sync-core.sh` moves those pins in the same commit that
stamps `core.lock`. Only alias-pinned repos and Windows are yours.

> **WHY STEP 1 IS FIRST — the ordering trap this cost a release to learn.** Bumping the
> callers *after* merging the `core.lock` PRs is wrong whenever the new major changes the
> **shape** of a vendored `core/`, and #676 (the vendoring allowlist) is exactly such a major.
>
> The fan-out PR lands a **filtered** `core/` — 185 paths, not 285. But that repo's
> `core-integrity.yml` still says `@v5`, so its CI runs the **outgoing** major's integrity
> code, which expects `${core_sha}^{tree}` — the whole tree. It reports
> `TAMPERED (core/ edited since sync)` against a tree nobody touched, and the fan-out PR
> cannot merge. Measured, not theorised: the same vendored tree verifies `pristine` under
> the new code and `TAMPERED` under the old, and the only difference is which Core the
> verifier came from.
>
> `_sync_pin_workflows` cannot do it for you: it rewrites 40-hex SHA pins, and the fleet
> pins the moving major alias.
>
> **Step 1 is unconditional on a major even though the hazard is not**, because bump-first
> is safe in both directions and bump-after is safe in only one. The new major's workflows
> read an OLD vendored `core/` correctly: `core_vendor_effective_tree` derives the filter
> from the **pinned commit**, so a repo still on a pre-allowlist `core_sha` takes the
> whole-tree branch and verifies `pristine` under the new code exactly as it did under the
> old. Measured at v6.0.0 — the eight caller-bump PRs went green against `core/` still
> pinned at v5.5.0. So there is no case where bumping first costs anything, and one where
> bumping second strands the release.
>
> The general rule, so the reasoning survives the next one: *if the major changes what
> `core_lock_expected_tree` returns, the caller bump MUST precede the fan-out merge.*
> Rather than evaluate that mid-rollout, step 1 just always runs first.

If an OS-repo PR's `links-only` job fails on a **mirror timeout** (e.g. openSUSE's OSS
CDN), just re-run the job — the prep step retries automatically. A genuinely broken
prep still fails loud. `dotfiles-Windows` is **not** in the subtree fan-out — it has its
own release line (section 3).

### Cut a deliberate OS-repo minor or major

Merging the fan-out PR cuts each repo a **patch** automatically, and that is right for
most Core releases: from the consumer's side, a new Core is a maintenance bump. Two
situations are not patches, and neither one used to be reachable — every `auto-tag.yml`
in the fleet was push-triggered with no `bump`, so the *only* tag any repo could ever cut
was `X.Y.Z+1` (#696).

**Bump deliberately when the consumer's own contract moves:**

- **MINOR** — the repo gains something a host must re-bootstrap to get: a new file, a new
  symlink, a new `os.capabilities` key, a new installed package. **A Core MAJOR is
  normally a consumer MINOR** for exactly this reason — v5 gave every OS repo a new file
  and a new symlink and still produced nothing but `1.3.x`.
- **MAJOR** — a host that does nothing breaks, or the repo's own layout changes in a way
  a downstream (a role repo, a provisioning script) must adapt to.

**How.** Each repo's `auto-tag.yml` carries a `workflow_dispatch` with a `bump` choice:

**that repo → Actions → `auto-tag` → Run workflow → `bump: minor` (or `major`)**

**It cannot re-label a commit the push run already tagged, and it does not tag the commit
you have in mind unless that commit is `main`'s HEAD.** `auto-tag.sh` no-ops when `HEAD`
already carries a `vX.Y.Z` tag, and a `workflow_dispatch` runs against a *ref*, not a PR.
So neither obvious order does what it looks like:

- **Dispatch before the fan-out PR merges** — and it tags the **pre-merge** HEAD. The
  merge then creates a new, untagged commit whose own push run cuts a patch on top. You
  get `v1.4.0` on the commit *before* the change and `v1.4.1` on the change itself.
- **Dispatch after the merge** — and `HEAD` is already patch-tagged, so it no-ops.

**The procedure that works** uses the denylist this section just introduced. Because
docs-only commits are excluded from the trigger, they land on `main` **without cutting a
tag** — which leaves exactly the untagged HEAD a dispatch needs:

1. Merge the fan-out PR. Let its automatic patch settle (`v1.3.86`).
2. Land the CHANGELOG or release note for the deliberate bump. Docs-only, so no tag fires
   and `main`'s HEAD is now untagged.
3. Dispatch `bump: minor` on `main`. It tags that commit `v1.4.0`.

The minor therefore marks the release note rather than the code commit, which is the same
shape `dotfiles-Windows` §3b already has: a human promotes the CHANGELOG, and the tag goes
on the promotion. If you want the bump on the code commit itself, the push run would have
to receive it, and nothing wires that today — say so in the release notes rather than
pretending the tag landed somewhere it did not.

For a fleet-wide bump, that is fifteen dispatches. There is no fan-out button for it, on
purpose: a deliberate release is a judgment per repo, and the repos do not always deserve
the same one.

**`make fleet-release-triggers`** reports, per repo, whether its `auto-tag.yml` watches
anything beyond the vendored `core/` and whether that dispatch exists — the register that
keeps this reachable. `make fleet-drift` answers the different question of which repos lag
the latest released Core.

---

## 3. Cut a dotfiles-Windows release

`dotfiles-Windows` is standalone (no `core/` subtree, and it isn't vendored), so a release
**fans out to nothing** — but it **versions itself two ways**:

- **3a — automatic PATCH**, when a mirror-sync lands new `nvim/`/`starship/` content on `main`.
- **3b — a deliberate MINOR/MAJOR**, cut by a human for accumulated *host* work (the PowerShell
  profile & modules, Windows Terminal, the scoop/winget packages, `psmux`, the WSL bridge).

Because auto-tag's patch tags advance mechanically on every mirror-sync, the **tag line runs
ahead of the `CHANGELOG.md` headings** (e.g. tags at `v1.1.6` while the last `## [vX.Y.Z]`
heading is still `v1.1.0`). Host work only ever earns a patch from auto-tag until a human
promotes it — recognizing that moment, and reconciling the two lines, is what 3b is for.

### 3a. Automatic patch (mirror-sync)

Run in a clean `dotfiles-Windows` checkout (PowerShell):

```powershell
# 1. Vendor the shared assets. NOTE the two sources: since #1124 nvim/ comes from
#    dotgibson/dotfiles-nvim (a bare run pins that repo's newest release, and -Ref
#    takes an NVIM version), while starship/ still comes from Core.
.\nvim-sync.ps1                      # nvim/ @ dotfiles-nvim's newest release
.\starship-sync.ps1 -Ref vX.Y.Z      # starship/starship.toml @ Core vX.Y.Z

# 2. Review, then commit only if content actually moved. nvim/ and nvim.lock go in
#    ONE commit — a window where the tree moved and the pin did not reads as drift.
git diff nvim/ nvim.lock starship/
git add nvim nvim.lock starship/ ; git commit -m "sync vendored assets"

# 3. Land on main (PR -> merge if protected) — the push triggers auto-tag.yml.
```

After the push, `auto-tag.yml` sees the new `nvim/`/`starship/` content and PATCH-bumps
Windows' own tag + Release (delegating to Core's reusable `auto-tag-call.yml`, SHA-pinned
there rather than tracking the moving `@vN` alias — see the callout in §1.1 step 5). It is
idempotent (a no-op if HEAD is already tagged) and deliberately **skips** a
marker-only change, so a timestamp-only re-sync never cuts a spurious tag. For
`starship/` that is an explicit `!**/.core-ref` exclusion; for the editor it falls out
of the layout, since `nvim.lock` sits at the repo root and the trigger only watches
`nvim/**`.

You usually don't run the sync by hand: the **`nvim-sync` and `starship-sync` bots**
(weekly, Tuesdays 08:00 UTC, plus `workflow_dispatch`) open a PR when the editor's
release line or Core's `starship/` actually moved — merging that PR is the whole release. Run the scripts
manually only to pull a specific Core release immediately (e.g. right after cutting one).

### 3b. Deliberate minor/major (host work)

`auto-tag.yml` here **only ever produces a patch**, and it fires on pushes to `main` that
touch `nvim/`/`starship/` — **not** on a CHANGELOG commit or a tag push. Windows keeps the
push-only caller deliberately: unlike an OS repo, which now carries a `bump` dispatch (§2,
"Cut a deliberate OS-repo minor or major"), this repo's minor/major also has to promote a
curated `CHANGELOG.md` section that nothing but a human can write, and there is no
`release.yml` on this repo to publish it. So a minor/major is a **fully manual** flow that
nothing auto-publishes. Run in a clean checkout (PowerShell):

```powershell
# 1. Decide the version. The repo's own routines REPORT (they never tag):
#      /release-readiness  -> go/no-go + recommended SemVer (meaningful host work vs mechanical churn)
#      /release-notes      -> drafts the CHANGELOG entry from Conventional Commits
#    Breaking host change -> major; a feat/perf -> minor; only fix/chore/sync -> patch (let 3a handle it).

# 2. Refresh the package lock so the release ships current pins (also clears the open
#    package-freshness issue). The generator REBUILDS the lock from scratch:
.\packages\Update-PackageLock.ps1 -DryRun    # preview, writes nothing
.\packages\Update-PackageLock.ps1            # regenerate packages.lock.json
#    Gotcha: versions are resolved via `winget export`, which OMITS an installed app it can't
#    map to a winget source (even though `winget install`/`upgrade` still see it via ARP) — so
#    that app is DROPPED from the new lock, not carried over at its old pin. Confirm the real
#    version with `winget list --id <id>` and re-add its one pin line, or `winget uninstall`
#    then `winget install --id <id> -e` to register the source so future re-pins capture it.
git diff packages/packages.lock.json         # review only — it lands with the CHANGELOG in step 4

# 3. Promote the CHANGELOG: move [Unreleased] under `## [vX.Y.Z] - <today>`, open a fresh
#    empty [Unreleased] above it, and curate the prose (surface behavior changes loudly, e.g.
#    the psmux warm/destroy-unattached flip). Do NOT fold a real nvim/starship sync into this
#    release: merging a sync fires auto-tag (3a) and publishes an intervening PATCH tag/Release
#    that races the manual tag below. If you need the latest Core assets, land them as a
#    separate 3a PR FIRST, let that auto-patch settle, then cut this release touching only
#    CHANGELOG.md + packages.lock.json.

# 4. Land the CHANGELOG + lock on main via PR (main is protected). Base the branch on the
#    LATEST origin/main so a stale checkout can't drop current commits or pull in unrelated
#    ones — `git switch -c` carries the working-tree edits from steps 2-3 forward:
git fetch origin
git switch -c release/vX.Y.Z origin/main
git add CHANGELOG.md packages/packages.lock.json
git commit -m "release vX.Y.Z"
git push -u origin release/vX.Y.Z
gh pr create --base main --head release/vX.Y.Z --title "release vX.Y.Z"
#    ... review, let CI go green, then MERGE ...

# 5. Cut the tag + Release BY HAND — auto-tag won't. The version must also clear the drifted
#    tag floor (if tags are at v1.1.6, the next deliberate tag is >= v1.1.7; a minor like
#    v1.2.0 clears it):
git fetch origin
git tag -a vX.Y.Z origin/main -m vX.Y.Z
git push origin vX.Y.Z
#    save the new CHANGELOG section to notes.md, then pass it via a FILE — the CHANGELOG's
#    backticks/quotes would be reinterpreted inside a double-quoted inline `--notes "..."` arg:
gh release create vX.Y.Z --title vX.Y.Z --notes-file notes.md
```

Then close the `release-readiness` / `release-notes` tracking issues for the cut version.

---

## 4. Cut an htpx release

Run in a clean `htpx` checkout. htpx versions itself from its `CHANGELOG.md`.

**Which bump?** htpx is a content corpus, so read SemVer as impact on its consumers —
`dotfiles-Offense` (which regenerates the marked `hacktheplanet` / `PURPLE-TEAM.md` blocks from
the entries via `gen-views.sh`, drift-gated by `companion.yml`) and anyone browsing with the
`htpx` picker:

- **PATCH** — an existing entry is corrected in place: a fixed or retargeted detection, a
  metadata/typo fix, a tightened query. No new entries, no format change. (The v2.4.0
  `### Changed` "asrep-probing-4771 retargeted" line is patch-shaped work.)
- **MINOR** — the corpus **grows** backward-compatibly: new red↔blue pairs, a new unpaired
  entry, a new tactic/technique covered. (v2.4.0's "+2 pairs, +1 recon entry" = minor.)
- **MAJOR** — a change Offense's regeneration or the `htpx` picker must **adapt** to: the entry
  frontmatter / `{{slot}}` format, the `gen-views.sh` marker contract, or the
  `entries/red|blue/` layout. These break the `companion.yml` drift-gate until Offense re-syncs,
  so flag them loudly.

```bash
git checkout main && git fetch origin && git pull --ff-only origin main
```

1. Edit `CHANGELOG.md`: move the `[Unreleased]` entries under a new dated heading and
   open a fresh empty `[Unreleased]` above it:

   ```text
   ## [Unreleased]

   ## [vX.Y.Z] - YYYY-MM-DD
   ### Fixed
   - ... (the entries that were under [Unreleased])
   ```

2. Land the bump on `main` (PR -> merge, like any change):

   ```bash
   git checkout -b release/vX.Y.Z
   git commit -am "docs(changelog): release vX.Y.Z"
   git push -u origin release/vX.Y.Z
   gh pr create --base main --head release/vX.Y.Z --title "release vX.Y.Z"
   #    ... merge ...
   ```

3. The push to `main` triggers `auto-tag.yml`, which tags `vX.Y.Z` and publishes the
   Release. `sync-fanout.yml` then opens a `chore(companion): sync htpx -> vX.Y.Z` PR
   against `dotfiles-Offense` (bumps `companion.lock` only — never `core.lock`).
4. Review and merge that dotfiles-Offense PR.

Requires the org-level `FLEET_APP_CLIENT_ID` variable + `FLEET_APP_PRIVATE_KEY` secret to be
visible to **htpx**, so its workflow can mint a token whose installation includes
`dotfiles-Offense`. The App needs **no access to htpx itself** — htpx is read with the
built-in token — so do not add it to the installation on that account. There is no PAT
fallback: see `GITHUB-APP-AUTH.md`.

### Backfill an already-released tag

The automatic fan-out resolves the tag from the **commit that triggered it**. To fan out
a tag whose release happened earlier (or whose fan-out failed at the time), use the manual
path instead of a re-run:

**Actions -> `sync-fanout` -> Run workflow -> `tag: vX.Y.Z`**

That path takes the tag from the input rather than from HEAD, so it works regardless of
where `main` is now.

## 5. Cut a dotfiles-nvim release

Run in a clean [`dotfiles-nvim`](https://github.com/dotgibson/dotfiles-nvim) checkout. It
owns the editor and versions itself, Core-style, from its own `vX.Y.Z` tags — Core stopped
authoring `nvim/` in
[#1123](https://github.com/dotgibson/dotfiles-core/issues/1123) and now vendors it.

**Which bump?** Read SemVer as impact on the two consumers — `dotfiles-core` (which pins the
release in `nvim.lock` and fans the tree onward inside `core/`) and `dotfiles-Windows`
(which pins it in an `nvim.lock` of its own and skips Core entirely):

- **PATCH** — a plugin-pin roll with no behaviour change, a keymap or option fix, a lint fix.
  The overwhelming majority of editor releases.
- **MINOR** — a new plugin, LSP server or keymap; anything a user would notice but that
  needs nothing of the consumers.
- **MAJOR** — a change a **consumer** must adapt to: a new floor for the Neovim binary or a
  system dependency (`tree-sitter-cli`, a compiler), or a change to the layout Core's
  `core.manifest` entry and `blib_link_core`'s symlink target assume. A Neovim-floor bump is
  the one that bites hardest — it lands in `PORTING-MATRIX.md`'s footnote ³³ as a packaging
  problem across the whole fleet, so flag it loudly.

Cut it there, then adopt it here. **Nothing is automatic**, and that is the design:

1. In `dotfiles-nvim`, cut and publish the release per that repo's own runbook. Its gate
   installs the committed plugin pins, starts Neovim and runs `:checkhealth` — the checks
   Core structurally cannot run.
2. **Core adopts at its own pace.** The pin moves **with a Core release and nowhere else**
   (`docs/archive/NVIM-SPLIT-PROPOSAL.md` §7(3)): adopting every editor release would reimport exactly
   the churn the extraction removed. So there is no bump PR — the bump is step 1b of §1.1
   above, run by whoever cuts the Core release.
3. **`dotfiles-Windows` adopts weekly**, by bot. Its `nvim-sync` job (Tuesdays 08:00 UTC,
   plus `workflow_dispatch`) opens a PR when the editor's release line moves; merging it is
   the whole release, and `auto-tag.yml` patch-bumps that repo (§3a). Windows therefore runs
   **ahead** of Core's pin most weeks, which `fleet-drift.sh` reports as a note rather than
   drift.
4. Nothing needs to happen for the other fifteen repos. They receive the editor inside `core/`
   on the next Core fan-out, like any other manifest content.

**Noticing that the pin has stopped moving** is Core's half, and it is report-only:

```bash
make check-nvim   # how many dotfiles-nvim releases is nvim.lock behind? (no writes, no PR)
```

`freshness.yml`'s `nvim-pin` job runs exactly that weekly (Mondays 06:00 UTC) and reds the
job on a stale pin without opening anything. It needs no App token and no Neovim — it
compares tags — so a release here requires no fan-out credential at all, unlike §1 and §4.

---

## 6. Before relying on a new cross-repo workflow

Cross-repo workflows (`sync-fanout`, anything that clones/pushes/PRs another repo) only
take effect once on the **default branch** — GitHub reads `workflow_run` / `workflow_dispatch`
triggers from `main`, never from a feature branch. So they cannot be exercised by PR CI,
and bugs in them surface only at a real release.

After merging a new or changed cross-repo workflow, **dry-run it before depending on it**:

1. Trigger it manually against a **past** tag: Actions -> the workflow -> Run workflow ->
   `tag: <an-already-released-version>`.
2. Confirm it does the right thing (opens the expected PR, touches only the expected
   files). Close the dry-run PR if one was opened.
3. Only then cut the next real release that relies on it.

This catches the auth-scope, argument, and resolve-path bugs that PR CI cannot see.

---

## 7. Try a release on a test VM

For a distro nobody has a physical machine for. List the VMs in `~/.config/dotfiles/test-vms`
(`scripts/test-vm.sh --help` has the format), then:

```bash
./scripts/test-vm.sh try fedora v7.22.1 --reset             # a released version, from a known state
./scripts/test-vm.sh try fedora main --core fix/my-branch   # Core before it is released
```

`--reset` loses everything on the VM since its `ready` snapshot. `test-vm.sh save fedora` makes
or replaces that snapshot.

---

## 8. Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| `tag-release.sh: tag vX.Y.Z already exists` | re-running a finished release | bump `core.version`, or delete the tag to re-cut |
| fan-out PR's `links-only` fails on `curl error 28` / `No provider of 'zsh'` | distro mirror timeout | re-run the job (prep retries 5x); not a code defect |
| `sync-fanout` skips with `'' is not a clean vX.Y.Z release tag` | triggered from a commit with no tag on it | use the manual backfill (section 4) with `tag: vX.Y.Z` |
| fan-out fails `could not read Username for 'https://github.com'` | a git op reading a private repo without auth | the read must be authenticated (built-in token for own repo, the minted App token for cross-repo) |
| fan-out aborts `core.lock differs ...` | an htpx sync touched Core | by design — htpx fan-out must never change `core.lock`; investigate the sync |
| fan-out pushed 9 of 10 and failed `Permission to dotgibson/<repo>.git denied to dotgibson-fleet-sync[bot]` / `403` | that repo is in `scripts/os-repos.txt` but **not** in the App's installation, whose `repository_selection` is `selected` (#1071) | Organization settings → GitHub Apps → `dotgibson-fleet-sync` → Configure → Repository access → add the repo (needs an **Organization Owner**). Confirm with `make fleet-app-scope`, then re-run the fan-out for that repo alone via `repos:`. Since #1071 the job preflights this and names the repo before cloning |
| `make tag` refuses: `no '## [vX.Y.Z]' heading` | `make release` wasn't run | run `make release VERSION=X.Y.Z` first |
| staged a release with `make release` but want to hold off (add more commits first) | changed your mind before committing | `make release` only edits two files (no commit, no tag), so `git checkout -- core.version CHANGELOG.md` fully undoes it — restoring the single `[Unreleased]` so later commits append to it. If you *also* ran `make tag`, use §1.1 ["Abandoning a cut"](#abandoning-a-cut) — dropping the branch is the whole recipe now, since phase 1 creates no tag |

For the policy behind all of this — cadence, canary order, why only Core is versioned —
see `RELEASE-STRATEGY.md`.
