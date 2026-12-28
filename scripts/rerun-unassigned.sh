#!/usr/bin/env bash
# scripts/rerun-unassigned.sh — restart a CI run whose job GitHub never gave a machine.
#
#   scripts/rerun-unassigned.sh <owner/repo> <run-id>
#
# When hosted macOS is short, GitHub cancels a queued job after ~15 minutes with no step run and
# the annotation "The job was not acquired by Runner of type hosted". `audit (macos-latest)` is a
# required check, so that blocks a merge until someone presses "Re-run failed jobs". This presses
# it, called by .github/workflows/rerun-unassigned.yml each time `ci` completes.
#
# It restarts ONLY that case. A job that really failed or timed out, or one a newer push
# cancelled, is left alone: a retry there would hide a red or cancel the newer run (they share a
# concurrency group). MAX_ATTEMPTS bounds it; each try waits ~15 minutes in GitHub's own queue,
# so the default of 8 covers about two hours.
#
# Needs `gh` and jq, and GH_TOKEN with actions:write and checks:read.
set -uo pipefail

repo="${1:?usage: rerun-unassigned.sh <owner/repo> <run-id>}"
run="${2:?usage: rerun-unassigned.sh <owner/repo> <run-id>}"
max="${MAX_ATTEMPTS:-8}"

say() { printf 'rerun-unassigned: %s\n' "$*"; }
die() {
  say "$*" >&2
  exit 1
}

info="$(gh api "repos/$repo/actions/runs/$run")" || die "could not read run $run"
IFS=$'\t' read -r attempt workflow event branch head_repo < <(
  jq -r '[.run_attempt, .workflow_id, .event, .head_branch, .head_repository.full_name] | @tsv' <<<"$info"
)
if ((attempt >= max)); then
  say "attempt $attempt of $max — giving up; restart it by hand once GitHub has machines"
  exit 0
fi

jobs="$(gh api "repos/$repo/actions/runs/$run/jobs?per_page=100")" || die "could not read the jobs of run $run"
if [[ "$(jq '[.jobs[] | select(.conclusion == "failure" or .conclusion == "timed_out")] | length' <<<"$jobs")" != 0 ]]; then
  say "a job really failed — not restarting"
  exit 0
fi

starved=""
while read -r id; do
  [[ -n "$id" ]] || continue
  # A job id is also its check-run id.
  notes="$(gh api "repos/$repo/check-runs/$id/annotations" --jq '.[].message')" || die "could not read the annotations of job $id"
  [[ "$notes" == *"not acquired by Runner"* ]] && starved="$id"
done < <(jq -r '.jobs[] | select(.conclusion == "cancelled" and (.steps | length) == 0) | .id' <<<"$jobs")
if [[ -z "$starved" ]]; then
  say "no job was left without a machine — nothing to do"
  exit 0
fi

newest="$(gh api -X GET "repos/$repo/actions/workflows/$workflow/runs" -f branch="$branch" -f event="$event" -F per_page=20 |
  jq -r --arg h "$head_repo" '[.workflow_runs[] | select(.head_repository.full_name == $h) | .id] | max')" ||
  die "could not list the runs on $branch"
if [[ "$newest" != "$run" ]]; then
  say "a newer run ($newest) replaced this one — not restarting"
  exit 0
fi

gh api -X POST "repos/$repo/actions/runs/$run/rerun-failed-jobs" >/dev/null || die "GitHub refused to restart run $run"
say "job $starved never got a machine — restarted run $run (attempt $((attempt + 1)) of $max)"
