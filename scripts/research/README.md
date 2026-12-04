# scripts/research/ — research apparatus: the atuin daemon guard (archived, #687)

These scripts answered a question once, and the answer is recorded. They are kept so the
question can be **re-asked on purpose**, not so it is re-asked on a clock.

- **`verify-atuin-guard.sh`** — the two upstream premises `_core_atuin_daemon_guard`
  (`zsh/00-tools.zsh`) rests on: silent discard over an unreachable socket, and autostart
  self-healing. Three-way verdict, `0` holds / `1` moved / `3` unmeasurable. Run it with
  `make verify-atuin-guard` or `make verify-atuin-guard-autostart`; `gh workflow run
  atuin-guard-verify` is the live-upstream, checksum-verified form.
  The two premises no longer measure the same arms. `discard` runs four —
  `{absent, stale} × {hook, plain}`. `autostart` runs those four plus a **`wedged`** pair,
  which only it can build because only it spawns daemons: a real daemon is started, its socket
  is unlinked out from under it, and the arm asks whether autostart replaces a process that is
  **alive and not serving**. That is upstream `atuinsh/atuin#4114` — autostart judges liveness
  by the pidfile, so the one process that cannot serve is also the one blocking its own
  replacement — and it is the single shape that made the guard's old `autostart` stand-down
  wrong rather than merely unhelpful (#1091). Measuring it is what retired that stand-down:
  since #1102 the guard probes under `autostart` and warns without disabling anything, so a
  `moved` verdict from this mode now names an upstream fact, not an unguarded fleet.
- **`bench-atuin-daemon.sh`** — atuin write latency under contention, daemon off vs on,
  optionally through a transient systemd user unit. `make bench-atuin`,
  `make bench-atuin-systemd`.
- **`lib/atuin-db.sh`** — the one row-count SQL and WAL checkpoint both scripts read atuin's
  history DB with. Sourced, mode 100644, never run.

## The non-mutable host (removed, R1–R6, `docs/archive/NON-MUTABLE-HOST-PROPOSAL.md` §5, #1004)

The phase closed on 2026-09-16 and its findings shipped in `v7.6.0`–`v7.9.0`. Its probes
(`nonmutable-*.sh`, the R2 prototype declarations, the R4 patches) and the two
`workflow_dispatch`-only workflows that drove them were removed once nothing ran them;
the proposal's §5 records every measurement, and git history keeps the apparatus if the
question ever needs re-asking.

## The rules

- **Never vendored.** None of this is in `core.manifest` or `core.vendor`, so no OS repo
  receives it (#676). The runtime guard itself stays in `zsh/00-tools.zsh` — that is the
  part with a job.
- **Never scheduled.** `.github/workflows/atuin-guard-verify.yml` is `workflow_dispatch`
  only. It ran weekly for months and the answer never moved; five checkouts a week were
  re-asking a settled question.
- **Re-measure when there is a reason.** An atuin release past the
  `CORE_ATUIN_GUARD_VERIFIED_AGAINST` / `CORE_ATUIN_AUTOSTART_VERIFIED_AGAINST` anchors in
  `zsh/00-tools.zsh`, or `/tool-scout` flagging one, is the cue. Editing an anchor is a
  claim that the premise was re-measured at that version — not a version bump.
- **Still gated.** `scripts/test-core.sh`'s `atuin` scope drives `verify-atuin-guard.sh`
  hermetically against stub binaries, and the workflow runs that self-test beside every
  measurement. It does not block the report jobs — a red self-test sits next to the
  verdict and says which of the two to believe, so a regressed detector is visible rather
  than trusted. The classifier treats `scripts/research/` as infra, so a change here pays
  for that self-test on push.

## Where the answers live

The measured numbers are in `atuin/config.toml`'s comments (the systemd-path latency
tables, #352) and the premise rationale in `zsh/00-tools.zsh` (#389, #402); the history is
in `CHANGELOG.md`.
