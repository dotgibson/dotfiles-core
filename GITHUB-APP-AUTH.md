# Fleet auth: how the cross-repo GitHub App works

**This file is the live reference.** It describes the auth the fleet runs *today*, and
the two things you actually need it for: **adding a consumer**, and **recovering when
the App is not working**.

The migration that produced this — retiring two long-lived PATs (G2) — is a finished
piece of history and lives in [`docs/archive/GITHUB-APP-MIGRATION.md`](docs/archive/GITHUB-APP-MIGRATION.md). It is
a frozen record, not a template: the patterns it prescribes reference secrets that no
longer exist. Nothing here depends on reading it.

> **Why the split (#683).** These two concerns used to share one file, and they drifted
> apart: the top said both PATs were deleted, and a paragraph 157 lines down — inside a
> *migration* heading — said one was "still present", with the recovery procedure buried
> under it. An operator reaching for recovery during an incident had to read a historical
> runbook to find it, and what they found was wrong. Live and historical are separated so
> that a stale sentence in the record cannot masquerade as an operational instruction.

## What the fleet runs today

Every cross-repo write mints a **GitHub App installation token at run time**, expiring in
about an hour. **There are no long-lived PATs anywhere in the fleet, and no fallback behind
the App.**

**Two scoping shapes, and the difference is the real authorization boundary:**

- Most jobs pass `repositories:` and get a token good for **only that target** — the
  `notify-web` dispatch is scoped to `dotfiles-web`, and nothing else.
- **`sync-fanout.yml` and `fleet-app-scope.yml` deliberately omit it**, so their tokens
  cover the App's **entire installation** — every OS repo, `dotfiles-Offense`,
  `dotfiles-web` and `dotfiles-core`. That is intentional: hardcoding the fleet in the
  fan-out would be a second copy of `scripts/os-repos.txt` that could drift and 403 a
  newly-added repo, so the installation list stays the one place scope lives. The trade is
  a broader token for those jobs, and it is why the install list should stay minimal.
  (`fleet-app-scope.yml` omits it for a second reason: a token scoped to the repos it was
  about to ask about would be the question answering itself.)

  **Making the install list authoritative did not make it correct.** That reasoning holds —
  and the 403 it set out to prevent happened anyway, on v7.9.0, because nothing compared
  the list to `scripts/os-repos.txt`
  ([#1071](https://github.com/dotgibson/dotfiles-core/issues/1071)). One place for scope is
  the right design; it just needs a gate, which is the section below.

**Both shapes now scope *verbs* too, and they are independent axes.** `repositories:`
bounds **where** a token works; `permission-*` bounds **what** it may do there. Until #830
no consumer passed the second, so a minted token carried the installation's **full** grant
set — Contents + Pull requests + Workflows write — on whatever repositories it covered,
however little the job needed. That was the one dimension the App migration did not narrow,
and it is the question [`docs/archive/GITHUB-APP-MIGRATION.md`](docs/archive/GITHUB-APP-MIGRATION.md) defers to this
section to answer. It is now narrowed, per mint:

| Consumer | Reach | Verbs |
| --- | --- | --- |
| `notify-web-call.yml`, `notify-web.yml` | `dotfiles-web` | `contents: write` — all `POST /repos/…/dispatches` needs |
| `sync-fanout.yml` | the whole installation, deliberately | `contents` + `pull-requests` + `workflows: write`, + `metadata: read` for its install-reach preflight |
| `fleet-app-scope.yml` | the whole installation, deliberately | `metadata: read` — it reads a repository list and must hold no write verb to do it |
| `freshness.yml` (×3) | this repository (no `owner:`/`repositories:`) | `contents` + `pull-requests: write` |
| `dotfiles-Windows`' `vendor-sync.yml` (nvim, starship and theme rows) | that repository (no `owner:`/`repositories:`) | `contents` + `pull-requests: write` |
| `dotfiles-nvim`'s `freshness.yml` | that repository (no `owner:`/`repositories:`) | `contents` + `pull-requests: write` |

`sync-fanout.yml` is the one that keeps **Workflows: write**, and it is load-bearing rather
than cautious: a sync branch can carry `.github/workflows/*` pin moves, and GitHub refuses
the **whole** push without it. `freshness.yml` deliberately does **not** take it — a pin
bump touches `zsh/` only — the editor's own pins moved to `dotfiles-nvim`, and
`nvim/lazy-lock.json` here is vendored and gate-protected — never workflows, and if that ever changes the
push fails loudly rather than the token having quietly been able to rewrite CI all along.
The three `dotfiles-Windows` sync bots decline it for the same reason and on the same
evidence: they write `nvim/`, `starship/starship.toml` and `theme/`, so a branch of theirs
that ever carried a workflow change would fail at the push rather than succeed unnoticed.

**Under-scoping fails loudly, which is the failure mode to prefer.** A missing verb is a
403 at the call site, not a silent downgrade — so the risk of narrowing is a red job, while
the risk of not narrowing is a token that can rewrite another repo's workflows because
nobody got round to it.

Two settings make it work, both at the **organization** level:

| Name | Kind | What it is |
| --- | --- | --- |
| `FLEET_APP_CLIENT_ID` | variable | the App's **Client ID** — not its App ID, which is a different value on the same settings page and is what `create-github-app-token`'s deprecated `app-id` input took (#831). A *variable*, not a secret — it is not sensitive (the Client ID is readable by anyone from `gh api /apps/dotgibson-fleet-sync`), and variables are readable in a job `if:`, which is how the mint step gates itself |
| `FLEET_APP_PRIVATE_KEY` | secret | the App's `.pem`, in full, including the `-----BEGIN/END-----` lines |

> **Deletion verified 2026-09-01** (#683). `FLEET_SYNC_TOKEN` and `WEBHOOK_SECRET` are
> absent from **all twelve fleet repos**, at repo *and* org scope; the only org secrets
> the fleet can see are `FLEET_APP_PRIVATE_KEY` and `CLAUDE_CODE_OAUTH_TOKEN`. Re-check
> rather than trusting this line — it is a fact about live infrastructure, and the reason
> this file exists is that such a line once went stale:
>
> ```sh
> gh api repos/dotgibson/<repo>/actions/secrets              --jq '.secrets[].name'
> gh api repos/dotgibson/<repo>/actions/organization-secrets --jq '.secrets[].name'
> ```
>
> Needs an admin token, or an empty listing is a permissions artefact rather than a fact.
>
> **`FLEET_APP_ID` is retired, not yet deleted (#831).** It held the App ID, which no
> consumer *here* reads any more — every mint passes `client-id` with `FLEET_APP_CLIENT_ID`.
> It still has readers until three things land, and the variable must outlive all of them:
> the reusable `notify-web-call.yml` at the **`@v7` alias** the nine OS-repo callers pin
> (they execute the old `if:` guard until the next release advances the alias — see
> `RELEASE-RUNBOOK.md` §1.1 step 5), `htpx`'s `sync-fanout.yml`, and `dotfiles-Windows`'
> inline `notify-web.yml`. Derive the list rather than trusting this one, then delete the
> org variable once it is empty:
>
> ```sh
> grep -rln 'FLEET_APP_ID' ../*/.github/workflows/          # any reader, any repo
> git ls-remote --tags origin 'refs/tags/v7' | cut -f1      # is the alias past #831?
> ```
>
> Deleting it early does not break the mint here — nothing here reads it — but it silently
> skips the mint in every reader the grep still returns, which for a fan-out is a red
> preflight and for a dispatch is a `::warning::` nobody sees.

## The permissions the App must hold

Least privilege — grant only these, and nothing else:

- **Contents: Read and write** — the `git push` of the sync branch, and the
  `repository_dispatch` POST, both require it.
- **Pull requests: Read and write** — `gh pr create` for the fan-out PRs.
- **Workflows: Read and write** — since
  [#482](https://github.com/dotgibson/dotfiles-core/issues/482) the fan-out moves each
  repo's reusable-workflow SHA pins in the same commit that stamps `core.lock`, so the
  sync branch can contain `.github/workflows/*` changes. GitHub refuses **any** push from
  an App that touches a workflow file without this grant — `Contents: write` is not
  enough — and it refuses the whole push, not just that file.
- Everything else: **No access**.

**Plus `Metadata: read` — which is not a choice and not an oversight above.** GitHub grants
it mandatorily to any App holding a repository permission and offers no way to switch it
off, so the installation API answers with **four** permissions where this list names three.
It matters twice: `scripts/fleet-app-scope.sh` asserts the grant set *exactly*, and
`GET /installation/repositories` — the call that reads which repos the App can reach — spends
precisely this verb.

A narrowed mint **keeps** it: run 35130825192 read that endpoint with a token minted for
`contents` + `pull-requests` + `workflows` alone, so `permission-*` narrowing does not strip
the mandatory grant. `sync-fanout.yml` and `fleet-app-scope.yml` name
`permission-metadata: read` regardless — a verb a token happens to carry because of how the
action narrows is not a promise, and this file asks every mint to say what it spends.

> **Workflows: write is not optional, even though only some repos need it.** Only repos
> that SHA-pin a Core caller (`dotfiles-MacBook`, `dotfiles-Defense`) ever have a workflow
> file in their sync branch — but the permission is a property of the **App**, not of a
> repo, so without it those repos fail every fan-out. Not hypothetical: the v4.12.1
> fan-out was refused on `dotfiles-MacBook` with *"refusing to allow a GitHub App to
> create or update workflow `.github/workflows/auto-tag.yml` without `workflows`
> permission"*.
>
> **It is also load-bearing with no safety net.** Since the PATs were deleted there is
> nothing behind this grant: a fan-out that loses it fails outright.
>
> **Changing permissions on an existing App requires the installation to accept them.**
> GitHub emails the owner a review request; until it is approved the token is still minted
> with the OLD permission set and the pushes keep failing with the same message. After
> approving, confirm on the App's **Install App → ⚙ → Permissions** page rather than
> assuming the edit took.

The App has **no webhook** (it only mints tokens), so there are no "recent deliveries" to
consult when debugging — and minting a token via the REST API generates none regardless.
The repo/org **audit log** is where a minted token's actions show up.

## Re-creating or re-keying the App

The App already exists; this is here for the two cases that need it — **rotating the
private key**, and re-creating the App if it is ever lost.

Registered under **GitHub → Settings → Developer settings → GitHub Apps** as
`dotgibson-fleet-sync` (any unique name), homepage set to the org URL (unused, but the
field is required), **Webhook → Active unchecked** (it only mints tokens and receives no
events), and **Where can this App be installed? → Only on this account.**

**The private key is the credential.** Under the App's **Private keys**, *Generate a
private key* downloads a `.pem`; its full contents — including the `-----BEGIN/END-----`
lines — become `FLEET_APP_PRIVATE_KEY`. **Store the `.pem` in a password manager and delete
the download.** Generating a new key does not revoke the old one: delete the superseded key
on the App's page, or rotation leaves two valid credentials.

The **Client ID** is on the same page and becomes `FLEET_APP_CLIENT_ID`. The **App ID** sits
beside it and is **not** the value to collect: `create-github-app-token` deprecated its `app-id`
input in favour of `client-id` (#831), and the two are different values. GitHub accepts either
as the JWT issuer today and recommends the Client ID, so the wrong one may still mint — which is
exactly why the variable is named for the value it holds: a name that says which one is in it
is the only thing stopping the two from drifting apart. The Client ID is not sensitive —
`gh api /apps/dotgibson-fleet-sync --jq .client_id` returns it to anyone — which is why it is a
variable and can be read in a step `if:`.

## Where the App is installed

Installed on **`dotgibson`**, on the repos something actually writes to — plus three
exceptions, which are there for their own **self-PRs** rather than for a cross-repo write:

- **The Core-vendoring OS repos** (`scripts/os-repos.txt`) **and `dotfiles-Offense`** —
  targets of `dotfiles-core`'s fan-out. `htpx`'s companion fan-out targets
  **`dotfiles-Offense` only**, not the rest of that group.
- **`dotfiles-web`** — two dependencies, not one. It is the target of the `notify-web`
  dispatch, *and* its own `fleet-sync.yml` mints a repo-scoped token to author its refresh
  PR, so that PR's CI runs (a PR opened by `GITHUB_TOKEN` is held at `action_required`).
  That second one degrades rather than fails: without the mint it falls back to
  `GITHUB_TOKEN` and the PR still opens, but needs a human nudge before CI runs. An
  operator debugging "the refresh PR is stuck awaiting approval" is looking at this
  install.
- **`dotfiles-core`** — the exception, and **not** a cross-repo write: it is for Core's own
  **self-PRs**. `freshness.yml` opens a pin-bump PR *in Core*, and a PR opened by
  `GITHUB_TOKEN` has its CI held at `action_required` (GitHub's recursion guard).
  Installing the App here lets freshness open that PR as the App bot, so its CI runs
  without a manual "Approve and run".
- **`dotfiles-Windows`** — the second exception, and for exactly the reason above it. This
  section used to say the App should *not* be installed here: it vendors no `core/`, is
  absent from `scripts/os-repos.txt`, and is not a fan-out target, since its nvim mirror is
  `nvim-sync.ps1` run on the host (`RELEASE-RUNBOOK.md` §3b). That reasoning was right about
  the **fan-out** and wrong about the **repo**. Its three weekly sync bots — `nvim-sync.yml`,
  `starship-sync.yml`, `theme-sync.yml` — opened their PRs with `GITHUB_TOKEN`, so the
  recursion guard meant `ci.yml` never fired, no required context ever arrived, and every
  sync PR sat `BLOCKED` until a human closed and reopened it (dotgibson/dotfiles-Windows#265;
  #260 and #264 were both unblocked that way). Each bot now mints a repo-scoped token in the
  same shape `freshness.yml` uses (dotgibson/dotfiles-Windows#268), so its PR is App-authored
  and its CI runs unattended. **Removing this install would take those three bots back to
  weekly manual reopens** — and because they degrade rather than fail, the only symptom would
  be sync PRs quietly going `BLOCKED` again.
- **`dotfiles-nvim`** — the third exception, the same shape as the second. Its weekly
  `freshness.yml` opens the plugin-lock refresh PR, and has minted a repo-scoped token for
  it since it was extracted (#1123) — but nothing here registered the install, and the
  org secret was never shared with it, so the mint step skipped on `HAS_APP_KEY: false`
  and every refresh PR opened as `github-actions[bot]`. Its six required contexts never
  arrived and dotgibson/dotfiles-nvim#16 sat `BLOCKED` with a green run behind it, exactly
  as dotfiles-Windows#265 had. **Removing this install, or un-sharing the key, takes the
  refresh PR back to a manual close-and-reopen** — and the bot now says so by going red.

The App does **not** need installing on the *source* repos that only mint (`htpx`, and
`dotfiles-core` for its *fan-out* minting) — a minted token's reach is decided by the
installation on the *other* repos. `htpx` in particular is read with the built-in token,
so do not add it.

So the fourteen repos above are the whole list, and a token minted for this installation
carries `contents` + `workflows: write` — which is the cost of every repo added to it that
nothing writes to. That cost is why the `dotfiles-Windows` bullet above argues its case
rather than resting on the install already existing: this list is the answer an Org Owner
acts on, and until dotgibson/dotfiles-Windows#268 the honest answer there was "remove it".

### A new fleet repo is TWO registrations, and only one of them is in git

The installation is `repository_selection=selected`, so adding a repo to
`scripts/os-repos.txt` registers it with every fleet gate **except this one**. Its list
cannot be read with an ordinary credential — `GET /installation/repositories` refuses a user
PAT outright ("You must authenticate with an access token authorized to a GitHub App") — so
only a job that has already minted the App token can ask. Two now do.

That gap shipped once: `dotfiles-NixOS` joined the fleet in #1064, and the v7.9.0 fan-out
cloned, audited and synced all ten repos before failing on the tenth push with
`Permission to dotgibson/dotfiles-NixOS.git denied to dotgibson-fleet-sync[bot]` (#1071).

**Then it shipped again, on the other kind of install — so read the rule as being about
this whole list, not about fan-out targets.** `dotfiles-Windows` holds the App for its own
self-PRs, and when dotgibson/dotfiles-Windows#268 made that load-bearing, the git half
landed here in dotfiles-core#1111 — the bullet above, and `EXTRA_REPOS` — while the org
half was never done at all. Nothing 403'd, because nothing pushes there: the mint *inside*
that repo answered `404` on `/repos/dotgibson/dotfiles-Windows/installation`, its three
sync bots fell back to `GITHUB_TOKEN` under `continue-on-error`, and their runs stayed
**green** while their PRs went back to sitting `BLOCKED`. The weekly register was the only
thing that saw it, in dotfiles-core#1116.

**A self-PR repo has a third registration, and nothing in this section can see it.** The
mint needs `FLEET_APP_PRIVATE_KEY`, an org secret shared with *selected* repositories
(that scope is the requirement, see the migration steps below). Share it with every repo
above but one and that one's bots never mint: `HAS_APP_KEY` reads `false`, the mint step
is skipped rather than failed, and the register below stays green because the install is
there. That is how dotgibson/dotfiles-nvim#16 sat `BLOCKED` with every row here correct.
Which repos can read an org secret is answerable only by an org admin, so instead of a
check that cannot run, the bot itself ends with a step that fails the run when its PR was
not App-authored, naming which half was missing. Its PR still opens; the red run is the
report. **Three bots carry that step today:** Core's `freshness.yml` (both PR jobs),
dotfiles-nvim's `freshness.yml` (dotgibson/dotfiles-nvim#18) and dotfiles-Windows'
`vendor-sync.yml` (all three rows; it replaced `nvim-sync.yml`, `starship-sync.yml` and
`theme-sync.yml` in dotgibson/dotfiles-Windows#304). dotfiles-web's `fleet-sync.yml` still
falls back silently, so a key un-shared from that repo is still seen by nothing; it needs the
same step, and so does any new self-PR bot.

**Which is why the org half goes FIRST.** Either order leaves the register red for a
while — a repo installed before this list names it is an EXTRA row, surplus reach the
fleet has not justified yet. Only one of the two orders leaves real machinery broken
meanwhile, and in the self-PR case it breaks it silently.

**So this list is checked, not just asserted** — `scripts/fleet-app-scope.sh`, the
App-installation register. It derives the expected set the same way every other fleet gate
derives the fleet (`scripts/os-repos.txt` through `load_os_repos`, plus the three
exceptions named above, which `scripts/test/90-policy-gates.sh` holds to this section),
then asks GitHub what the installation actually covers and reports both directions: a repo
this list expects that the App cannot reach — naming which kind, because a fan-out target
and a self-PR install fail differently — and a repo installed that nothing writes to.
Fourteen repos, at the time of writing.

It runs in three places, because the two halves of the question are readable from opposite
environments:

| Where | Half it can read | Why not the other |
| --- | --- | --- |
| `make fleet-app-scope` (a maintainer box) | **grant** — is the installation there, un-suspended, holding exactly the verbs above? | no local environment can mint an installation token, so it cannot enumerate `selected` |
| `.github/workflows/fleet-app-scope.yml` (weekly) | **reach** — which repos does it cover? | `GET /orgs/<org>/installations` needs an org-admin user token; `GITHUB_TOKEN` cannot read it, an installation token cannot read it, and there is no PAT |
| `sync-fanout.yml` (preflight, per release) | **reach**, against that run's targets | same, and a blind preflight there warns rather than denying every repo its PR |

To check the scope without waiting for the Monday sweep — before cutting a release, or right
after adding a repo — either dispatch the register, or run the fan-out's preflights alone:

```sh
gh workflow run fleet-app-scope.yml
gh workflow run sync-fanout.yml -f tag=v7.9.0 -f check_only=true
```

So the **grant** half — the assertion that would catch the App quietly gaining
`Administration: write` — runs only when a human runs it. That is a documented blind spot,
not a covered one; closing it in CI would mean signing the App JWT from
`FLEET_APP_PRIVATE_KEY` by hand, since `create-github-app-token` does not expose it.

**Fixing a mismatch is an Organization Owner action.** Organization settings → GitHub Apps →
`dotgibson-fleet-sync` → Configure → Repository access. The REST equivalent
(`PUT /user/installations/{installation_id}/repositories/{repository_id}`) refuses for anyone
without owner rights — so no token in this repo, and no CI job, can do it.

## Adding a new consumer

Mint with the first-party **`actions/create-github-app-token`**, which — like every
external action — must be **pinned to a 40-hex commit SHA** (the modernization floor;
`actions/` is not the fleet's exempt owner). Resolve the SHA yourself; CI cannot reach the
Actions API to look it up:

```sh
gh api repos/actions/create-github-app-token/git/refs/tags/v3 --jq .object.sha
# (dereference to the commit if it returns an annotated-tag object)
```

**Match the fleet on the PIN** — every consumer is on **v3.2.0**
(`bcd2ba49218906704ab6c1aa796996da409d3eb1`) — unless you are deliberately moving the
fleet, in which case move them together.

> **One known gap — and it is one you must not copy.** Every consumer here now passes
> `client-id` with `FLEET_APP_CLIENT_ID` (#831) — `app-id` is deprecated at this pin, so do
> not reach for it, and do not reach for the retired `FLEET_APP_ID` either (the note under
> *What the fleet runs today* says when it can be deleted). The gap that remains:
>
> - **Scope the permissions.** Omitting `permission-*` gives the token the installation's
>   **full** grant set — Contents + Pull requests + Workflows write — on whatever
>   repositories it covers, however little the job needs. Every existing consumer now
>   scopes its verbs (#830, see the table under *What the fleet runs today*), so match
>   them: name the verbs your job actually uses and no more. Under-scoping is a 403 at the
>   call site, which is a better outcome than a token that can do more than the job.

Then, in the job:

```yaml
jobs:
  your-job:
    env:
      # A secret cannot be tested in a step `if:`, but an env DERIVED from a secret
      # comparison can — and it never exposes the key, since the value is just
      # 'true'/'false'. The mint below gates on this. Omit it and `env.HAS_APP_KEY` is
      # empty, the `if:` is false, and the mint is ALWAYS skipped.
      HAS_APP_KEY: ${{ secrets.FLEET_APP_PRIVATE_KEY != '' }}
    steps:
      # Gated on BOTH the variable and the key. Either one missing skips the step, and a
      # skipped mint has nothing to fall back to — the guard in the next step is what turns
      # that into a legible outcome instead of an opaque 401 later.
      - name: Mint a scoped installation token
        id: app
        if: vars.FLEET_APP_CLIENT_ID != '' && env.HAS_APP_KEY == 'true'
        uses: actions/create-github-app-token@<PIN-40-HEX-SHA> # vX.Y.Z
        with:
          client-id: ${{ vars.FLEET_APP_CLIENT_ID }} # NOT app-id — deprecated at our pin (#831)
          private-key: ${{ secrets.FLEET_APP_PRIVATE_KEY }}
          owner: ${{ github.repository_owner }}
          repositories: dotfiles-Offense # scope to the one target this job writes to
          # SCOPE THE PERMISSIONS TOO. `repositories:` narrows WHICH repos; it does not
          # narrow WHAT the token may do. Omit these and the token carries the
          # installation's FULL grant set — Contents + Pull requests + Workflows write —
          # on that repo, however little this job needs. Request only the verbs used:
          permission-contents: write
          # permission-pull-requests: write   # only if the job opens a PR
          # permission-workflows: write       # only if it pushes .github/workflows/*

      # Read the token inline in `env:` — never via $GITHUB_OUTPUT, where it can surface
      # in logs. A secret in `env` is masked. There is NO `|| secrets.…` fallback: the
      # PATs are gone, so an `||` here would only ever resolve to the empty string.
      - name: Do the cross-repo thing
        env:
          GH_TOKEN: ${{ steps.app.outputs.token }}
        run: |
          set -euo pipefail
          # THE GUARD. Pick ONE of these two and delete the other — an empty token here
          # otherwise surfaces as an opaque auth failure somewhere downstream.
          if [ -z "${GH_TOKEN:-}" ]; then
            # (a) this work can wait for the next run:
            echo "::warning::fleet App auth not configured here — skipping"; exit 0
            # (b) or it must not half-run:
            # echo "::error::no fleet token — refusing to continue"; exit 1
          fi
```

**Handle the two outcomes separately** — they are different failures and want different
responses:

- **No `FLEET_APP_CLIENT_ID`, or no key** → the mint step is **skipped** and the token is empty.
  Decide deliberately whether that is a clean no-op (a dispatch that can wait for the next
  push) or a hard error (a fan-out that must not half-run). Say which in the message, and
  name the missing credential rather than the App's behaviour.
- **The mint is attempted and the App cannot reach the target** → `create-github-app-token`
  **fails the step** and the job goes red before your code runs. You cannot catch this in a
  later guard, and you should not try to: a configured App that cannot reach its target is
  a misconfiguration, not something to swallow.

## One live constraint: the reusable's declared `WEBHOOK_SECRET` — discharged in v7

`notify-web-call.yml` **no longer declares** a `WEBHOOK_SECRET` secret input. The
declaration was removed in **v7.0.0**, which is the MAJOR this section had been waiting
for since #683 deleted the credential itself. Nothing read it before the removal and
nothing does now.

**The reasoning is kept, not deleted, because the recovery procedure below depends on
it.** Removing a declared secret is a breaking change to a published reusable-workflow
contract: a caller that passes a secret the reusable no longer declares fails workflow
validation before its own code runs. Two things made v7 the safe moment, and both had to
hold:

- **No caller was still passing it.** The nine OS-repo callers stopped at #819; verified
  again across all eleven fleet repos plus `htpx` immediately before the removal.
- **A MAJOR does not push the change onto existing callers.** Per `RELEASE-RUNBOOK.md`
  §1.1 a MAJOR mints `vN+1` and **leaves the outgoing alias frozen**, so `@v6` callers keep
  the contract they were published against — declaration included — and meet the removal
  only when they **explicitly adopt `@v7`**, the reviewed caller sweep in §2 step 1. On a
  PATCH or MINOR the alias advances in place and every tracker would have taken the change
  with no adoption step; that is the case this waited to avoid.

**If you are re-provisioning off the App**, the recovery procedure's step 4 is now the live
branch rather than a no-op: the declaration has to be restored before a caller can pass the
secret again, and the reversal's step 3 removes it once more afterwards.

## Recovery — re-provisioning off the App

**This is not a toggle, and unsetting `FLEET_APP_CLIENT_ID` does not restore service.** It
disables the mint, and with the PATs gone that means `sync-fanout.yml`'s preflight fails
the fan-out outright and the `notify-web` dispatch degrades to a `::warning::` naming the
missing credentials, then skips and exits 0.

**Fix the App first.** A failed mint is almost always the installation missing a repo, or
a **Workflows: write** change still awaiting approval. That is a minutes-long fix; the
procedure below is an hours-long one.

If you genuinely must run without the App, it is a deliberate **re-provisioning**. All
seven steps are ONE change — doing part of it looks like a rollback and does nothing:

1. **Mint fine-grained PATs** with the scopes the App holds — `FLEET_SYNC_TOKEN` needs
   contents, pull-requests and workflows write on the OS repos and `dotfiles-Offense`;
   `WEBHOOK_SECRET` needs contents write on `dotfiles-web`.
2. **Add each under that name, scoped to exactly the repos that need it — and no others.**

   > **Do not set either secret to "all repositories".** These are broad, long-lived
   > credentials: `FLEET_SYNC_TOKEN` can push and open PRs across the fleet. Any workflow
   > in any repo that can read an org secret can exfiltrate it, so org-wide visibility
   > hands fleet write access to every repository in the account — recreating, and
   > widening, the exposure G2 removed. Selected-repository scope is the requirement, not
   > the careful option.

   **Derive the list; do not trust one written here.** The set of repos needing each
   secret is exactly the set of workflows you edit in steps 3 and 6 — a consumer added
   after this was written would be missed by any frozen list, and would then read an empty
   token the moment step 7 disables the App:

   ```sh
   # repos needing WEBHOOK_SECRET — anything dispatching, whether via the reusable or inline
   # (the `uses:` half matches BOTH forms; Core's own caller is local, with no `@` — step 5)
   grep -rl -e '^[[:space:]]*uses:.*notify-web-call\.yml' -e 'repos/dotgibson/dotfiles-web/dispatches' ../*/.github/workflows/
   # repos needing FLEET_SYNC_TOKEN — anything running a cross-repo fan-out
   grep -rln 'sync-fanout' ../*/.github/workflows/
   ```

   At the time of writing that is Core, the nine OS repos and `dotfiles-Windows` for
   `WEBHOOK_SECRET`, and `dotfiles-core` plus `htpx` for `FLEET_SYNC_TOKEN` — treat it as a
   sanity check on the grep, not as the answer.

   Naming the secret is not sufficient: a *repo* secret exists only in that one repository,
   and an *org* secret reaches only its selected list, so either can leave a source repo
   reading an empty string even after step 6. **Verify rather than assume** — run the
   listing command from *What the fleet runs today* against each repo the grep returned.
   Verification is what makes a narrow scope safe to use; do not reach for a broader one to
   avoid it.
3. **Restore the fallback expressions**, replacing each bare read with the two-sided
   form. **The two paths take different secrets — copying one into the other restores the
   wrong credential:**

   **Each fan-out reads the token in THREE places, and the preflight is the one that bites.**
   It runs before the work steps and exits non-zero on an empty token, so leaving it
   unchanged aborts the job before the restored PAT is ever used — the fan-out fails with
   "No fleet write token available" while the fallback you just added sits untouched below.
   Fix all three:

   ```yaml
   # dotfiles-core sync-fanout.yml — 3 reads:
   #   1. the PREFLIGHT step's FLEET_TOKEN   <- miss this and the job aborts here
   #   2. "Configure git + fleet auth" FLEET_TOKEN, which feeds the
   #      `git config --global url."https://x-access-token:${FLEET_TOKEN}@..."` rewrite
   #   3. "Fan out Core and open PRs" GH_TOKEN
   env:
     FLEET_TOKEN: ${{ steps.app.outputs.token || secrets.FLEET_SYNC_TOKEN }}
     GH_TOKEN: ${{ steps.app.outputs.token || secrets.FLEET_SYNC_TOKEN }}
   ```

   Verify by count, not by eye — `grep -c 'steps.app.outputs.token' .github/workflows/sync-fanout.yml`
   should match the number of expressions you edited.

   **htpx's fan-out wires git differently — read this before editing it.** It uses
   step-scoped `GIT_CONFIG_*` rather than `git config --global`, and **the token is
   interpolated into the KEY, not the value**:

   ```yaml
   # htpx sync-fanout.yml — also 3 reads: its own PREFLIGHT FLEET_TOKEN, then GH_TOKEN, then
   # the KEY_0 rewrite. GIT_CONFIG_VALUE_0 is the literal match URL — LEAVE IT ALONE.
   env:
     FLEET_TOKEN: ${{ steps.app.outputs.token || secrets.FLEET_SYNC_TOKEN }}
     GH_TOKEN: ${{ steps.app.outputs.token || secrets.FLEET_SYNC_TOKEN }}
     GIT_CONFIG_KEY_0: "url.https://x-access-token:${{ steps.app.outputs.token || secrets.FLEET_SYNC_TOKEN }}@github.com/.insteadOf"
     GIT_CONFIG_VALUE_0: "https://github.com/" # unchanged
   ```

   Putting the fallback in `GIT_CONFIG_VALUE_0` looks plausible and does nothing: the
   rewrite keeps matching on an empty App token, and every clone and push goes out
   unauthenticated.

   ```yaml
   # notify-web.yml and notify-web-call.yml — the dispatch path.
   env:
     TOKEN: ${{ steps.app.outputs.token || secrets.WEBHOOK_SECRET }}
   ```

   Inline in `env:`, for the masking reason above.
4. **If a MAJOR has already removed the declaration, restore that first.** Once
   `on.workflow_call.secrets.WEBHOOK_SECRET` is gone from `notify-web-call.yml` (see *One
   live constraint*), the reusable cannot read that secret and a caller passing it fails
   validation — so re-declare it (`required: false`) before the next step. While the
   declaration is still present this step is a no-op; it is written down because this
   procedure must survive the removal.
5. **Publish the reusable change, or the callers will never see it.** This is the step
   that is easy to miss and silently wastes the whole procedure. Callers do not execute
   `notify-web-call.yml` from `main`. Most track the **moving `@vN` alias**, where `N` is
   the current major — read it from `core.version`, do not assume the one written here —
   and at least one (`dotfiles-MacBook` today) uses a **SHA pin** instead. Derive the
   current shape rather than trusting this paragraph:

   ```sh
   # who calls it, and at what ref — BOTH forms, and Core's own tree
   grep -rn -e '^[[:space:]]*uses:.*notify-web-call\.yml' ../*/.github/workflows/ 2>/dev/null
   ```

   > **Match both `uses:` forms.** An earlier version of this command needled
   > `notify-web-call.yml@`, which matches only the **remote** form. Core's own caller is
   > **local** — `release.yml:124` reads `uses: ./.github/workflows/notify-web-call.yml`,
   > with no `@` — so it was invisible to the derivation, and step 6 below instructs you to
   > trust that list. An operator following the procedure would have omitted Core's
   > `release.yml` mapping and lost the release-path dispatch the moment step 7 disabled
   > the App. Anchoring on `uses:` also skips the reusable's own documentation comment,
   > which is not a caller. Run it from the Core checkout that sits **beside** the sibling
   > clones — `../*/` from a git worktree points somewhere else entirely.
   >
   > **Two `-e` patterns, POSIX BRE, no `-E`.** The first draft of this command used a
   > single ERE with an `|` alternation, and it did **not** match under **busybox grep** —
   > caught by the Alpine audit leg, which is a machine in this fleet and therefore a box
   > someone could be running this recovery from. Both patterns are valid BRE as written,
   > so dropping `-E` costs nothing and removes the construct that differed. A recovery
   > command that works on the maintainer's laptop and not on Alpine is the same class of
   > defect as one that cannot see Core's own caller.

   Edits to steps 3-4 sit on `main`, invisible to every one of them. Until this lands,
   step 6 hands the reusable a secret that the version actually running still ignores, and
   step 7 then removes the App token that was holding the dispatch up — so the dispatch
   path goes dark fleet-wide with everything *looking* restored. Either:
   - **cut a Core release**, which advances the current `@vN` alias (see
     `RELEASE-RUNBOOK.md`) — the normal path, and it still leaves any SHA-pinned caller
     needing a pin bump; or
   - **temporarily repoint the callers** at the recovery commit (`@<sha>`), which is
     faster in an incident and is undone by the cleanup below.

   `sync-fanout.yml` and Core's own inline `notify-web.yml` are not reusable and are
   unaffected by this step — their step-3 edits take effect immediately.
6. **Restore each caller's `secrets:` mapping.** A reusable workflow does **not** inherit
   its caller's secrets: `notify-web-call.yml` sees only what the caller hands it, and
   `release.yml` passes `FLEET_APP_PRIVATE_KEY` alone. Restoring the expression inside the
   reusable without re-adding `WEBHOOK_SECRET: ${{ secrets.WEBHOOK_SECRET }}` to **every**
   caller leaves it empty there however the org secret is set. **Use the caller list step 5
   derived**, not a count from this page — a caller added since would be silently skipped
   here and then lose dispatches at step 7. At the time of writing that is Core's
   `release.yml` plus the nine OS-repo `notify-web.yml` files.

   > **Map it explicitly. Do not reach for `secrets: inherit`.** It looks like the same
   > thing in one line and is not: it hands the reusable workflow **every** organization,
   > repository and environment secret the caller can see — including
   > `FLEET_APP_PRIVATE_KEY` and anything unrelated — where the explicit mapping passes
   > exactly one. Under incident pressure that shortcut is tempting and it widens the
   > blast radius of the very credential you are re-provisioning.

   `sync-fanout.yml` and Core's own inline `notify-web.yml` are not reusable workflows and
   need only step 3.
7. **Then unset `FLEET_APP_CLIENT_ID`**, or the restored expression will never choose the PAT.
   `steps.app.outputs.token || secrets.…` prefers the *left* side whenever it is non-empty,
   so an App that still mints — even an under-scoped one whose token 403s on the actual
   push — keeps winning; and an App that fails to mint fails the *step*, so execution never
   reaches the fallback at all. Unsetting the variable makes the mint step's `if:` false,
   which skips it, which finally leaves the output empty.

### Getting back off the PATs — do not skip this

The state the seven steps leave you in **is the state G2 existed to remove**: broad,
long-lived, hand-rotated credentials in many repos. It is worse than the pre-G2 state in
one respect — `token-health.yml`, the weekly probe that watched those PATs for silent
expiry, was retired because nothing depends on a minted token surviving: each run mints a
fresh one, so there is no expiry date to miss. That reasoning does not cover a PAT, and the
probe is **not coming back on its own**. So while the PATs are live, nothing is watching
them.

Treat the workaround as time-boxed:

- **While it is in force**, put the PATs' expiry dates somewhere that will actually reach
  you. Nothing in CI will warn you; the first symptom is a fan-out or dispatch failing on a
  403 for no visible reason, which is exactly the failure mode this whole migration closed.
- **Once the App is working again**, reverse all seven steps, in this order:
  1. Re-set `FLEET_APP_CLIENT_ID` (undoes step 7) — the mint resumes and takes precedence again.
  2. Remove the caller `secrets:` mappings (step 6) and drop the `|| secrets.…` fallbacks
     back to the bare `${{ steps.app.outputs.token }}` (step 3).
  3. **If step 4 re-declared `WEBHOOK_SECRET` after a MAJOR had removed it, remove it
     again** — otherwise the cleanup silently reinstates the very declaration that MAJOR
     was cut to retire, and the next reader finds a deprecated secret back in the contract
     with no record of why.
  4. **Re-publish** (step 5): advance the current `@vN` alias with a release, or unpin any
     callers you repointed at a recovery SHA. Use the same derivation as step 5 — if the
     recovery spanned a MAJOR, the alias callers now track is not the one you started on.
     Skipping this leaves callers running the recovery workflow indefinitely.
  5. **Delete the PATs** — from every repo and from the org. Verify with the listing
     command in *What the fleet runs today*; a forgotten PAT is a live credential nothing
     is monitoring.
