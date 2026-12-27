# scripts/test/64-rerun-unassigned.sh
# Restarting a CI run GitHub never gave a machine (scripts/rerun-unassigned.sh)
#
# A SOURCED FRAGMENT of scripts/test-core.sh — not a standalone script. It runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh. See the
# header of scripts/test-core.sh for the contract.

# The refusals matter more than the restart: one wrong yes hides a real red behind a retry, or
# cancels the newer run that shares the concurrency group. Hermetic: `gh` is a stub that serves
# files and logs a POST.
hdr "Unassigned-runner restart (scripts/rerun-unassigned.sh)"
if ! have jq; then
  skip "rerun-unassigned fixtures (jq not installed)"
else
  RRU="$SANDBOX/rerun-unassigned"
  rm -rf "$RRU"
  export RRU # the stub reads it
  mkdir -p "$RRU/bin"
  cat >"$RRU/bin/gh" <<'SH'
#!/usr/bin/env bash
filter=.
prev=""
for a in "$@"; do
  [[ "$prev" == --jq ]] && filter="$a"
  prev="$a"
done
case "$*" in
*rerun-failed-jobs*) echo "$*" >>"$RRU/posts" ;;
*annotations*) jq -r "$filter" "$RRU/notes" ;;
*/jobs*) cat "$RRU/jobs" ;;
*/workflows/*) cat "$RRU/runs" ;;
*/actions/runs/*) cat "$RRU/run" ;;
*) exit 1 ;;
esac
SH
  chmod +x "$RRU/bin/gh"

  # _rru_case LABEL WANT(restart|leave) ATTEMPT MAC-JOB OTHER-CONCLUSION ANNOTATION NEWEST-RUN
  _rru_case() {
    local got=leave out rc
    rm -f "$RRU/posts"
    printf '{"run_attempt":%s,"workflow_id":7,"event":"pull_request","head_branch":"b","head_repository":{"full_name":"o/r"}}' "$3" >"$RRU/run"
    printf '{"jobs":[{"id":1,"conclusion":"%s","steps":[{}]},{"id":2,%s}]}' "$5" "$4" >"$RRU/jobs"
    printf '[{"message":"%s"}]' "$6" >"$RRU/notes"
    # The fork's run is newer than everything and must never count as a replacement.
    printf '{"workflow_runs":[{"id":999,"head_repository":{"full_name":"fork/r"}},{"id":%s,"head_repository":{"full_name":"o/r"}},{"id":100,"head_repository":{"full_name":"o/r"}}]}' "$7" >"$RRU/runs"
    out="$(PATH="$RRU/bin:$PATH" "$HERE/scripts/rerun-unassigned.sh" o/r 100 2>&1)"
    rc=$?
    [[ -s "$RRU/posts" ]] && got=restart
    if [[ "$rc" == 0 && "$got" == "$2" ]]; then
      pass "rerun-unassigned: $1"
    else
      fail "rerun-unassigned: $1 — wanted $2, got $got (exit $rc): $out"
    fi
  }
  _rru_none='"conclusion":"cancelled","steps":[]'
  _rru_note='The job was not acquired by Runner of type hosted even after multiple attempts'
  _rru_case "a job no machine picked up is restarted" restart 1 "$_rru_none" success "$_rru_note" 100
  _rru_case "a job cancelled for another reason is left alone" leave 1 "$_rru_none" success "Canceling since a higher priority waiting request exists" 100
  _rru_case "a job cancelled part-way through is left alone" leave 1 '"conclusion":"cancelled","steps":[{}]' success "$_rru_note" 100
  _rru_case "a real failure beside it is never retried" leave 1 "$_rru_none" failure "$_rru_note" 100
  _rru_case "a run a newer push replaced is left alone" leave 1 "$_rru_none" success "$_rru_note" 101
  _rru_case "it stops at the attempt limit" leave 8 "$_rru_none" success "$_rru_note" 100
  unset -f _rru_case
  unset RRU _rru_none _rru_note
fi
