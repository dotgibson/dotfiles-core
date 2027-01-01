# scripts/test/90-policy-gates.sh
# gitleaks policy matcher, Makefile gate guard, parity coverage gate
#
# A SOURCED FRAGMENT of scripts/test-core.sh — not a standalone script. It runs in the
# dispatcher's shell and uses its state: PASS/SKIP/FAIL, $SANDBOX, $HERE, the SCOPE_*
# flags, and the pass/skip/fail/hdr/have helpers from scripts/lib/common.sh. See the
# header of scripts/test-core.sh for the contract.

# Fragments embed zsh code as single-quoted literals on purpose: the `$…` inside them
# must be expanded by the zsh CHILD, not by this bash parent. SC2016 is therefore a
# false positive file-wide, exactly as it is in the dispatcher.
# shellcheck disable=SC2016

# ── _core_gitleaks_policy_hits: the secret-scan policy matcher (#623) ────────
# The gate audit-core.sh §5g rests on. Fixture-driven in BOTH directions before it is
# trusted on the real fleet, for the reason the diffutils gate above states outright: a gate
# whose exemption is untested is how the last one shipped broken.
#
# THE TRAP THIS PINS, and it cost real time while surveying for the issue: a naive
# `-c|--config` match also fires on the `-c` inside `--exit-code`, which two of the repos in
# scope actually pass. An invocation carrying `--exit-code` and NO config must still be a
# finding — that is case 2 below, and it is the whole reason the flag is matched as a word.
#
# The offending strings are ASSEMBLED with printf rather than spelled out, the same technique
# _core_owned_block_hits uses for its own self-reference problem: this repo scans itself, and
# a literal config-less invocation written here would be a finding in Core's own tree.
hdr "_core_gitleaks_policy_hits (secret-scan policy)"
_gph="$(mktemp -d "$SANDBOX/gpolicy.XXXXXX")"
_gp_w() { printf '%s\n' "$2" >"$_gph/$1"; } # _gp_w <file> <line>
_gp_is() {                                  # _gp_is <label> <file> <expected>
  local got
  got="$(_core_gitleaks_policy_hits "$_gph/$2")"
  if [[ "$got" == "$3" ]]; then
    pass "gitleaks policy: $1"
  else
    fail "gitleaks policy: $1 (want '$3', got '$got')"
  fi
}

_gp_scan="$(printf 'gitleaks %s' dir)"       # assembled: this file is scanned too
_gp_det="$(printf 'gitleaks %s' detect)"
_gp_hist="$(printf 'gitleaks %s' git)"

# FINDINGS — a scan running under whatever rule set gitleaks happens to pick up.
_gp_w a.mk "$_gp_scan . --no-banner --redact"
_gp_is "a config-less 'dir' scan is a finding" a.mk "1:no-config"
_gp_w b.mk "$_gp_hist --redact"
_gp_is "a config-less history scan is a finding" b.mk "1:no-config"
# THE --exit-code TRAP: contains the substring '-c', carries no policy, must still fire.
_gp_w c.mk "$_gp_det --no-git --redact --verbose --exit-code 1"
_gp_is "--exit-code does NOT read as -c (the false-positive trap this rule is built around)" c.mk "1:no-config"

# NOT FINDINGS — a policy is passed, in any of the spellings the fleet actually uses.
_gp_w d.mk "$_gp_scan . -c core/gitleaks.toml --no-banner --redact"
_gp_is "-c with Core's policy is clean" d.mk ""
_gp_w e.mk "$_gp_det --config core/gitleaks.toml --redact --exit-code 1"
_gp_is "--config alongside --exit-code is clean (both directions of the trap)" e.mk ""
_gp_w f.mk "$_gp_scan . --config=.gitleaks.toml --redact"
_gp_is "the --config=VALUE spelling is clean" f.mk ""
_gp_w g.mk "$_gp_scan . -c \"\$GITLEAKS_CONFIG\" --no-banner --redact -v"
_gp_is "a config passed through a variable is clean" g.mk ""

# NOT INVOCATIONS AT ALL — the discipline that keeps the gate switched on.
_gp_w h.mk "# $_gp_scan . --no-banner   (a comment describing the call)"
_gp_is "a commented-out invocation is not a finding" h.mk ""
_gp_w i.mk 'command -v gitleaks >/dev/null 2>&1 || { echo "gitleaks not installed"; exit 0; }'
_gp_is "a presence check that merely names gitleaks is not a finding" i.mk ""
_gp_w j.mk 'gitleaks version'
_gp_is "a non-scanning subcommand is not a finding" j.mk ""

# Core's OWN consumers must be clean, or §5g would be asking the fleet for something Core
# does not do itself — the same inverse property the owned-block scan asserts.
#
# THE FILE LIST IS THE AUDIT'S SOURCE SET. §8b moved into a scripts/audit/ fragment, and a
# hand-named list would have kept scanning the dispatcher and the Makefile, found no
# violation in files that no longer call gitleaks, and passed — green, asserting nothing.
# Hence _gp_core_saw: the set must CONTAIN an invocation. That is the assertion that cannot
# be satisfied by looking away, and it is the one this block was missing.
_gp_core_ok=1
_gp_core_saw=0
# shellcheck disable=SC2154  # cross-fragment: assembled in scripts/test-core.sh
for _gpf in "${_audit_src[@]}" "$HERE/Makefile"; do
  [[ -f "$_gpf" ]] || continue
  grep -qE '^[^#]*(^|[[:space:]])gitleaks[[:space:]]' "$_gpf" && _gp_core_saw=1
  [[ -z "$(_core_gitleaks_policy_hits "$_gpf")" ]] || _gp_core_ok=0
done
if ((_gp_core_saw == 0)); then
  fail "gitleaks policy: no gitleaks invocation anywhere in scripts/audit-core.sh, scripts/audit/ or the Makefile — the gate moved and this check is a clean bill of health over files that never call it"
elif ((_gp_core_ok)); then
  pass "gitleaks policy: Core's own gitleaks calls all pass a config (Core meets the rule it sets)"
else
  fail "gitleaks policy: Core itself runs gitleaks with no config — the rule §5g applies to the fleet"
fi
unset _gp_scan _gp_det _gp_hist _gp_core_ok _gp_core_saw _gpf _gph
unset -f _gp_w _gp_is

# ── Makefile gate guard (common.sh :: _core_make_gate_hits) ──────────────────
# WHY THESE FIXTURES ARE THE REAL RECIPES, not synthetic ones. This guard exists because
# eleven real defects shipped across eight repos and stayed green (#775). A guard for a
# historical defect that is never RUN against that defect is the same category error it
# exists to fix — the note on _core_workflow_ref_hits records the same reasoning — so the
# fixtures below are the exact pre-fix and post-fix recipes, copied verbatim.
#
# It drives _core_make_gate_hits DIRECTLY, never a reimplementation of its loop.
#
# THE NEGATIVE CASES CARRY THE WEIGHT. A first draft of this guard used the blunter rule
# "any `exit 0` before the last recipe line" and reported dotfiles-Alpine's `shell` target,
# which guards shellcheck and then runs shellcheck ON THE SAME LINE — a correct skip. It
# also flagged `lint-zsh` and `zsh-syntax`, which handle failure with `|| exit 1` inside
# the loop. A gate that cries wolf on working code teaches the fleet to ignore it, so
# every one of those shapes is pinned below as MUST-NOT-FIRE.
hdr "Makefile gate guard (_core_make_gate_hits)"
_mg_="$SANDBOX/makegate"
mkdir -p "$_mg_"
# Each case stands alone: a stale Makefile or config leaking into the next case is exactly
# how the first draft of the ref-major tests produced three findings that were not defects.
_mg_write() { rm -f "$_mg_/Makefile" "$_mg_/.markdownlint.jsonc"; printf '%s\n' "$1" >"$_mg_/Makefile"; }
_mg_count() {
  local got n=0
  got="$(_core_make_gate_hits "$_mg_")"
  [[ -n "$got" ]] && n="$(printf '%s\n' "$got" | wc -l | tr -d ' ')"
  if [[ "$n" == "$2" ]]; then pass "make-gate: $1"; else fail "make-gate: $1 (got $n finding(s), want $2)"; fi
}

# ── R1, verbatim from dotfiles-Debian before #38. The guard and the tool are on separate
# recipe lines, so the exit 0 skips nothing.
_mg_write "markdown:
	@command -v markdownlint-cli2 >/dev/null 2>&1 \\
		|| { echo \"markdownlint-cli2 not installed: npm i -g markdownlint-cli2 — skipping\"; exit 0; }
	@markdownlint-cli2 '*.md' '!core/**'
"
# THREE findings, not two: R5 (#873) reads the same recipe and adds the unpinned linter to
# the skip and the narrow glob. All three were genuinely wrong with it at once, which is the
# point — each rule was added after a separate sweep found the shape it names.
_mg_count "the real Debian pre-fix recipe reports the skip, the narrow glob AND the unpinned linter" 3

# The same target after #38 — one recipe line, git ls-files. R1 and R4 clear... and R5 does
# NOT, because this recipe still calls a global `markdownlint-cli2`. That is not a
# regression in the fixture; it is the history. #38 fixed the skip and the scope, the target
# read clean to every rule that existed, and #873 found eighteen months later that on a box
# without `npm i -g markdownlint-cli2` — the default — it had never linted anything at all.
# Pinning R1-R4 as clean and R5 as a finding on the SAME recipe is what records that.
_mg_write "markdown:
	@if ! command -v markdownlint-cli2 >/dev/null 2>&1; then \\
	  echo \"markdownlint-cli2 not installed: npm i -g markdownlint-cli2 — skipping\"; \\
	elif test -z \"\$(MD_FILES)\"; then echo \"no repo-owned .md\"; \\
	else echo \"markdownlint-cli2 \$(MD_FILES)\"; markdownlint-cli2 \$(MD_FILES); fi
"
_mg_count "the post-#38 recipe clears the skip and the scope but is still UNPINNED" 1

# ── R5 clean: the post-#873 recipe the whole fleet now runs, verbatim from dotfiles-Debian.
# npx plus a pinned version read from the vendored pins, and a refusal rather than a guess
# when that pin is unreadable. All five rules must clear.
_mg_write "markdown:
	@if ! command -v npx >/dev/null 2>&1; then echo \"npx not available — skipping markdown\"; \\
	elif test -z \"\$(MARKDOWNLINT_VERSION)\"; then \\
	  echo \"!! MARKDOWNLINT_VERSION unreadable from \$(CORE_PINS) — refusing to lint unpinned\"; exit 1; \\
	elif test -z \"\$(MD_FILES)\"; then echo \"no repo-owned .md\"; \\
	else echo \"markdownlint-cli2@\$(MARKDOWNLINT_VERSION) \$(MD_FILES)\"; \\
	  npx --yes markdownlint-cli2@\$(MARKDOWNLINT_VERSION) \$(MD_FILES); fi
"
_mg_count "the post-#873 recipe the fleet now runs is clean under all five rules" 0

# ── R5 MUST NOT FIRE on the comment that explains the fix. Every converged recipe carries a
# block naming the bare binary it replaced, and a rule that reds its own rationale is the
# false-positive class this whole function is written around (see the note on tool_runs).
_mg_write "markdown:
	@# npx AND A PIN, not a global markdownlint-cli2 (dotfiles-core#873). The probe used to
	@# be \`command -v markdownlint-cli2\`, and nothing in this repo installs that.
	@if ! command -v npx >/dev/null 2>&1; then echo \"npx not available — skipping markdown\"; \\
	else npx --yes markdownlint-cli2@\$(MARKDOWNLINT_VERSION) \$(MD_FILES); fi
"
_mg_count "a comment naming the bare binary it replaced is not an unpinned invocation" 0

# ── R5 MUST NOT FIRE on a QUOTED invocation. dotfiles-MacBook writes its pin that way, and
# tool_runs treats quoted text as prose fleet-wide, so this reads as not-an-invocation
# rather than as unpinned. Under-checked by design, and that repo is pinned regardless —
# recorded here so the gap is a decision on the record and not a surprise.
_mg_write "markdownlint:
	@if ! command -v npx >/dev/null 2>&1; then echo \"skip\"; exit 0; fi; \\
	 v=\"\$\$(sed -n 's/^MARKDOWNLINT_VERSION=//p' core/scripts/tool-versions.env)\"; \\
	 npx --yes \"markdownlint-cli2@\$\${v:-latest}\" \$(MD_FILES)
"
_mg_count "a quoted (MacBook-shaped) pinned invocation is not reported" 0

# ── R1 must survive the tool being named in its own skip MESSAGE. Every one of these
# guards does that ("markdownlint-cli2 not installed: npm i -g markdownlint-cli2"), and a
# first draft treated the name in the message as an invocation — which silently suppressed
# ALL FIVE real findings. Quoted text is prose, not a command.
_mg_write "zsh-syntax:
	@command -v zsh >/dev/null 2>&1 || { echo \"zsh not installed — skipping\"; exit 0; }
	@for f in \$(ZSH_FILES); do echo \"zsh -n \$\$f\"; zsh -n \"\$\$f\" || exit 1; done
"
_mg_count "the tool named inside its own skip message is not mistaken for an invocation" 1

# ── R1 MUST NOT FIRE: dotfiles-Alpine's `shell`. The guard and the guarded tool are on the
# SAME logical line, so the exit 0 skips precisely what it promises.
_mg_write "shell:
	@command -v shellcheck >/dev/null 2>&1 || { echo '- shellcheck not installed — SKIP'; exit 0; }; \\
	  echo ':: shellcheck'; shellcheck \$(SH_FILES)
	@[ -n \"\$(SH_FILES)\" ] || exit 0; \\
	  for f in \$(SH_FILES); do bash -n \"\$\$f\" || exit 1; done
"
_mg_count "a guard whose tool runs on the SAME line is not a finding" 0

# ── R1 MUST NOT FIRE on exit 1: a hard failure aborts make on that line, which is what its
# author meant. dotfiles-MacBook's brew-check escaped the original bug for exactly this
# reason, and its check-skip-guards.sh header records why.
_mg_write "brew-check:
	@command -v brew >/dev/null 2>&1 || { echo \"brew missing\"; exit 1; }
	@brew bundle check
"
_mg_count "an exit 1 guard is not a finding — it aborts the target as intended" 0

# ── R2, verbatim from dotfiles-openSUSE's lint-sh before #139.
_mg_write "lint-sh:
	@if command -v shellcheck >/dev/null 2>&1; then \\
	  echo \":: shellcheck \$(SH_FILES)\"; \\
	  shellcheck -x \$(SH_FILES); \\
	  echo \"   ok\"; \\
	else \\
	  echo \"!! shellcheck not installed — skipping\"; \\
	fi
"
_mg_count "a checker whose status is discarded by \`;\` before a success echo is a finding" 1

# R2 MUST NOT FIRE on either correct shape in the same file — `&&`, and `|| exit 1` inside
# a loop followed by a success echo. Both are real fleet code; both were false positives
# in the first draft.
_mg_write "lint-sh:
	@shellcheck -x \$(SH_FILES) && echo \"   ok\"
lint-zsh:
	@if command -v zsh >/dev/null 2>&1; then \\
	  for f in \$(ZSH_FILES); do zsh -n \"\$\$f\" || exit 1; done; \\
	  echo \"   ok\"; \\
	fi
"
_mg_count "\`&&\` and \`|| exit 1\` before a success echo are correct, not findings" 0

# ── R3: the config exists, nothing runs it. This is what Arch, Gentoo and openSUSE shipped.
_mg_write "lint:
	@echo nothing
"
printf '{}\n' >"$_mg_/.markdownlint.jsonc"
_mg_count "a .markdownlint.jsonc with no local runner is a finding" 1
rm -f "$_mg_/.markdownlint.jsonc"

# ── R3's reachability probe must not use GNU-only grep flags, and must not read a grep
# ERROR as "absent". The first draft used `--exclude-dir` and `-I`; busybox grep rejects
# the former, so on Alpine the probe exited 2, was read as "no mirror", and reported CORE —
# the repo that authors this rule — as the one repo missing it. A false finding produced by
# an unsupported flag, in the gate whose whole subject is checks that answer wrongly.
#
# The fixture is a grep that rejects those flags exactly as busybox's does, so this case
# fails on the old shape and passes on the new one WITHOUT needing an Alpine runner. The
# audit-alpine CI leg is the real proof; this is the one that runs on a developer box.
_mg_bb="$SANDBOX/bbgrep"
mkdir -p "$_mg_bb"
cat >"$_mg_bb/grep" <<'BBEOF'
#!/bin/sh
for a in "$@"; do
  case "$a" in
    --exclude-dir=*|-I) echo "grep: unrecognized option: ${a#--}" >&2; exit 2 ;;
  esac
done
exec /usr/bin/grep "$@"
BBEOF
chmod +x "$_mg_bb/grep"
if [[ -x /usr/bin/grep ]]; then
  # An ABSOLUTE PATH set inside the substitution, never `$PATH` prefixed onto the call.
  # Reading $PATH anywhere here pairs with the subshell PATH assignment ~350 lines above
  # and shellcheck reports SC2030 there and SC2031 here — a false pair on two unrelated
  # tests. This is the same shape as that earlier block, which is clean for the same
  # reason: the assignment is scoped to the subshell and nothing reads PATH after it.
  _mg_bb_out="$( PATH="$_mg_bb:/usr/bin:/bin"; _core_make_gate_hits "$HERE/.." )"
  if [[ -z "$_mg_bb_out" ]]; then
    pass "make-gate: Core stays clean under a grep that rejects GNU-only flags (the Alpine case)"
  else
    fail "make-gate: a busybox-style grep makes the mirror probe report a false finding: $_mg_bb_out"
  fi
  unset _mg_bb_out
else
  skip "make-gate: busybox-grep fixture (no /usr/bin/grep to delegate to)"
fi
rm -rf "$_mg_bb"
unset _mg_bb

# ── Core must satisfy the rule it authors. §8d asserts this in the audit; asserting it
# here too means a `make test` catches it without a full audit run.
if [[ -z "$(_core_make_gate_hits "$HERE/..")" ]]; then
  pass "make-gate: Core's own Makefile meets the rule it sets for the fleet"
else
  fail "make-gate: Core's own Makefile breaks the rule §8d applies to every caller"
fi
unset _mg_
unset -f _mg_write _mg_count

# ── the parity coverage gate can actually fail (scripts/parity-check.sh) ───────
# parity-check.sh's whole claim after #682 is that PARITY.md's one-to-one contract is
# PROVEN rather than promised. A gate nobody has watched fail is exactly the thing that
# claim rejects, and the negative runs that justified it were done by hand on a branch —
# which is a discipline, not a gate, and the second time this repo has learned that.
#
# HERMETIC FIXTURE, real script, real CHECKS array — the gen-theme pattern from
# scripts/test/40-gen-theme-aliases.sh. Only
# PARITY.md varies between rows, so every verdict below is attributable to the coverage
# logic and nothing else. dotfiles-Windows is deliberately absent from the fixture root,
# so the pwsh half self-skips and cannot colour the result.
# ── the recovery runbook's caller derivation (GITHUB-APP-AUTH.md) ────────────
# #832: the Recovery section tells the operator to DERIVE the caller list rather than trust
# a written one — and then handed them a grep that could not see Core's own caller. It
# needled `notify-web-call.yml@`, the REMOTE `uses:` form; Core's caller is LOCAL
# (`release.yml` reads `uses: ./.github/workflows/notify-web-call.yml`, no `@`), so an
# operator following the procedure omitted Core's mapping and lost the release-path dispatch
# the moment step 7 disabled the App.
#
# WHY THIS IS A TEST AND NOT A CAREFUL REREAD. That grep was itself added to fix an earlier
# review finding — "derive it, do not freeze it" — so the derivation was made AUTHORITATIVE
# before it was made CORRECT, which is worse than the frozen list it replaced, because the
# next step instructs the operator to trust it. A derivation nothing exercises is a frozen
# list that looks live. This runs the documented commands, as written, against Core's own
# tree and asserts they find the caller that is actually there.
hdr "recovery caller derivation (GITHUB-APP-AUTH.md)"
_rc_doc="$HERE/GITHUB-APP-AUTH.md"
_rc_wf="$HERE/.github/workflows"
# GROUND TRUTH FIRST. If Core stops calling the reusable locally, the assertions below would
# pass vacuously against a pattern that matches nothing — so the caller's existence is
# asserted separately from the patterns' ability to see it.
_rc_local="$(grep -rlE '^[[:space:]]*uses:[[:space:]]*\./\.github/workflows/notify-web-call\.yml' "$_rc_wf" 2>/dev/null)"
if [[ -n "$_rc_local" ]]; then
  pass "recovery derivation: Core still has a LOCAL notify-web-call caller ($(basename "$_rc_local")) — the case the runbook's grep must see"
else
  fail "recovery derivation: no local notify-web-call caller in $_rc_wf — the assertions below would go green against a shape Core no longer has; re-check the runbook before deleting this"
fi
# THE PATTERNS ARE READ OUT OF THE DOC, not restated here. Restating them would test this
# file against itself and stay green over a reworded runbook — the same render-vs-judge
# separation the parity verdict's notice pin exists for. Selected by CONTENT rather than by
# position, so inserting an unrelated grep into the procedure does not silently shift which
# command is under test.
# EVERY `-e 'PATTERN'` on a `grep -r` line, then the ones about notify-web-call. The
# `[-]e` bracket avoids a leading dash that grep would read as an option, without needing
# `--` (busybox and GNU disagree less about brackets than about option terminators), and
# the whole pipeline is POSIX so it runs on the Alpine leg that caught the ERE in the first
# place. Step 2's other pattern is the INLINE dispatcher half and is not expected to match
# release.yml, so filtering to notify-web-call is what makes the assertion meaningful.
_rc_pats="$(sed -n '/grep -r/p' "$_rc_doc" | grep -o "[-]e '[^']*'" | sed "s/^-e '//; s/'\$//" | grep -F 'notify-web-call')"
_rc_n="$(printf '%s\n' "$_rc_pats" | grep -c . || true)"
if ((_rc_n == 2)); then
  pass "recovery derivation: both documented notify-web-call greps were extracted from the runbook"
else
  fail "recovery derivation: extracted $_rc_n notify-web-call grep(s) from GITHUB-APP-AUTH.md, want 2 (steps 2 and 5) — the runbook's commands were reshaped and this check is reading the wrong thing"
fi
# The pattern is applied WITHOUT -E, exactly as the runbook now spells it: a step that
# reverted to an ERE-only construct would fail here rather than only on the Alpine leg.
# Numbered, because the two commands legitimately carry the SAME pattern now and two
# identical lines in the output would look like a duplicate rather than two checks.
_rc_i=0
while IFS= read -r _rc_pat; do
  [[ -n "$_rc_pat" ]] || continue
  _rc_i=$((_rc_i + 1))
  if [[ -n "$_rc_local" ]] && grep -rl -e "$_rc_pat" "$_rc_wf" 2>/dev/null | grep -qxF "$_rc_local"; then
    pass "recovery derivation: runbook grep $_rc_i of 2 (/${_rc_pat}/, BRE) finds Core's own local caller"
  else
    fail "recovery derivation: runbook grep $_rc_i (/${_rc_pat}/) does NOT find Core's own local caller under a plain BRE grep — an operator following the procedure would omit Core's secrets mapping and lose the release-path dispatch at step 7 (#832)"
  fi
done <<<"$_rc_pats"
unset _rc_doc _rc_wf _rc_local _rc_pats _rc_n _rc_pat _rc_i

# ── the fan-out count (common.sh :: _core_fanout_count_hits) ─────────────────
# #770 found the number contradicting itself across the tree — five sites saying EIGHT
# against ~20 saying nine — after #668 had found one of the five a year earlier and
# deliberately left it, because correcting one of several inconsistent sites makes the tree
# no more correct. A gate is the answer to drift that has recurred; these cases pin the two
# properties that decide whether it is a USEFUL one.
#
# BOTH DIRECTIONS, deliberately. The negative cases carry as much weight as the positive:
# three different numbers are correct here about three different sets (10 Core-vendoring,
# 9 OS-native, 12 total), and a gate that reds on the legitimate ones is noise — which is
# how a check teaches the fleet to ignore it. Those lines are verbatim from the tree.
hdr "fan-out count guard (_core_fanout_count_hits)"
_fc_="$SANDBOX/fanout"
_fc_setup() { # _fc_setup <file-content...> — a throwaway git repo holding one tracked file
  rm -rf "$_fc_"
  mkdir -p "$_fc_"
  git -C "$_fc_" init -q >/dev/null 2>&1 || return 1
  printf '%s\n' "$@" >"$_fc_/claims.md"
  git -C "$_fc_" add -A >/dev/null 2>&1
}
_fc_count() { # _fc_count <label> <want-findings>
  local got n=0
  got="$(_core_fanout_count_hits "$_fc_" 10)"
  [[ -n "$got" ]] && n="$(printf '%s\n' "$got" | wc -l | tr -d ' ')"
  if [[ "$n" == "$2" ]]; then pass "fan-out count: $1"; else fail "fan-out count: $1 (got $n finding(s), want $2)"; fi
}

if ! git --version >/dev/null 2>&1; then
  skip_env "fan-out count guard (git not available — the helper enumerates through git ls-files)"
else
  # THE TWO SURVIVORS OF #770, verbatim. CODEOWNERS:1 is the one #668 found and left.
  _fc_setup '# CODEOWNERS — Core fans out to all eight OS repos, so every change' # core:fanout-fixture
  _fc_count "the CODEOWNERS line #668 found and left is a finding" 1

  _fc_setup '--         2. `cond` gates the whole spec on the `claude` binary. Core vendors into eight OS repos' # core:fanout-fixture
  _fc_count "the nvim plugin comment is a finding" 1

  # The fleet outgrew the word list once: "eleven" was its last entry when a twelfth joined.
  _fc_setup 'Core fans out to all twelve Core-vendoring repos' # core:fanout-fixture
  _fc_count "a claim of twelve is read as a number too" 1
  _fc_setup 'Core fans out to all sixteen Core-vendoring repos' # core:fanout-fixture
  _fc_count "a claim of sixteen is read as a number too" 1

  # THE WRAPPED CLAIM. ci.yml put the verb on one comment line and the number on the NEXT,
  # so a line-based check read neither half as a claim and the defect survived a sweep that
  # was looking straight at it. Reported against the line carrying the NUMBER — the line an
  # author edits.
  _fc_setup \
    "  # or a shebang script that isn't +x sails through green and vendors into all" \
    '  # 8 repos. The audit job deliberately does NOT replicate these file-hygiene hooks' # core:fanout-fixture
  _fc_count "a claim wrapped across two comment lines is still a claim" 1
  if [[ "$(_core_fanout_count_hits "$_fc_" 10)" == claims.md:2:* ]]; then
    pass "fan-out count: a wrapped claim is reported against the line holding the number"
  else
    fail "fan-out count: a wrapped claim was reported against the verb's line, which is not the line to edit"
  fi

  # ── the legitimate other-set usages, all verbatim from the tree ─────────────
  # 8, correctly: the vendoring repos that escalate at all, minus dotfiles-Alpine (doas).
  # The arithmetic moved when dotfiles-NixOS arrived and the answer did not: it is ten minus
  # Alpine minus NixOS, which never resolves an escalator at all (no provision hook,
  # BOOTSTRAP_LOGIN_SHELL=0).
  _fc_setup '# sudo-first is right for eight repos and WRONG for dotfiles-Alpine, whose'
  _fc_count "eight repos relying on sudo-first is not a fan-out claim" 0

  # 8, correctly again, and a DIFFERENT eight: the lint-call.yml callers as #775 swept them
  # (nine minus MacBook, at the time — the fleet is ten now, which is exactly why a gate keyed
  # on the bare number would red on this line).
  _fc_setup '  # by hand and found ELEVEN defects across eight repos in three shapes:'
  _fc_count "#775's eleven-defects-across-eight-repos sweep is not a fan-out claim" 0

  # 11, correct WHEN WRITTEN and left as-is deliberately: the whole system was 8 OS + 2
  # Role + dotfiles-core, and is twelve since dotfiles-NixOS. The fixture's job is to be a
  # sentence that counts a DIFFERENT set from the fan-out, which it still is — updating the
  # number would test nothing extra and lose the "stale count, still not a fan-out claim"
  # case, which is the harder one to get right.
  _fc_setup 'a eleven-repo dotfiles system built on a three-layer model'
  _fc_count "the eleven-repo system count is not a fan-out claim" 0

  # A number that is not a count of repos at all.
  _fc_setup 'Core fans out to all ten OS repos, and 8 of them ship a Makefile.' # core:fanout-fixture
  _fc_count "a correct claim followed by an unrelated number stays clean" 0

  # THE POSITIVE CONTROL. A gate whose clean cases all pass because it matches nothing is
  # the failure mode these fixtures exist to rule out.
  _fc_setup 'A change here fans out to all ten OS repos, so the bar is high.' # core:fanout-fixture
  _fc_count "a correct claim is clean" 0
  if [[ -n "$(_core_fanout_count_hits "$_fc_" 9)" ]]; then
    pass "fan-out count: the same correct-at-10 claim IS a finding when the fleet lists 9 (the check reads the list, not a constant)"
  else
    fail "fan-out count: a claim of ten went clean against a fleet of 9 — the number is hardcoded, so the gate cannot follow os-repos.txt"
  fi

  # nvim/ IS EXCLUDED: it is vendored from dotfiles-nvim, so a count in it cannot be fixed here.
  _fc_setup 'nothing here'
  mkdir -p "$_fc_/nvim"
  printf '%s\n' '-- Core vendors into eight OS repos' >"$_fc_/nvim/spec.lua" # core:fanout-fixture
  git -C "$_fc_" add -A >/dev/null 2>&1
  _fc_count "a claim in the vendored editor is dotfiles-nvim's to fix, not a finding here" 0

  # CHANGELOG IS EXCLUDED: it records what was true when written, and rewriting old entries
  # to match today's fleet would be a lie about what shipped.
  _fc_setup 'placeholder'
  printf '%s\n' '  fan out to all eight OS repos, silently. luacheck does not help' >"$_fc_/CHANGELOG.md" # core:fanout-fixture
  git -C "$_fc_" add -A >/dev/null 2>&1
  _fc_count "a historical fan-out claim in CHANGELOG.md is not rewritten by the gate" 0

  # THE OPT-OUT ITSELF. `core:fanout-fixture` is how the cases above hold the wrong claims
  # verbatim without reddening the gate that reads this very file. An exemption nothing
  # tests is an exemption that can silently swallow a real claim, so both halves are pinned:
  # a marked line is exempt, and an unmarked one in the SAME file is still judged.
  _fc_setup \
    '# Core fans out to all eight OS repos # core:fanout-fixture' \
    '# Core fans out to all eight OS repos' # core:fanout-fixture (this physical line, too)
  _fc_count "the fixture marker exempts its own line and nothing else" 1

  # AND UNTRACKED FILES: a claim in a scratch file is not a claim the fleet ships.
  _fc_setup 'placeholder'
  printf '%s\n' '# Core fans out to all eight OS repos' >"$_fc_/scratch.md" # core:fanout-fixture
  _fc_count "an UNTRACKED file's fan-out claim is not judged" 0

  # AND BINARIES: an asset is not prose, and reading one made gawk warn about invalid
  # multibyte data on every audit run (assets/demo.gif). Skipped, not judged, and silent.
  _fc_setup 'placeholder'
  printf '\x89PNG\r\n\x1a\n\xff\xfe\x00# Core fans out to all eight OS repos\n' >"$_fc_/hero.png" # core:fanout-fixture
  git -C "$_fc_" add -A >/dev/null 2>&1
  _fc_count "a tracked BINARY file is not judged" 0
  _fc_err="$(LC_ALL=en_US.UTF-8 _core_fanout_count_hits "$_fc_" 10 2>&1 >/dev/null)"
  if [[ -z "$_fc_err" ]]; then
    pass "fan-out count: a tracked binary file draws no stderr (awk never reads it)"
  else
    fail "fan-out count: a tracked binary file drew stderr — $_fc_err"
  fi
  unset _fc_err
fi
rm -rf "$_fc_"
unset _fc_
unset -f _fc_setup _fc_count

hdr "parity coverage gate (scripts/parity-check.sh)"
PCR="$SANDBOX/parityrepo"
PCOUT="$SANDBOX/parity-run.out"

# _pc_fixture <parity-md-path> — rebuild the fixture around a given PARITY.md, run the
# real script in it, leave the output in $PCOUT and RETURN the script's exit code. Every
# needled source is copied verbatim from the real tree, so the zsh half always holds and
# only coverage can move the verdict.
#
# The rc comes back as this function's own exit status, not a variable it sets: callers
# read the output via $PCOUT rather than command substitution, because a `$(...)` call
# runs the function in a SUBSHELL and any rc it assigned there would never reach them.
_pc_fixture() {
  rm -rf "$PCR"
  mkdir -p "$PCR/scripts/lib" "$PCR/zsh" "$PCR/theme" "$PCR/lib" "$PCR/fleet"
  cp "$HERE/scripts/parity-check.sh" "$PCR/scripts/"
  cp "$HERE/scripts/lib/common.sh" "$PCR/scripts/lib/"
  cp "$HERE/lib/ux.sh" "$PCR/lib/" # common.sh sources it from the repo root
  cp "$HERE/scripts/parity-aliases.txt" "$PCR/scripts/"
  cp "$HERE/theme/palette.toml" "$PCR/theme/"
  cp "$HERE"/zsh/{00-tools,20-aliases,25-git,30-functions,35-fzf,40-bindings}.zsh "$PCR/zsh/"
  cp "$1" "$PCR/PARITY.md"
  [[ "${2:-}" == win ]] && _pc_win
  # --root at an EMPTY fleet dir, and $DOTFILES_ROOT stripped: the pwsh half must be
  # absent by construction, not by accident of the caller's environment. Without this the
  # rows below flip meaning under `make audit` (which exports DOTFILES_ROOT at the real
  # fleet) versus a bare `make test` — a test whose verdict depends on who ran it.
  env -u DOTFILES_ROOT "$PCR/scripts/parity-check.sh" --root "$PCR/fleet" --color never >"$PCOUT" 2>&1
}

# _pc_win — synthesise a dotfiles-Windows inside the fixture fleet, DERIVED FROM THE CHECKS
# ARRAY ITSELF so a check added later cannot silently stop being covered here. Without a
# Windows-present fixture the `-` (framework-default) branch and the qualified closing summary
# never execute at all: deleting the `-` handling would restore a false full pass and every
# test would stay green, since the rows below force the pwsh half to be absent.
#
# The array is EVAL'd out of the real script rather than read as text: that yields each needle
# exactly as the gate will grep for it, escapes resolved, so the fixture cannot disagree with
# the contract about what a needle says.
_pc_win() {
  local win="$PCR/fleet/dotfiles-Windows" row k l zf zn pf pn fg want i anchor
  local CHECKS=()
  rm -rf "$win"
  eval "$(sed -n '/^CHECKS=(/,/^)$/p' "$HERE/scripts/parity-check.sh")"
  for row in ${CHECKS[@]+"${CHECKS[@]}"}; do
    # The leading fields are named rather than discarded into `_`, so the split documents
    # the row format where it is parsed; only the pwsh half is written out here.
    # shellcheck disable=SC2034
    IFS='|' read -r k l zf zn pf pn <<<"$row"
    # A `count:N:` needle demands N matching LINES (pwsh binds Ctrl+R twice on purpose), so
    # the fixture has to satisfy the count, not just the string.
    want=1
    anchor=""
    case "$pn" in
    count:[0-9]*:*)
      want="${pn#count:}"
      want="${want%%:*}"
      pn="${pn#count:*:}"
      ;;
    after:*)
      # position matters for this one: write the anchor first so the needle lands BELOW it,
      # rather than relying on the order rows happen to appear in CHECKS.
      anchor="${pn#after:}"
      anchor="${anchor%%:*}"
      pn="${pn#after:*:}"
      ;;
    esac
    mkdir -p "$win/${pf%/*}"
    [[ -n "$anchor" ]] && printf '%s\n' "$anchor" >>"$win/$pf"
    i=0
    while ((i < want)); do
      printf '%s\n' "$pn" >>"$win/$pf"
      i=$((i + 1))
    done
  done
  # The palette VALUE comparison wants a real hex, not just the needle's prefix.
  fg="$(sed -nE 's/^color_fg[[:space:]]*=[[:space:]]*"(#[0-9a-f]{6})".*/\1/p' "$HERE/theme/palette.toml" | head -n1)"
  printf -- '--color=query:%s:regular\n' "$fg" >>"$win/powershell/core/10-tools.ps1"
  # ...and the alias loop wants the `provides:` contract line, built from the same manifest
  # parity-check.sh reads, so the two cannot disagree either.
  printf '# provides: %s\n' \
    "$(awk -F'|' '!/^[[:space:]]*#/ && NF >= 3 && $1 != "" { printf "%s,", $3 }' "$HERE/scripts/parity-aliases.txt")" \
    >"$win/powershell/core/00-aliases.ps1"
}

# _pc_row <label> <expected-rc> <needle-in-output> <awk-program-against-PARITY.md>
# An empty program means "the real contract, unmodified".
#
# AWK, NOT SED, for the mutations. `\n` in a sed REPLACEMENT is a GNU extension: BSD sed
# (macOS, a supported CI leg) does not expand it, so a row meant to be INSERTED would have
# merged into the following line and these negative rows would have quietly stopped testing
# the thing they are named for. A test that cannot fail is the defect this file exists to
# catch, so the mutations use only portable awk.
_pc_row() {
  local label="$1" want_rc="$2" want_txt="$3" prog="${4:-}"
  local fx="$SANDBOX/parity-fixture.md" rc=0
  if [[ -n "$prog" ]]; then awk "$prog" "$HERE/PARITY.md" >"$fx"; else cp "$HERE/PARITY.md" "$fx"; fi
  _pc_fixture "$fx" || rc=$?
  if ((rc == want_rc)) && grep -qF -- "$want_txt" "$PCOUT"; then
    pass "parity coverage: $label"
  else
    fail "parity coverage: $label (rc=$rc, wanted $want_rc; output did not contain '$want_txt')"
    grep -E "coverage|cross-shell" "$PCOUT" | sed 's/^/    /' >&2
  fi
}

# The control. If this row ever goes red the fixture drifted from the real tree, and every
# negative row below is meaningless — so it runs first.
_pc_row "the real contract is fully covered" 0 \
  "aligned PARITY.md rows have a check"

# 1. An aligned row nobody enforces — the defect #682 was filed for. It must NAME the row:
#    a bare count would send the reader diffing two lists by hand.
#
#    THIS IS ALSO THE #809 CASE NOW. Since each claim is its own PARITY.md row, widening the
#    contract means ADDING a row, and this is what fires when its needle does not follow. The
#    fixtures below anchor on `Autosuggest toggle` rather than a row that was split, so a
#    future split cannot silently turn a mutation into a no-op — a fixture that inserts
#    nothing leaves the gate green and every negative case here passes for the wrong reason.
_pc_row "an aligned row with no needle fails, and names it" 1 \
  "no check behind them: clipboard-sync" \
  '/^\| Autosuggest toggle \|/ { print "| Clipboard sync | `pbcopy` | `Set-Clipboard` | `aligned` |" } { print }'

# 2. The other direction: rename a Capability cell and its check no longer matches a row.
#    Both halves of the mapping must fire — the old key orphans, the new row is uncovered.
_pc_row "a renamed row orphans its check, and names the key" 1 \
  "match no PARITY.md table row: session-picker" \
  '{ sub(/^\| Session picker \|/, "| Session chooser |"); print }'

# 3. Two rows slugifying alike would let one row's needle certify the other — coverage
#    would read as complete while a row went untested. That is the #682 failure wearing a
#    different hat, so it is a hard fail rather than a warning.
_pc_row "two rows slugifying to one key fail" 1 \
  "both slugify to \`theme\`" \
  '/^\| Autosuggest toggle \|/ { print "| Theme | x | y | `aligned` |" } { print }'

# 4. The case the PR description got WRONG before review caught it: reclassifying a row
#    does NOT orphan its check. `deliberate`/`gap` rows may keep one (see `cheat`), and
#    only `aligned` rows are required to have one. Pinned here because the prose claimed
#    otherwise in four places, and prose is what this gate exists to stop trusting.
_pc_row "reclassifying an aligned row keeps its check valid" 0 \
  "aligned PARITY.md rows have a check" \
  '/^\| Session picker \|/ { sub(/`aligned`/, "`deliberate`") } { print }'

# 5. A misspelled status is the nastiest input this parser takes: the row stays known (so
#    its check is not orphaned) but stops being REQUIRED, quietly dropping a contract row
#    out of enforcement with the gate green. Only the three documented statuses are
#    accepted, and anything else is a hard fail naming the row and what it said.
_pc_row "an unknown status is rejected, not treated as not-aligned" 1 \
  "has status \`aligend\`" \
  '/^\| Autosuggest toggle \|/ { sub(/`aligned`/, "`aligend`") } { print }'

# 6. A run that never READ the pwsh side must not certify it. The summary line is the
#    assertion: it may not say "all aligned rows hold" when a whole shell went unread.
#    (Windows is absent from the fixture, so this pins the Core-side wording.)
_pc_fixture "$HERE/PARITY.md" || true
if grep -qF "pwsh side skipped" "$PCOUT"; then
  pass "parity coverage: a run without dotfiles-Windows says so instead of claiming both shells"
else
  fail "parity coverage: a pwsh-less run did not qualify its summary — it certified a half it never read"
fi

# 6b. A TABLE THAT IS NOT A CAPABILITY TABLE IS NOT ROWS (#820). The parser read EVERY pipe
#     table in the file and skipped only separators — so tabulating the status vocabulary
#     itself, which is prose today, would parse `aligned` as a capability whose status is
#     the prose meaning cell. This gate is BLOCKING and deliberately not scope-guarded, so a
#     pure docs edit — valid Markdown, passes markdownlint — would red `make audit` on every
#     run with a message pointing nowhere near the cause. Reproduced before fixing: the old
#     parser reported ``row `aligned` has status `the` ``.
_pc_row "a | Status | Meaning | docs table is not parsed as capability rows" 0 \
  "aligned PARITY.md rows have a check" \
  '/^## Functions/ { print ""; print "| Status | Meaning |"; print "| --- | --- |"; print "| `aligned` | the same capability, reachable the same way |"; print "| `deliberate` | intentionally different |"; print "" } { print }'

# 7. AN INDENTED ROW IS STILL A ROW. Anchoring the parser at column 0 meant a Markdown-legal
#    row with one to three leading spaces parsed as nothing: the gate reported "all 20 aligned
#    rows have a check" and exited 0 while a new aligned row sat there unenforced. Four or
#    more spaces IS an indented code block, so that one must still be ignored — both
#    directions are pinned, because a fix that swallowed code blocks would be its own bug.
_pc_row "a one-space-indented aligned row is enforced, not ignored" 1 \
  "no check behind them: clipboard-sync" \
  '/^\| Autosuggest toggle \|/ { print " | Clipboard sync | `pbcopy` | `Set-Clipboard` | `aligned` |" } { print }'
_pc_row "a 4-space-indented row is an indented code block, not a contract row" 0 \
  "aligned PARITY.md rows have a check" \
  '/^\| Autosuggest toggle \|/ { print "     | Clipboard sync | `pbcopy` | `x` | `aligned` |" } { print }'

# 8. THE WINDOWS-PRESENT PATH. Everything above forces the pwsh half to be absent, so the
#    unqualified summary never ran. With a synthetic dotfiles-Windows in place it must — and
#    it must be unqualified, because since #849 there is nothing left to qualify: EVERY row's
#    pwsh half is asserted. A skip surviving here would mean a needle went back to a sentinel.
_pc_fixture "$HERE/PARITY.md" win && _pc_win_rc=0 || _pc_win_rc=$?
_pc_win_n="$(grep -c '^–' "$PCOUT" || true)"
if ((_pc_win_rc == 0)) && ((_pc_win_n == 0)) &&
  grep -qF "all aligned rows hold across zsh + pwsh" "$PCOUT"; then
  pass "parity coverage: a Windows-present run asserts every pwsh half and skips none"
else
  fail "parity coverage: Windows-present run (rc=$_pc_win_rc, $_pc_win_n skips) did not assert every pwsh half"
  grep -E "coverage|aligned rows hold|^–" "$PCOUT" | sed 's/^/    /' >&2
fi
unset _pc_win_rc _pc_win_n

# 9. `after:` is POSITION, not presence — the one property a count cannot express. pwsh's
#    Ctrl+R re-assertion only means anything BELOW `atuin init`, because atuin ignores
#    ATUIN_NOBIND there and seizes the chord on init. Hoisting both bindings above the anchor
#    keeps the count satisfied and must still fail, or the row certifies a runtime break.
_pc_fixture "$HERE/PARITY.md" win >/dev/null 2>&1 || true
_pc_f10="$PCR/fleet/dotfiles-Windows/powershell/core/10-tools.ps1"
{
  grep -F -- "-Chord 'Ctrl+r'" "$_pc_f10"
  grep -vF -- "-Chord 'Ctrl+r'" "$_pc_f10"
} >"$_pc_f10.hoisted" && mv "$_pc_f10.hoisted" "$_pc_f10"
env -u DOTFILES_ROOT "$PCR/scripts/parity-check.sh" --root "$PCR/fleet" --color never >"$PCOUT" 2>&1 && _pc_ord_rc=0 || _pc_ord_rc=$?
if ((_pc_ord_rc == 1)) && grep -qF "BELOW 'atuin init'" "$PCOUT"; then
  pass "parity coverage: two Ctrl+R bindings both ABOVE atuin still fail — count cannot express position"
else
  fail "parity coverage: hoisting both Ctrl+R bindings above atuin was accepted (rc=$_pc_ord_rc) — the row would certify a runtime break"
  grep -E "survives atuin|history search on" "$PCOUT" | sed 's/^/    /' >&2
fi
unset _pc_f10 _pc_ord_rc

rm -rf "$PCR"
unset PCR PCOUT
unset -f _pc_fixture _pc_row _pc_win

# ── how audit-core.sh §9f CLASSIFIES that run (common.sh :: _core_parity_verdict) ──
# The rows above drive parity-check.sh directly and never reach the audit integration —
# which is where both of the falsely-complete reports review found actually lived. The
# classification is therefore a helper, and this drives it: caller renders, helper decides,
# test drives the helper (the _core_luacheck_verdict split).
_pv_is() { # _pv_is <label> <rc> <output> <expected-verdict>
  local got
  got="$(_core_parity_verdict "$2" "$3")"
  if [[ "$got" == "$4" ]]; then
    pass "parity verdict: $1"
  else
    fail "parity verdict: $1 (got '$got', wanted '$4')"
  fi
}
_pv_is "a clean both-shells run is ok-full" 0 "✓ all aligned rows hold across zsh + pwsh" ok-full
_pv_is "an absent dotfiles-Windows is ok-no-sibling, not a full pass" \
  0 "– dotfiles-Windows not checked out at /x — pwsh side not verified" ok-no-sibling
_pv_is "exit 1 is drift, whatever it printed" 1 "" drift
_pv_is "exit 2 is broken, NOT a clean contract" 2 "" broken
_pv_is "a non-standard exit is broken, not silently ok" 127 "" broken
unset -f _pv_is

# The verdict is matched on parity-check.sh's own notice wording, and §9f's whole
# classification rests on reading them. Pin both ends so a reword on either side is a
# failure HERE rather than a silently-wrong audit line — the luacheck pin's reason (:2035).
if grep -qF 'dotfiles-Windows not checked out' "$HERE/scripts/parity-check.sh"; then
  pass "parity verdict: parity-check.sh still emits the notice _core_parity_verdict reads"
else
  fail "parity verdict: parity-check.sh reworded the notice _core_parity_verdict matches on — §9f will misclassify"
fi
if _audit_grep -q '_core_parity_verdict'; then
  pass "parity verdict: the audit's §9f classifies via the helper, not an inline if-chain"
else
  fail "parity verdict: nothing in the audit uses _core_parity_verdict any more — §9f's classification is untestable again"
fi
# CORE_JSON=1 is EXPORTED by `audit --json` and silences common.sh's skip(), which is where
# both notices above come from. Without the reset at the child boundary a --json run
# classifies every box as ok-full — it reported a full zsh+pwsh pass on a box with no pwsh
# file. That reset is one token with no runtime symptom in a normal run, so it is pinned.
if _audit_grep -q 'CORE_JSON=0 "\$HERE/scripts/parity-check.sh"'; then
  pass "parity verdict: §9f clears CORE_JSON at the child boundary (a --json run would else read no notices)"
else
  fail "parity verdict: §9f no longer clears CORE_JSON for the parity child — --json runs will report a full pass on a box with no pwsh file"
fi

# ── _core_vendor_consumer_hits: a vendored entry script's REAL consumers (#975) ──────
# The gate audit §5l rests on. Fixture-driven in both directions like the gitleaks matcher
# above: the finding it exists for is a script that was MENTIONED everywhere (its core.vendor
# entry, a README) and RUN nowhere, so the negative cases are the ones that matter.
hdr "_core_vendor_consumer_hits (vendored entry consumers)"
_vcf="$(mktemp -d "$SANDBOX/vconsumer.XXXXXX")"
mkdir -p "$_vcf/.github/workflows" "$_vcf/test" "$_vcf/core/scripts"
_vc_is() { # _vc_is <label> <expected, space-joined, C-sorted>
  local got
  got="$(_core_vendor_consumer_hits "$_vcf" check-links.sh | LC_ALL=C sort | tr '\n' ' ')"
  got="${got% }"
  if [[ "$got" == "$2" ]]; then
    pass "vendored consumers: $1"
  else
    fail "vendored consumers: $1 (want '$2', got '$got')"
  fi
}
_vc_is "an empty repo has no consumer" ""
printf '%s\n' 'Run core/scripts/check-links.sh after a sync.' >"$_vcf/README.md"
printf 'check: lint\n\t@# core/scripts/check-links.sh would go here — see #852\n\t@true\n' >"$_vcf/Makefile"
_vc_is "prose, and a Makefile comment about the script, are mentions — not consumers" ""
printf 'check: lint\n\t@core/scripts/check-links.sh --require .config/zsh/80-os.zsh\n' >"$_vcf/Makefile"
_vc_is "a Makefile recipe that runs the script is a consumer" "Makefile"
printf 'jobs:\n  links:\n    steps:\n      - run: core/scripts/check-links.sh\n' >"$_vcf/.github/workflows/check.yml"
printf '#!/usr/bin/env bash\ncore/scripts/check-links.sh "$@"\n' >"$_vcf/test/links.sh"
_vc_is "a workflow step and a test/ script count too, each file once" ".github/workflows/check.yml Makefile test/links.sh"
printf '#!/usr/bin/env bash\necho "I am check-links.sh"\n' >"$_vcf/core/scripts/check-links.sh"
_vc_is "the vendored copy under core/ is not its own consumer" ".github/workflows/check.yml Makefile test/links.sh"
_vc_is_other="$(_core_vendor_consumer_hits "$_vcf" check-capabilities.sh)"
if [[ -z "$_vc_is_other" ]]; then
  pass "vendored consumers: a different script's name is not matched by these files"
else
  fail "vendored consumers: check-capabilities.sh reported consumers in a fixture that never names it: $_vc_is_other"
fi
unset -f _vc_is
unset _vcf _vc_is_other

# ── the SECOND fleet list: scripts/fleet-protection.sh's REPOS array ─────────────────
# Every other fleet script reads scripts/os-repos.txt through load_os_repos, and #669
# deleted the three hardcoded fallback arrays precisely so a repo registered in the file
# could not silently vanish from a gate. fleet-protection.sh kept an array anyway, and for
# a real reason: it also audits dotfiles-core itself, and it asks GitHub rather than the
# disk, so it needs no checkout and cannot be driven by a list of vendoring targets alone.
#
# That left it as the one fleet list NOTHING compared to os-repos.txt — verified when
# dotfiles-NixOS was added as the tenth repo: no audit fragment, no test fragment and no
# workflow referenced it. The failure mode is the quiet one. A repo missing from this
# array is not a red gate; it is branch protection that nobody is auditing, on a repo that
# looks covered because every OTHER register lists it.
#
# BIDIRECTIONAL, deliberately. The §5f ledger's own integrity check
# (scripts/test/36-bootstrap-lib.sh) only asserts ledger ⊆ os-repos.txt, which catches a
# typo but NOT an omission — and an omission is exactly what the next `os-repos.txt +1`
# produces. Both directions, so adding the eleventh repo cannot repeat this.
hdr "fleet-protection.sh's REPOS array (the second fleet list)"
_fp_file="$HERE/scripts/fleet-protection.sh"
if [[ ! -r "$_fp_file" ]]; then
  fail "fleet-protection: $_fp_file is unreadable — the branch-protection audit's scope cannot be checked"
elif ! load_os_repos; then
  skip_env "fleet-protection REPOS array ($CORE_OS_REPOS_ERR — cannot enumerate the fleet)"
else
  # The array as the script declares it, spanning its continuation lines: everything
  # between `REPOS=(` and the closing paren.
  _fp_have="$(sed -n '/^REPOS=(/,/)/p' "$_fp_file" | grep -o 'dotfiles-[A-Za-z]*' | sort -u)"
  # What it must equal: the vendoring fleet plus Core itself, which is a row here and in
  # no other register (it is the repo the others vendor FROM).
  _fp_want="$(printf '%s\ndotfiles-core\n' "${CORE_OS_REPOS[@]}" | sort -u)"
  if [[ "$_fp_have" == "$_fp_want" ]]; then
    pass "fleet-protection: REPOS == scripts/os-repos.txt + dotfiles-core ($(printf '%s\n' "$_fp_have" | grep -c .) repos)"
  else
    _fp_missing="$(comm -13 <(printf '%s\n' "$_fp_have") <(printf '%s\n' "$_fp_want") | paste -sd' ' -)"
    _fp_extra="$(comm -23 <(printf '%s\n' "$_fp_have") <(printf '%s\n' "$_fp_want") | paste -sd' ' -)"
    [[ -n "$_fp_missing" ]] &&
      fail "fleet-protection: REPOS is MISSING $_fp_missing — that repo's branch protection is audited by nothing; add it to the array in scripts/fleet-protection.sh"
    [[ -n "$_fp_extra" ]] &&
      fail "fleet-protection: REPOS names $_fp_extra, which scripts/os-repos.txt does not — a retired repo left in the array reports a ruleset nobody owns"
  fi
  unset _fp_have _fp_want _fp_missing _fp_extra
fi
unset _fp_file

# ── the App-installation register (scripts/fleet-app-scope.sh, #1071) ────────────────
# The THIRD fleet list problem, and the one that had no list at all: the repos the fan-out's
# GitHub App is installed on. `sync-fanout.yml` passes no `repositories:` when it mints, so
# the token's reach IS the installation — a fact that lives on github.com, in no checkout,
# and was compared to scripts/os-repos.txt by nothing. dotfiles-NixOS was registered as the
# tenth repo (#1064) and never added to the installation, so v7.9.0 synced all ten targets
# and 403'd on the tenth push.
#
# scripts/fleet-app-scope.sh now asks GitHub that question. What CAN be asserted offline is
# the derivation it asks with — which is exactly the part that rotted last time.
hdr "fleet-app-scope.sh (the App-installation register)"
_fas="$HERE/scripts/fleet-app-scope.sh"
if [[ ! -r "$_fas" ]]; then
  fail "fleet-app-scope: $_fas is unreadable — the App installation's scope is checked by nothing"
else
  # 1. It reads the fleet through the ONE reader and keeps no second copy of the list —
  # the #669 property, asserted because a register that hardcoded the fleet would drift
  # into the very failure it exists to catch. Matched on the ASSIGNMENT sigil, not the bare
  # word: a `dotfiles-…` in a comment is prose, and this file's header is full of it.
  if grep -q 'load_os_repos' "$_fas"; then
    pass "fleet-app-scope: enumerates the fleet through load_os_repos (#669)"
  else
    fail "fleet-app-scope: does not call load_os_repos — it must not keep its own copy of the fleet list"
  fi
  _fas_arrays="$(grep -cE '^[A-Za-z_]*REPOS=\(' "$_fas")"
  if [[ "$_fas_arrays" == 1 ]]; then
    pass "fleet-app-scope: exactly one repo array (EXTRA_REPOS) — no second fleet list"
  else
    fail "fleet-app-scope: $_fas_arrays repo array(s) declared; only EXTRA_REPOS may exist, or the fleet list has been copied"
  fi

  # 1b. A MISSING repo is CLASSIFIED before its row is composed, because the two kinds of
  # install fail differently and an operator acts on the difference. A fan-out target the
  # App cannot reach 403s on a push at the END of a release (#1071). A self-PR exception
  # (EXTRA_REPOS) never reaches a push at all: the mint INSIDE that repo 404s, its bots
  # fall back to GITHUB_TOKEN, and their jobs stay green while their PRs sit BLOCKED. The
  # row printed one sentence over both until #1116, where it told a reader that
  # dotfiles-Windows — which nothing pushes to — was about to 403 a release.
  #
  # Assert the DERIVATION, not the English: the classification must read the fan-out list,
  # so a later edit cannot quietly collapse the two kinds back into one sentence. Matched
  # on the subscript sigil — `CORE_OS_REPOS[*]` is the membership test and nothing else in
  # this script spells it that way, while the bare name also appears in prose and in the
  # expected-set build.
  if grep -qF 'CORE_OS_REPOS[*]' "$_fas"; then
    pass "fleet-app-scope: a MISSING row is classified against the fan-out list (#1116)"
  else
    fail "fleet-app-scope: nothing tests membership of CORE_OS_REPOS[*] — the MISSING row can no longer tell a fan-out target's 403 from a self-PR install's silent GITHUB_TOKEN fallback (#1116)"
  fi

  # 2. The four exceptions beside the fan-out targets are the ones GITHUB-APP-AUTH.md names.
  # ONE DIRECTION, deliberately: every repo the script expects must be documented, because
  # an undocumented expectation is how the next reader "fixes" the script. The reverse — the
  # doc naming a repo the script does not expect — is caught at RUNTIME by the register's own
  # EXTRA finding, loudly, against the live installation. Asserting it here would mean
  # parsing English prose, which fails the day someone rewords a sentence.
  #
  # PARSE EVERY token in the array, not just the `dotfiles-` ones. The old parse was
  # `grep -o 'dotfiles-[A-Za-z]*'`, which cannot match `htpx` — so the forbidden check below
  # was reading a list the one name it forbids could never appear in. That was harmless only
  # while dotfiles-Windows was ALSO forbidden and did match; with Windows now expected
  # (#1110), the narrow parse would have left the whole assertion vacuous.
  #
  # One line, bounded by its own `)`: the declaration is single-line today, and a parse that
  # quietly read half a multi-line one would under-report exactly the way the old one did.
  # _fas_singleline says whether that assumption still holds, and is asserted, not assumed.
  _fas_singleline="$(awk '/^EXTRA_REPOS=\(/ { print ($0 ~ /\)/) ? "yes" : "no"; exit }' "$_fas")"
  _fas_extra="$(awk '/^EXTRA_REPOS=\(/ {
      sub(/^EXTRA_REPOS=\(/, ""); sub(/\).*$/, "")
      n = split($0, a, /[ \t]+/)
      for (i = 1; i <= n; i++) if (a[i] != "") print a[i]
      exit
    }' "$_fas" | sort -u)"
  _fas_doc="$HERE/GITHUB-APP-AUTH.md"
  if [[ "$_fas_singleline" != yes ]]; then
    fail "fleet-app-scope: EXTRA_REPOS is no longer a single-line declaration — the parse below reads one line, so a name on any other line would go unchecked by both assertions here"
  elif [[ ! -r "$_fas_doc" ]]; then
    fail "fleet-app-scope: GITHUB-APP-AUTH.md is unreadable — cannot check the expected install set against its install list"
  elif [[ -z "$_fas_extra" ]]; then
    fail "fleet-app-scope: EXTRA_REPOS parsed empty — the expected install set is the fan-out targets alone, which omits dotfiles-core, dotfiles-web, dotfiles-Windows and dotfiles-nvim"
  else
    # The install list lives in one section; read only that, so an unrelated mention of a
    # repo elsewhere in the doc cannot satisfy this.
    _fas_sec="$(sed -n '/^## Where the App is installed/,/^## /p' "$_fas_doc")"
    _fas_undoc=''
    for _fas_r in $_fas_extra; do
      grep -qF "$_fas_r" <<<"$_fas_sec" || _fas_undoc="$_fas_undoc $_fas_r"
    done
    if [[ -z "$_fas_undoc" ]]; then
      pass "fleet-app-scope: every EXTRA_REPOS entry is named in GITHUB-APP-AUTH.md's install list"
    else
      fail "fleet-app-scope: EXTRA_REPOS expects$_fas_undoc, which GITHUB-APP-AUTH.md's \"Where the App is installed\" does not name — document it there or stop expecting it"
    fi
    # The repo the doc says must NOT be reachable. A token minted for this installation
    # carries contents+workflows:write, so an expected-set entry here would make the
    # register bless reach the fleet deliberately withheld. `dotfiles-Windows` was on this
    # list until #1110: its three sync bots now open App-authored self-PRs
    # (dotgibson/dotfiles-Windows#268), which is the same justification dotfiles-core holds,
    # so the doc moved it from withheld to expected and this list moved with it. htpx only
    # MINTS; a minted token's reach is decided by the installation on the other repos.
    _fas_withheld='htpx' # a LIST, because it has held two names and may again
    _fas_forbidden=''
    for _fas_r in $_fas_withheld; do
      grep -qx "$_fas_r" <<<"$_fas_extra" && _fas_forbidden="$_fas_forbidden $_fas_r"
    done
    if [[ -z "$_fas_forbidden" ]]; then
      pass "fleet-app-scope: expects no install on htpx (GITHUB-APP-AUTH.md withholds it — it only mints)"
    else
      fail "fleet-app-scope: EXTRA_REPOS expects$_fas_forbidden installed, which GITHUB-APP-AUTH.md deliberately withholds"
    fi
    unset _fas_sec _fas_undoc _fas_r _fas_withheld _fas_forbidden
  fi

  # 3. The CLI contract, run for real — both arms exit before the script touches gh, so
  # this is hermetic. --help's flags are the ones sync-fanout.yml and fleet-app-scope.yml
  # actually pass; a rename that misses a caller is the failure this catches.
  if _fas_help="$("$_fas" --help 2>&1)"; then
    _fas_missing_flag=''
    for _fas_f in --check --reach-only --require; do
      grep -qF -- "$_fas_f" <<<"$_fas_help" || _fas_missing_flag="$_fas_missing_flag $_fas_f"
    done
    if [[ -z "$_fas_missing_flag" ]]; then
      pass "fleet-app-scope: --help exits 0 and documents --check/--reach-only/--require"
    else
      fail "fleet-app-scope: --help does not document$_fas_missing_flag"
    fi
    unset _fas_missing_flag _fas_f
  else
    fail "fleet-app-scope: --help exited non-zero ($?) — the register family's help contract"
  fi
  "$_fas" --no-such-flag >/dev/null 2>&1
  _fas_rc=$?
  if ((_fas_rc == 2)); then
    pass "fleet-app-scope: an unknown flag exits 2 (usage), not 1 (finding) or 3 (unread)"
  else
    fail "fleet-app-scope: an unknown flag exited $_fas_rc; 2 is usage, and 1/3 are verdicts a CI caller acts on"
  fi
  unset _fas_help _fas_rc _fas_arrays _fas_extra _fas_singleline _fas_doc
fi

# 4. THE WIRING, not just the script. A register nothing calls is a register nobody runs,
# and the release-path caller is the one that matters: sync-fanout.yml checks the install
# reach BEFORE it clones, with the targets of the run in hand (`--require`), so a subset
# backfill is not failed over a repo it will never push to.
_fas_fanout="$HERE/.github/workflows/sync-fanout.yml"
_fas_wf="$HERE/.github/workflows/fleet-app-scope.yml"
if [[ ! -r "$_fas_fanout" ]]; then
  fail "fleet-app-scope: $_fas_fanout is unreadable — cannot check that the fan-out preflights the App's reach"
elif ! grep -qE 'fleet-app-scope\.sh.*--reach-only.*--check.*--require' "$_fas_fanout"; then
  fail "fleet-app-scope: sync-fanout.yml no longer preflights the install reach with --reach-only --check --require — a missing target is back to 403ing on the push (#1071)"
else
  pass "fleet-app-scope: sync-fanout.yml preflights the install reach against this run's targets"
fi
# NOT asserted on sync-fanout.yml, deliberately. The verb its preflight spends is metadata,
# and the first instinct was to gate on the mint naming it — but run 35130825192 read
# /installation/repositories with a token minted for contents+pull-requests+workflows and no
# metadata line, so narrowing keeps the mandatory grant. Gating on the line would red the
# suite over a removal that breaks nothing, which is how a gate teaches people to ignore it.
# The line stays in the workflow for legibility; fleet-app-scope.yml's mint IS asserted below,
# because metadata is the only verb it asks for and an empty `with:` there is a real defect.
# The weekly register's own mint must cover the WHOLE installation: a `repositories:` list
# would scope the token to the repos we asked about, which is the question answering itself.
if [[ ! -r "$_fas_wf" ]]; then
  fail "fleet-app-scope: .github/workflows/fleet-app-scope.yml is missing — nothing checks the App's reach on a schedule"
elif grep -qE '^ *repositories:' "$_fas_wf"; then
  fail "fleet-app-scope: fleet-app-scope.yml's mint passes repositories: — a scoped token reports only the repos it was scoped to, so the check would confirm itself"
elif ! grep -q 'permission-metadata: read' "$_fas_wf"; then
  fail "fleet-app-scope: fleet-app-scope.yml's mint does not request metadata: read — the reach read needs it"
else
  pass "fleet-app-scope: the weekly mint covers the whole installation (no repositories:) with metadata: read alone"
fi
unset _fas_fanout _fas_wf _fas

# ── rule 8's job counts (modern-baseline.yml's prose ↔ the walk that enforces it) ────
# THE §9m SHAPE, on a different source of truth. One truth — the job walk inside
# scripts/check-modern.sh — several sentences quoting it, and nothing reading the two
# together. modern-baseline.yml's rule 8 claimed "all 47 runner jobs here already set one"
# and "cheap while the fleet is at 47/47" against a tree holding 58: eleven runner jobs had
# been added over time and the rationale was never touched (#1083).
#
# A stale number here is not cosmetic. Rule 8's whole argument is that the property is held
# UNIVERSALLY today and the floor is therefore cheap to encode — "58/58" IS the evidence for
# "cheap", so "47/47" over a tree of 58 quietly withdraws the argument while looking like it
# still makes it.
#
# KEYED ON THE CLAIM, NOT THE NUMBER — §9m's rule, for §9m's reason. Three different numbers
# are correct in this one comment about three different sets: runner jobs, reusable-call
# jobs, and the six *-call.yml@vN workflows Core owns. A check on bare integers would red on
# legitimate lines, so each claim is matched by the sentence that commits it to a set, and a
# claim the gate can no longer FIND is a finding too — otherwise rewording the prose silently
# retires the check.
#
# The counts come from `check-modern.sh --job-census`, which is the same walk rule 8 filters.
# A second walk here would be a second definition of "runner job" — the drift class this
# gate exists to close.
hdr "check-modern rule 8's job counts (the prose ↔ the walk)"
_jc_mb="$HERE/scripts/modern-baseline.yml"
_jc_tf="$HERE/scripts/test/61-check-modern.sh"
_jc_cm="$HERE/scripts/check-modern.sh"
if [[ ! -r "$_jc_mb" || ! -r "$_jc_tf" || ! -x "$_jc_cm" ]]; then
  fail "rule 8 job counts: check-modern.sh, modern-baseline.yml or 61-check-modern.sh is missing — the counts are gated by nothing"
# `env -u GIT_CONFIG_GLOBAL -u GIT_CONFIG_SYSTEM`, and it is load-bearing. This suite
# exports both as /dev/null from scripts/test/30-release-tooling.sh so a developer's real
# signing config cannot reach the fixtures — an EXPORT out of a sourced fragment, so every
# later fragment inherits it, this one included. The census is not a fixture: it reads the
# REAL tree through `git ls-files`, and on the Alpine and Arch legs the repo is owned by
# the host uid while the audit runs as root in the container, so git needs the
# `safe.directory` those legs set in the GLOBAL config. Hidden behind /dev/null, git
# refuses the repo, _audit_ls swallows the error, and the inventory comes back empty —
# which is how this gate first went red on exactly those two legs and nowhere else.
elif ! _jc_census="$(env -u GIT_CONFIG_GLOBAL -u GIT_CONFIG_SYSTEM "$_jc_cm" --job-census 2>&1)"; then
  fail "rule 8 job counts: check-modern.sh --job-census failed — $_jc_census"
elif [[ ! "$_jc_census" =~ ^workflows=([0-9]+)[[:space:]]runner=([0-9]+)[[:space:]]call=([0-9]+)$ ]]; then
  fail "rule 8 job counts: --job-census answered '$_jc_census', not 'workflows=N runner=X call=Y'"
elif [[ "${BASH_REMATCH[1]}" == 0 ]]; then
  # CANNOT READ IS NEVER A PASS, and it is never a FAIL either: an inventory of nothing
  # cannot judge a claim about 58 runner jobs, and saying "the tree holds 0" would be this
  # gate inventing a finding out of its own blindness.
  skip_env "rule 8 job counts (the workflow inventory is empty — git enumerated nothing here, so the counts cannot be taken)"
else
  _jc_runner="${BASH_REMATCH[2]}"
  _jc_call="${BASH_REMATCH[3]}"
  _jc_bad=""
  # $1 file, $2 extractor with ONE capture, $3 the number the walk produces, $4 the claim.
  # `s|…|` and not `s/…/`: two of the patterns match a fraction and carry a literal slash.
  _jc_claim() {
    _jc_got="$(sed -nE "s|.*$2.*|\1|p" "$1" | head -n1)"
    if [[ -z "$_jc_got" ]]; then
      _jc_bad="$_jc_bad
  ${1##*/}: no line makes the \"$4\" claim any more — restore the sentence, or teach this check its new wording"
    elif [[ "$_jc_got" != "$3" ]]; then
      _jc_bad="$_jc_bad
  ${1##*/}: \"$4\" says $_jc_got, the walk counts $3"
    fi
  }
  _jc_claim "$_jc_mb" 'All ([0-9]+) runner' "$_jc_runner" 'all N runner jobs already set one'
  _jc_claim "$_jc_mb" 'fleet is at ([0-9]+)/[0-9]+' "$_jc_runner" 'the fleet is at N/N'
  _jc_claim "$_jc_mb" 'fleet is at [0-9]+/([0-9]+)' "$_jc_runner" 'the fleet is at N/N (the denominator)'
  _jc_claim "$_jc_mb" 'lands job ([0-9]+) without' "$((_jc_runner + 1))" 'expensive once someone lands job N+1'
  _jc_claim "$_jc_mb" 'there are ([0-9]+), every one a notify' "$_jc_call" 'there are N reusable-call jobs'
  _jc_claim "$_jc_tf" '# ([0-9]+) jobs in this repo are exactly' "$_jc_call" 'N jobs are exactly that shape'
  if [[ -z "$_jc_bad" ]]; then
    pass "rule 8's counts match the walk ($_jc_runner runner jobs, $_jc_call reusable-call jobs)"
  else
    fail "rule 8's rationale quotes a job count the walk does not produce — fix the prose; ./scripts/check-modern.sh --job-census prints both numbers"
    fail_detail "${_jc_bad#$'\n'}"
  fi
  unset -f _jc_claim
  unset _jc_runner _jc_call _jc_bad _jc_got
fi
unset _jc_mb _jc_tf _jc_cm _jc_census
