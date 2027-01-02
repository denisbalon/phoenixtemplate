# Changelog

All notable changes per `VERSION` bump. Per the `gogogo!` on-branch per-node cadence (B-044), every commit on a feature branch bumps `VERSION` and adds its own entry here in the same commit.

Format: `## v<X.Y.Z> — YYYY-MM-DD` followed by bullets, optionally grouped by area.

---

## v1.68.8 — 2027-01-02

**Discover targets via the Issues `since` endpoint in stable creation order (addresses PR #37 re-review — 1 Strong; D-051).** Paging the pulls list by `updated` (v1.68.7) is unstable: a row whose `updated_at` changes mid-traversal can shift to an already-read page and be silently skipped (page 1 `[41,40]`; PR 39 gets a comment; page 2 becomes `[40,38]`, omitting 39). Discovery now uses the **Issues** REST endpoint's **server-side `since`** filter (`repos/…/issues?state=all&sort=created&direction=desc&since=$TS&per_page=100`, `--paginate`), paged in stable **creation** order, selecting PR rows by `.pull_request`; `$TS` is set **one second before dispatch** (inclusive-cutoff overlap for second-precision timestamps) and PR numbers are **deduplicated**. The `run-id:` trailer attribution and `incomplete`-on-failure reporting are unchanged. Touches: `templates/.claude/skills/review/SKILL.md` (steps 3–4), `docs/spec.md` (D-051 note), `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green. Patch bump.

## v1.68.7 — 2027-01-02

**Discover targets via the authoritative REST list, not the search index (addresses PR #37 re-review — 1 Strong; D-051).** v1.68.6's `gh pr list --search "updated:>=$TS"` reads GitHub's **eventually-consistent search index**, which can silently omit a just-opened/closed gap target below the result limit (a documented GitHub behavior) — so the gap PR stays invisible without tripping the `incomplete` guard. Discovery now uses the **authoritative List-pull-requests REST endpoint** (`gh api "repos/…/pulls?state=all&sort=updated&direction=desc&per_page=100" --paginate`), filtering `updated_at >= $TS` **locally**; the `run-id:` trailer remains the attribution check, and enumeration failure/truncation reports `incomplete`. Touches: `templates/.claude/skills/review/SKILL.md` (step 4), `docs/spec.md` (D-051 note), `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green. Patch bump.

## v1.68.6 — 2027-01-02

**Activity-window target discovery + paginate the list (addresses PR #37 re-review — 1 Strong; D-051).** The snapshot∪live-open union still missed a PR that opened, received this run's review, **and closed** all within the snapshot→dispatch gap (in neither list — no signal to even report incomplete), and `gh pr list` silently defaulted to 30 targets (a real bug for repos with >30 open PRs). Step 3 now records a dispatch-window start timestamp `$TS`; step 4 discovers candidates by **activity since `$TS`, any state** (`gh pr list --state all --search "updated:>=$TS" --limit 500`, paginated), unions with the snapshot targets, collects each by number, attributes by the `run-id:` trailer, and reports the collection **incomplete** if discovery fails or hits the limit. Closes both the default-30 pagination bug and the open-review-close-in-gap race. Touches: `templates/.claude/skills/review/SKILL.md` (steps 3–4), `docs/spec.md` (D-051 note), `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green. Patch bump.

## v1.68.5 — 2027-01-02

**Check personal-skill-first + reconcile gap-opened targets (addresses PR #37 re-review — 2 Strong; D-051).** **Strong 1:** A-025's Check resolved project-local before user-level, but Claude Code gives the **personal** skill precedence when both `review` skills exist — so a stale personal skill + fresh project skill printed `adopted` while `/review` actually used the old shared-file skill. The Check now resolves **personal-first** to match Claude Code's precedence. **Strong 2:** the step-3 snapshot and the reviewer's live PR enumeration are separate reads, so a PR opening/reopening in the snapshot→dispatch gap was reviewed but dropped by snapshot-only collection. Step 4 now collects the **union** of snapshot targets and live-open numbers by number (through closure), attributes a review carrying **this run's `run-id:` trailer** to this dispatch even with no snapshot baseline, and reports the collection **incomplete** if the target set can't be reconciled. Touches: `ADOPTION.md` (A-025 Check), `templates/.claude/skills/review/SKILL.md` (step 4), `docs/spec.md` (D-051 note), `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green. Patch bump.

## v1.68.4 — 2027-01-02

**Active-dispatcher-aware A-025 Check + collect targets by number through close (addresses PR #37 re-review — 2 Strong; D-051).** **Strong 1:** A-025's Check looked only at a project-local `.claude/skills/review/SKILL.md`, so a project using the **user-level** `~/.claude/skills/review/SKILL.md` with an old project rubric printed `inert` — hiding the rubric update so clean reviews never satisfied step 5 — and it printed `adopted` when the rubric was missing. The Check now **resolves the active dispatcher** (project-then-user), returns `inert` only when neither exists, and treats a missing rubric under an active dispatcher as `not-adopted`. **Strong 2:** step 4 fetched only **still-open** PRs, so a target that **closed** between dispatch and collection lost its verdict silently (possibly reported as "nothing posted"). The step-3 snapshot now captures the **target PR numbers**, step 4 collects them **by number regardless of open/closed state** (reporting *unconfirmed* if any can't be collected), and the **live-open** set is re-queried separately for auto-advance eligibility. Touches: `templates/.claude/skills/review/SKILL.md` (steps 3–4), `ADOPTION.md` (A-025 Check), `docs/spec.md` (D-051 note), `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green. Patch bump.

## v1.68.3 — 2027-01-02

**Harden the run-id mechanism + tie rubric into A-025 (addresses PR #37 re-review — 3 Strong; D-051).** The run-id attribution proved out live (the reviewer echoed the passed `run-id:` trailer). Three refinements: **(1)** the step-3 dispatch example now **generates + retains** `RUN_ID` before the command-scoped env assignment, so the dispatcher keeps its own copy to compare against the GitHub trailer (the inline-assignment form left it with none); **(2)** step-4 reporting is split into three non-conflated facts — *new activity* (id > snapshot), *this dispatch's verdict* (matching `run-id:` trailer), *applies to live head* (`commit_id` == tip) — with new-activity-without-trailer reported as **unconfirmed attribution**, not "this dispatch posted it"; **(3)** A-025 adds `docs/pr_review_instructions.md` to Affects + Adopt and its Check verifies **both** sides of the run-id contract (the skill consumes `PHX_REVIEW_RUN_ID`/`run-id:`, the rubric emits it) — adopting only the dispatcher leaves clean reviews that post but never auto-advance. Touches: `templates/.claude/skills/review/SKILL.md` (steps 3–4), `ADOPTION.md` (A-025 Affects/Check/Adopt), `docs/spec.md` (D-051 note), `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green. Patch bump.

## v1.68.2 — 2027-01-02

**Run-id attribution for the relay + fix the step-4 contradiction (addresses PR #37 re-review — 2 Strong; D-051).** **Strong 1:** an id above the pre-dispatch snapshot only proves an artifact post-dates the baseline — not that *this* run posted it, so a concurrent **independent** reviewer's clean review could be accepted as this dispatch's verdict. Step 3 now generates a per-dispatch **`PHX_REVIEW_RUN_ID`** nonce and passes it through the **environment** (never the `review-post!` prompt); `pr_review_instructions.md` item 4 has the reviewer echo it as a `run-id:` trailer in the overall review; step 5 condition (a) requires the clean tip verdict to carry **this** run-id (fail-closed: no match ⇒ no auto-advance, re-dispatch). **Strong 2:** step 4's opening still said "no fresh artifacts at the live head ⇒ nothing posted," contradicting the later (correct) paragraph that a head-move leaves fresh artifacts on the previous head — corrected to defer to the snapshot test, and A-025's **What** aligned. Touches: `templates/.claude/skills/review/SKILL.md` (steps 3–5), `templates/docs/pr_review_instructions.md` (item 4), `ADOPTION.md` (A-025 What), `docs/spec.md` (D-051 note), `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green. Patch bump.

## v1.68.1 — 2027-01-02

**Fix A-025's self-defeating Check + add fresh-artifact discipline to the relay (addresses PR #37 re-review — 2 Strong; D-051).** **Strong 1:** A-025's Check grepped for the *absence* of `output-last-message`, but the hardened skill still contains that literal in the text *prohibiting* file capture — so the Check always reported `not-adopted` even after a correct re-sync. Replaced with a **positive marker** (`grep -q 'GitHub is the only source of truth'`) + inert-if-absent guard + a note to check any host-local dispatch rule separately. **Strong 2:** with GitHub as the sole source of truth, the relay must tell **this dispatch's** artifacts from pre-existing ones — otherwise a **failed** dispatch (rate limit / preamble-only) leaves the previous clean review in the results and step 5 could auto-advance on it. Step 3 now **snapshots** each open PR's max review/comment id before dispatch; step 4 **paginates** both post-dispatch queries and separates "posted by this dispatch" (id > snapshot) from "applies to the live head" (`commit_id` == tip) — tip-absence alone no longer means "nothing posted," since the head can move during the dispatch; step 5 condition (a) requires the clean tip verdict to be **from this dispatch**, never a pre-existing one. Touches: `ADOPTION.md` (A-025 Check), `templates/.claude/skills/review/SKILL.md` (steps 3–5), `docs/spec.md` (D-051 refinement note), `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green. Patch bump.

## v1.68.0 — 2027-01-02

**Review relay is GitHub-only; drop the shared `--output-last-message` file (D-051, A-025).** The `review` dispatch hardcoded `--output-last-message /tmp/codex-review.txt` — a fixed, **shared** path — in both the skill and the host dispatch rule. On a multi-project box, concurrent review dispatches clobber that one file, so a session reading it relays **another session's** output (observed 2027-01-02: a phoenixtemplate review written at 15:20 was read by a concurrent phoenixtgdashboard dispatch at 15:28, which relayed the wrong repo's result and left its own PR unreviewed). Codex posts every artifact to GitHub itself (including its summary review), so the file was a redundant second source of truth. Fix: step 3 now dispatches `codex exec resume <uuid> "review-post!"` with **no** output file; step 4 is hardened — **GitHub is the only source of truth**, never a local file, and a run with no fresh artifacts at the live head is reported as "nothing posted." New **D-051** (decision + incident) and **A-025** (re-sync the review skill; drop any host-local file capture); watermark → A-025. Touches: `templates/.claude/skills/review/SKILL.md` (steps 3–4), `docs/spec.md` (D-051), `ADOPTION.md` (A-025) + `templates/.claude/kit-adopted-through`, `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`; the host-local `~/.claude/CLAUDE.md` dispatch rule drops the file separately (host config, not a kit artifact). All six linters + smoke-test green. Minor bump (adoptable skill-behavior change).

## v1.67.12 — 2027-01-02

**Reframe the server-side option as a mitigation, not a closure (addresses PR #36 re-review — 1 Strong; A-024 + D-050 + B-060).** Codex accepted the residual (0 Blocks) but flagged that v1.67.11 overstated the protection: a required `phoenix/clean-review` status check + require-up-to-date verifies only the **context state on the commit**, not the `target_url`/`description` PR+reviewed-base binding the local hook reads (those are display metadata GitHub does not enforce) — so for two PRs sharing a head SHA the other PR's success can satisfy GitHub's rule, and up-to-date checks base *inclusion*, not the reviewed base. Corrected A-024, D-050, B-060, and the `merge-deploy.sh` comment to describe the combination as a **mitigation, not a full closure** (no native-GitHub rule verifies PR + reviewed-base + verdict together; the binding stays locally-checked), and to frame the prerequisite as a **merge identity subject to the branch rules** (bypass being a repo-config choice) rather than specifically "non-admin." Doc-only. Touches: `templates/scripts/merge-deploy.sh` (comment), `docs/spec.md` (D-050, B-060 step 3), `ADOPTION.md` (A-024 disclosure), `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green; shellcheck clean. Patch bump.

## v1.67.11 — 2027-01-02

**Disclose the merge-time authorization window at opt-in + drop the unsupported timing claim (addresses PR #36 re-review — 1 Strong; B-060 + D-050 + A-023/A-024).** Codex accepted the residual (0 Blocks) and asked that downstream operators see the limitation where they opt in, and that the docs drop the unsupported "sub-second" duration estimate. Fixes: **ADOPTION A-024** now discloses the merge-time window (the node re-validates head+base+verdict but GitHub pins only the head, so base/verdict can change between validation and merge) and frames it as a **per-repo decision** — close it with a non-admin merge identity + a required `phoenix/clean-review` check + require-up-to-date, or consciously accept it as this repo does (D-050); **A-023** gains a pointer to that disclosure. The **"sub-second" estimate is removed** from `merge-deploy.sh`'s comment, D-050, and B-060 — the script enforces no time bound; the window is simply the interval between the last read and GitHub's merge, and a reviewer revocation applies even in a single-operator workflow. Doc-only; no executable change. Touches: `templates/scripts/merge-deploy.sh` (comment), `docs/spec.md` (D-050, B-060 step 3), `ADOPTION.md` (A-024 disclosure + A-023 pointer), `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green; shellcheck clean. Patch bump.

## v1.67.10 — 2027-01-02

**Accept + document the irreducible merge-boundary residual (addresses PR #36 re-review — 1 Block, accepted as documented residual; B-060 + D-050).** The reviewer correctly showed that re-ordering the head/base/verdict reads only **moves** the merge-time window between base and verdict — it can't remove it — because GitHub's merge API pins **only the head** (`--match-head-commit`), with no base/verdict pin. The clean server-side close (required `phoenix/clean-review` check + require-up-to-date) doesn't bind here: the merger `denisbalon` is a repo **admin** who bypasses branch protection, and the same identity runs the auto-advance — the same single-identity limit as the shared-root caveat. A merge queue was already rejected (B-059/D-043: async, breaks synchronous merge→deploy). So the node reads head+base+verdict as adjacently as possible right before the merge, ordered **verdict-last** (a revocation is the more security-relevant window to minimise), and the ~sub-second window in which a *concurrent* main-merge could advance the base is **accepted and documented** (D-050), not closed — on the serial single-operator workflow it requires another PR merging into `main` in that exact instant, and the base it would advance to is itself a prior suite-green merge. Deploy stays automatic; full closure would require a non-admin merge identity that cannot bypass a required clean-review check. Touches: `templates/scripts/merge-deploy.sh` (boundary comment documents the accepted residual + rationale); `docs/spec.md` (B-060 step 3 residual wording, D-050 refinement note); `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. No logic change (verdict-last order kept). All six linters + smoke-test green; shellcheck clean. Patch bump.

## v1.67.9 — 2027-01-02

**Suite-failure propagation + clean-review status read last at the merge boundary (addresses PR #36 re-review — 2 Blocks; B-060 + D-050).** **:225:** `full_suite()` ran `pytest`/`ruff`/`mypy` as a bare sequence, and since it's called inside `if ! ( … )` — an errexit-suppressed condition context — an early `pytest`/`ruff` failure followed by a passing `mypy` returned **green**, so a broken suite could reach the merge path. Each check now propagates its own status (`… || return 1`), so `full_suite()` returns non-zero if any check fails regardless of errexit; `doc_suite()` carries the same contract note. **:261:** the boundary snapshot read the clean-review status and then made a further head+base request before merging — a reviewer revocation in that window went unseen. The snapshot is reordered: head+base are re-confirmed first, then the clean-review status is read **last**, as the final network request before `gh pr merge`. The one irreducible residual — GitHub's merge API pins only the head (no base/verdict pin) — stays documented + mitigated by `protect-main`. Touches: `templates/scripts/merge-deploy.sh` (`full_suite`/`doc_suite` `|| return 1`; boundary reorder — status read last); `docs/spec.md` (B-060 Rule steps 2–3 + Test, D-050 refinement note); `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green; shellcheck clean. Deploy stays automatic. Patch bump.

## v1.67.8 — 2027-01-02

**Final-snapshot base ref + conditional auto-advance flag (addresses PR #36 re-review — 2 Blocks; B-060 + D-050).** **:261:** v1.67.7's final pre-merge re-read compared `.head.sha`/`.base.sha` but omitted `.base.ref` — a retarget to a **different branch pointing at the same commit** passed both SHA checks, so the node could merge into that branch and still deploy `main`; the final snapshot now re-reads `.base.ref` too and requires the initially-validated `main`. **:181:** v1.67.7 made the review skill append `--require-clean-review` for **every** project shipping `merge-deploy.sh`, breaking the default B-054 auto-advance for projects that ship the script/skill but leave the B-063 hook disabled (no `PHX_REVIEWER_LOGIN`/status → suite then halt on the flag); the skill now appends the flag **only** when the project is configured for the status hook (`PHX_REVIEWER_LOGIN` set), keeping the plain B-054 invocation for everyone else. Touches: `templates/scripts/merge-deploy.sh` (final re-read includes base ref); `templates/.claude/skills/review/SKILL.md` (conditional flag); `docs/spec.md` (D-050 refinement note); `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green; shellcheck clean. Deploy stays automatic. Patch bump.

## v1.67.7 — 2027-01-02

**Execution-mode flag for the boundary status gate + collapsed merge window + adoption of the node (addresses PR #36 re-review — 2 Blocks + 1 Strong; B-063 + B-060 + D-050).** **:231 (Strong):** v1.67.6 gated `merge-deploy.sh`'s boundary status re-check on `PHX_REVIEWER_LOGIN` being exported — but that env is set session-wide, so a **human-gated** merge in the same shell (no clean status, having reviewed the findings) ran the suite then refused to merge. Fixed with an explicit execution-mode flag **`--require-clean-review`**: the node re-checks the status **only** when passed; the B-054 auto-advance passes it and the hook now **requires** it in the approved shape; a human-gated merge omits it and keeps the base + main-only + suite checks without the status gate. **:238 (Block):** the check→merge window (base read → separate status read → merge with only `--match-head-commit`) is collapsed by re-confirming head+base **immediately before** the `gh pr merge` call; the one irreducible residual — GitHub's merge API pins only the head, no base-pin — is documented and mitigated by `protect-main` forbidding a `main` force-rewrite. **:57 (Block):** `ADOPTION.md` A-024 now requires re-syncing **`scripts/merge-deploy.sh`** (the revalidation-contract node) alongside the hook — enabling the hook over an older node would approve a merge script that never runs the boundary checks — and its Check greps for `--require-clean-review`. Touches: `templates/.claude/hooks/approve-merge-deploy.sh` (flag mandatory in shape); `templates/scripts/merge-deploy.sh` (flag parse, flag-gated status check, collapsed final re-confirm); `templates/.claude/skills/review/SKILL.md` (auto-advance passes the flag); `docs/spec.md` (B-063 Rule + Test, B-060 Rule step 3 + Test, D-050 refinement note); `ADOPTION.md` A-024; `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green; hook functional tests (flag required; human path) green; shellcheck clean on both scripts. Deploy stays automatic. Patch bump.

## v1.67.6 — 2027-01-02

**Mutation-boundary revalidation + status-read/publish/PR-scope fixes (addresses PR #36 re-review — 3 Blocks + 1 Strong; B-063 + B-060 + D-050).** **:122:** the v1.67.4 read used the **combined** `/commits/<sha>/status` endpoint, whose entries omit `creator` — switched to the **list-statuses** endpoint (`/statuses`, which carries it). **:110:** the PR's own `.base.ref` was still the trust source — the hook now requires the PR target `PHX_TRUSTED_BASE` (default `main`) and resolves the script bytes from that trusted ref; `merge-deploy.sh` refuses a non-`main` base up front (it syncs + deploys `main`). **rubric :28:** the status-publish step used `gh pr view --json baseRefOid`, not a valid field on current `gh` — rewritten to capture head+base from the **REST** PR response (`.head.sha`/`.base.sha`) before review and re-verify before posting. **:157:** the hook approves the *command*, but the irreversible merge runs minutes later inside `merge-deploy.sh` after the suite; a retarget or status revocation during the suite leaves the head unchanged, so `--match-head-commit` alone wouldn't catch it — `merge-deploy.sh` now **re-verifies base + clean-review status at the mutation boundary** (new step 3b), halting on drift; the status re-check runs only in the auto-advance environment (`PHX_REVIEWER_LOGIN` set), so the human-gated merge is unaffected. **:140 (Strong):** the hook selected the newest status for the context before checking its PR, so a newer verdict on another PR sharing the head SHA could hide this PR's record — selection is now scoped to the context **and this PR's `target_url`** first, then newest, and the `failure` revocation carries the PR `target_url` too. Touches: `templates/.claude/hooks/approve-merge-deploy.sh` (list endpoint + PR-scoped selection); `templates/scripts/merge-deploy.sh` (REPO resolve, base capture + main-only refuse, step 3b boundary revalidation); `templates/docs/pr_review_instructions.md` (item 6 REST capture + revocation `target_url`); `docs/spec.md` (B-063 Rule + Test, B-060 step 3, D-050 refinement note); `ADOPTION.md` A-024 (`PHX_TRUSTED_BASE`=main); `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green; hook functional tests (list-endpoint mock) green incl. PR-scoped selection + non-main refuse; shellcheck clean on both scripts. Deploy stays automatic. Patch bump.

## v1.67.5 — 2027-01-02

**Fix reviewer-identity verification bugs + reconcile the revocation write scope (addresses PR #36 re-review — 4 Blocks; B-063 + D-050; B-045/B-062 + C4).** **:122 (correctness bug I introduced in v1.67.4):** the hook read `creator` from the **combined** `/commits/<sha>/status` endpoint, whose `simple-commit-status` entries **omit** `creator` — so a legitimate reviewer status read empty and the hook fell through; my mock wrongly supplied `creator`, so the test missed it. Fixed by reading the **list-statuses** endpoint (`/commits/<sha>/statuses`, full `status` schema with `creator`), taking the latest entry per context (a `failure` flip naturally wins), with the functional-test fixture corrected to the list shape. **:110:** the PR's own `.base.ref` was still the trust source, so a stacked PR onto a writable feature branch could pass; now the PR must target `PHX_TRUSTED_BASE` (default `main`) and the script bytes are resolved from that trusted ref. **:130:** head+PR binding didn't cover a **retarget** that changes the review range; the reviewer now records the reviewed base commit in the status `description` (`base=<baseRefOid>`) and the hook requires it to equal the PR's live `.base.sha`. **:29/rubric:** the `failure` revocation the hook relies on is now an **explicitly authorized** reviewer write — named in B-045 hard-scope, B-062 enumeration, the C4 `proposal-format` region (all three mirrors, byte-exact), and rubric items 1+6 — resolving the contradiction where a reviewer under the hard scope could leave a stale `success` intact. Touches: `templates/.claude/hooks/approve-merge-deploy.sh` (list endpoint + `PHX_TRUSTED_BASE` + `base=` range-binding); `templates/docs/pr_review_instructions.md` (item 6 `base=` + item 1/15 revocation scope); `docs/spec.md` (B-045 hard-scope, B-062 enumeration, B-063 Rule + Test, D-050 refinement note); C4 `proposal-format` (`WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md`); `ADOPTION.md` A-024; `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green; hook functional tests (list-endpoint-shaped mock) green for issuer / PR-binding / range-binding / trusted-base / flip-to-failure / fail-closed; shellcheck clean. Deploy stays automatic. Patch bump.

## v1.67.4 — 2027-01-02

**Reviewer-identity verification for the clean-review status (addresses PR #36 re-review — 4 Blocks; B-063 + D-049 + new D-050).** The v1.67.3 hook trusted `phoenix/clean-review=success` by state alone — but a commit status is settable by any push-access credential, so on a **single shared identity** (reviewer == author == authoring session) the authoring credential could set it itself with no independent review (**:101** — "the authoring credential can satisfy the check without a review from the independent reviewer"). The fix is a **separate reviewer GitHub identity** (D-050): the reviewer posts under a distinct account, and the hook now verifies the status's **issuer** — `creator.login == PHX_REVIEWER_LOGIN` **and ≠ the PR author** (:101). Also: the status must be **bound to this PR** by its `target_url` so a clean status on a SHA shared with another PR can't approve here (**:29**); a later reviewer flip to `state=failure` supersedes a stale success via the latest-per-context combined-status endpoint (**:29**); and the base-branch `scripts/merge-deploy.sh` bytes are resolved **server-side** (GitHub contents API, compared by blob sha) instead of a stale/writable local `origin/<base>` ref (**:95**). `PHX_REVIEWER_LOGIN` unset → fail-closed. **Honest caveat (D-050):** on a shared-root host the authoring session can read the reviewer token and still forge the status — the separate identity removes casual self-approval and makes review attributable, but full soundness needs OS-level isolation or an off-box reviewer; the operator accepted this residual trust to keep the review flow unchanged and deploy automatic. Touches: `templates/.claude/hooks/approve-merge-deploy.sh` (issuer + `target_url` + server-base); `templates/docs/pr_review_instructions.md` (item 6 — `target_url` + flip-to-`failure`); `templates/.claude/skills/review/SKILL.md` (dispatch authenticates as the reviewer identity); `docs/spec.md` (B-063 Rule + Test, D-049 refinement note, new **D-050**); `ADOPTION.md` new **A-024** + watermark → A-024; `templates/manifest.yaml`; `VERSION`/`CHANGELOG.md`/`PROJECT_STARTER.md`. All six linters + smoke-test green; hook functional tests (mocked `gh`/`git`, real git repo) green for issuer / PR-binding / flip-to-failure / fail-closed-unset; shellcheck clean. Deploy stays automatic. Patch bump.

## v1.67.3 — 2027-01-01

**Trusted clean-review status + base-branch-pinned provenance for the approval hook (addresses PR #36 re-review — 2 Blocks; B-063 + D-049; B-045 extended).** **Block A (provenance):** `git diff --quiet HEAD` only proved the script matched the feature branch's own commit — a branch that edits `scripts/merge-deploy.sh`'s safeguards passed. Now the hook reads the event's documented `.cwd` (not `$PWD`), resolves the script against it, and requires it to be **byte-identical to the PR's base branch** (`origin/<base>:scripts/merge-deploy.sh`) as well as tracked/unmodified/non-symlink — binding the bytes to a revision independent of the feature branch. **Block B (clean-review evidence):** the hook approved with no evidence the review cleared, so an accidental early invocation could auto-deploy an unreviewed PR. Fixed with a **trusted decision made elsewhere**: on a **zero-findings** `review-post!` the reviewer sets a commit **status** (`phoenix/clean-review=success`) on the reviewed head, and the hook now requires that status at the tip before approving. A commit status (not a PR approval — author==reviewer==authoring identity here, and GitHub forbids self-approval; not a label — labels aren't SHA-bound) is first-class, SHA-bound, and verifiable without re-parsing review prose (D-048 boundary kept: the hook checks the reviewer's decision *artifact*, it does not recompute the verdict). B-045 is extended to authorize that one status write as a review artifact on a zero-findings verdict only (never a merge/approval/label). Touches: `templates/.claude/hooks/approve-merge-deploy.sh` (event `.cwd`, base-branch pin, status check); `templates/docs/pr_review_instructions.md` (output-contract item 6 + `review-post!` scope + verify item 4); `docs/spec.md` (B-045 scope/Test/Decision, B-063 Rule + Test, D-048 note, new **D-049**); `templates/.claude/skills/review/SKILL.md`; `ADOPTION.md` A-023; `templates/manifest.yaml`; `VERSION`/`PROJECT_STARTER.md`. All six linters + smoke-test green; hook unit tests (mocked `gh`/`git`, real git repo) green; shellcheck clean. Deploy stays automatic. Patch bump.

## v1.67.2 — 2027-01-01

**Reframe the approval hook as a mechanical authoring gate (addresses PR #36 re-review — 4 Blocks; B-063 + D-048).** The v1.67.1 hook still approved on a half-verified review and a smuggle-able shape. Rather than cram the full B-054 determination into bash, the hook is scoped to **mechanical facts only**, and the clean-review judgment is documented as the authoring **agent's** + `merge-deploy.sh`'s suite gate — the same boundary B-060 already draws for the script ("does not re-derive the clean-review predicate — that is the review skill's job"). Fixes: **(Block 1)** reject multiline (a newline is a Bash command boundary) and use horizontal separators only; **(Block 2)** bind the bytes Bash runs to the committed revision — require `$PWD`=project root, and `scripts/merge-deploy.sh` git-tracked + unmodified-vs-`HEAD` + non-symlink; **(Block 4)** require an operator-set `PHX_MERGE_DEPLOY_AUTHORING=1` authoring-environment marker (set at CLI launch, never a reviewer's, not settable by an agent's Bash `export`) — the "separately authorized authoring environment" the finding asked for; **(Block 3)** **drop the clean-review grep entirely** — keep only the mechanical arg-SHA==live-head check; the agent + suite own the verdict (D-048). Deploy stays **automatic**. Residual risk (agent invoking on a mis-judged verdict) is identical to the pre-hook flow; the hook only removes auto-mode's redundant classifier block. Touches: `templates/.claude/hooks/approve-merge-deploy.sh` (rewrite), `docs/spec.md` (B-063 Rule + Test, D-047 note, new **D-048**), `ADOPTION.md` A-023 (authoring-env marker + clean-review boundary), `templates/manifest.yaml`, `VERSION`/`PROJECT_STARTER.md`. All six linters + smoke-test green; hook unit tests (mocked `gh`/`git`) green. Patch bump.

## v1.67.1 — 2027-01-01

**Harden the merge-deploy approval hook (addresses PR #36 review — 4 Blocks).** Codex blocked v1.67.0: the hook approved on command *shape* alone. Four fixes: **(1, Block 1)** the matcher no longer parses shell — it accepts only a **strict, env-free, pipe-free** `[bash|./] scripts/merge-deploy.sh <PR> <40-hex SHA> [--no-deploy]` with no `VAR=val` prefix, quotes, `$(…)`, backticks, pipes, or redirections, so a double-quoted env value can't smuggle command substitution (an env-needing suite sources its own `.env` instead of a caller prefix). **(2, Block 2)** the arbitrary directory prefix is gone — the path must be the project's own `scripts/merge-deploy.sh`, resolved under `$CLAUDE_PROJECT_DIR` with symlink-escape refused, so a same-named script in another checkout or `/tmp` can't match. **(3, Block 3)** approval is now **conditioned on an independent `gh` check** — the hook confirms the arg SHA is the PR's **live head** and the **latest review bound to that SHA is zero-findings clean** (reviewer-verdict grep, project-tunable) before returning `allow`; any mismatch, stale SHA, non-clean verdict, or `gh`/network error falls through. It's a real B-054 re-verification, not a rubber stamp; the Codex reviewer is a non-Claude-Code session so it never traverses the hook, preserving B-062 structurally. **(4, Block 4)** the default `templates/.claude/settings.json` ships **without** the `PreToolUse` wiring — A-023 now carries the JSON snippet to paste in manual mode, so a fresh bootstrap has no active hook until a human opts in. Touches: `templates/.claude/hooks/approve-merge-deploy.sh` (rewrite), `templates/.claude/settings.json` (wiring removed), `docs/spec.md` (B-063 Rule + Test, D-047 note), `ADOPTION.md` A-023 (What/Affects/Adopt + snippet), `templates/manifest.yaml`, `templates/.claude/skills/review/SKILL.md` (bare-invocation note), `VERSION`/`PROJECT_STARTER.md`. All six linters + smoke-test green; hook unit tests green (strict+clean-head → allow; stale SHA / non-clean / env / quote / pipe / compound / bad args / non-Bash → no output; default settings carry no PreToolUse). Patch bump (hardening; behavior scope unchanged).

## v1.67.0 — 2027-01-01

**A PreToolUse hook unblocks the merge→deploy auto-advance from auto-mode's destructive classifier (B-063 + D-047).** Claude Code's auto-mode "Destructive or Unwanted Actions" classifier blocks the B-054 clean-review auto-advance, because `scripts/merge-deploy.sh` merges a PR and deploys to a live host — a second, context-blind gate that can't see the clean review or the node's own re-verification (full suite, reviewed-head binding, `--match-head-commit`). A `permissions.allow` rule does **not** fix it: "production deploys" route to the classifier **even when allow-listed** (verified empirically against the installed Claude Code 2.1.358 binary). Only a **PreToolUse hook**'s `permissionDecision:allow` overrides the classifier. Fix: ship `templates/.claude/hooks/approve-merge-deploy.sh`, wired as a `PreToolUse`/`Bash` hook in `templates/.claude/settings.json`, which approves **only** the anchored canonical node invocation — `[VAR=val …] [bash|./] …/scripts/merge-deploy.sh <numeric PR> <40-hex SHA> [--no-deploy] [2>&1] [| (tail|head) -N]`, `^…$`-anchored so no chained/extra command (`&&`, `;`, `||`, a second pipe, backticks, `$(…)`) can ride along — and returns `allow`. Anything else, any malformed/compound invocation, or any internal error → **no output, exit 0** → normal classification (it never emits `deny`; fail-safe). The node's behavior is unchanged (full suite + deploy; inert spec-only skips both, B-061); only the redundant gate is removed, and only for that one command — every other command in a mixed-task session stays classified. **Installing the hook is itself an "Undermining Oversight" action that an auto-mode session denies by design** — confirmed live during this build: the classifier blocked authoring the hook until the operator switched to manual mode. So adoption (A-023) is a **human, manual-mode act** + a one-time "trust this hook" approval; only then does auto mode honour it. Contract verified against 2.1.358 (`hookSpecificOutput.permissionDecision ∈ {allow,deny,ask}`; stdin `.tool_name` + `.tool_input.command`; matcher `"Bash"`). Touches: new `templates/.claude/hooks/approve-merge-deploy.sh`; `templates/.claude/settings.json` (+ `PreToolUse` wiring); `docs/spec.md` (B-063 + D-047); `ADOPTION.md` A-023 + shipped watermark → A-023; `templates/manifest.yaml` (hook entry + settings purpose); `VERSION` + `PROJECT_STARTER.md` per B-002. All six linters + smoke-test green; hook unit tests green (canonical → allow; compound/bad-PR/bad-SHA/non-Bash → no output). Minor bump (new behavior — harness-gate deferral for the merge→deploy node).

## v1.66.4 — 2026-12-17

**A-022's rubric clause matches a B-062-introduced marker, not pre-boundary wording (addresses PR #35 review — 1 Block).** Codex blocked v1.66.3: the new conditional rubric clause grepped `strictly limited to review artifacts`, but that phrase is the **pre-v1.66.0** rubric's `review-post!` limitation — it predates the authoring/reviewer boundary. A consumer with the old rubric, the new C4 text, and no dispatcher skill passed every clause and advanced A-022 *without* the rubric's new "reviewer never merges/deploys" rule. Fix: match `merge, deploy, push, delete branches` instead — the plain-text marker from §15's B-062 dev-doc-exclusion paragraph ("As reviewer you **never** merge, deploy, push, delete branches, or run a deploy script"), confirmed absent from the pre-B-062 rubric (`git show 8474bd3^` → 0 matches) and present after. `ADOPTION.md` only (A-022 Check line + parenthetical); no new entry, watermark stays A-022 (B-047). `docs/spec.md` D-046 note; VERSION/CHANGELOG/PROJECT_STARTER bookkeeping. Full suite green; stale-rubric case re-verified (pre-B-062 rubric → `not-adopted`, B-062 rubric → `adopted`). Patch bump.

## v1.66.3 — 2026-12-17

**A-022's adoption Check now verifies the shipped reviewer surfaces too (addresses PR #35 review — 1 Block).** Codex blocked v1.66.2: the A-022 `Check` read only `CONTRIBUTING.md` + `CLAUDE.md`, yet A-022 names `.claude/skills/review/SKILL.md` (the authoring-session dispatcher) and `docs/pr_review_instructions.md` §15 (the reviewer rubric) as mandatory affected surfaces *when shipped*. So a consumer carrying the byte-exact C4 `gate-clause` but still running the **pre-v1.66.1 dispatcher skill — the exact version that auto-merges from a reviewer session** — printed `adopted` and could advance its watermark with the bypass intact. Fix: the Check gains two **conditional** clauses — `[ ! -e <file> ] || grep -qi '<binding>' <file>` — so an absent surface still passes (A-022 is conditional on shipping it), but a *shipped* `SKILL.md` must carry `never the reviewer` and a *shipped* `pr_review_instructions.md` must carry `strictly limited to review artifacts`, or the Check reports `not-adopted`. `ADOPTION.md` only (the A-022 Check line + its parenthetical); no new entry and the watermark stays A-022 — same adoptable change (B-047 / per-change rule). `docs/spec.md` D-046 `Implemented in` gains a v1.66.3 note. All six linters + smoke-test green; the fixed Check reproduced: a stub repo with C4 text + an unbound `SKILL.md` now reports `not-adopted`, with the binding it reports `adopted`. Patch bump (completes the Check's surface coverage).

## v1.66.2 — 2026-12-06

**Fix A-022's adoption Check casing.** The A-022 `Check` command grepped lowercase `'never by the reviewer session'`, but the kit's text — and the byte-exact C4 `gate-clause` region every adopter must carry — says `NEVER by the reviewer session`. So the Check reported `not-adopted` even against fully-compliant text (including the kit's own shipped `templates/` copies), which would make `/updates` re-surface A-022 as unadopted forever. Fixed: both greps are now case-insensitive (`grep -qi`). `ADOPTION.md` only (the A-022 Check line); no new entry and the watermark stays A-022. Patch bump. (Reported against PR #34.)

## v1.66.1 — 2026-12-06

**Bind the review dispatcher skill to the authoring session too (addresses PR #34 review — 1 Block).** Codex blocked v1.66.0: the actor binding landed in the C4 gate-clause, `CONTRIBUTING.md` §6, `CLAUDE.md`, and the rubric — but missed `templates/.claude/skills/review/SKILL.md`, whose step 5 still described the clean-path full-suite → `gh pr merge` → pull → deploy **agent-agnostically**. That skill is the *authoring* session's dispatcher tool (it presses `review-post!` in a separate reviewer session and auto-advances), so the merge steps belong there — but, like `CONTRIBUTING.md` §6 before the fix, it was one more grep-able "clean → merge + deploy" surface a wandering reviewer could follow. Fix: the skill's scope blockquote and step 5 now name the **authoring** session as the actor and state the reviewer session never runs the skill or its merge/deploy steps (B-062). `docs/spec.md` B-062 Test (7) + D-046 `Implemented in`; `ADOPTION.md` **A-022 Affects/Adopt amended** to include the skill — the same adoptable change, not a new ledger entry (B-047 / "entries are per adoptable change" rule), so the watermark stays A-022. All six linters + smoke-test green; the host's symlinked review skill updates live. Patch bump (completes B-062's surface coverage).

## v1.66.0 — 2026-12-06

**Merge/deploy/push is the authoring session's authority; the reviewer never does it (B-062 + D-046).** A real kit-bootstrapped consumer (bestonlyfanscontract) had its full-access Codex **reviewer** session merge and deploy PRs #6/#7 **itself**, seconds after posting a clean review. Root-caused from the session log: launched with "look around" and fed only bare `review-post!`, the reviewer grepped the repo's dev docs (`rg -i 'review-post|auto-merge|deploy|merge' CLAUDE.md CONTRIBUTING.md …`), read `CONTRIBUTING.md` §6's agent-agnostic "a clean review auto-advances to merge + deploy," and — being the one that produced the clean verdict, with `danger-full-access`/`trusted` and no approval gate — ran `gh pr merge` + `make deploy` + `./scripts/deploy.sh`. The rubric §15 already forbade this, but the **B-054 auto-advance lived byte-exact in the C4 `gate-clause` with no actor named**, and the operational dev doc out-authorized the prohibition — so this was a **kit-wide latent bug**: any full-access reviewer that reads the dev docs would merge+deploy itself, bypassing the entire merge→deploy node (B-060) — its full-suite gate, reviewed-head binding, inert-scoping (B-061). Fix: bind the actor everywhere the instruction is read. The **C4 `gate-clause`** (byte-exact in `WORKFLOW.md`/`CONTRIBUTING.md`/`CLAUDE.md`) now scopes exception (2) to the **authoring** session — the reviewer's sole authority is `review-post!`, and it never merges/deploys/pushes/deletes branches even on a cleared review, regardless of what the dev docs say; `CONTRIBUTING.md` §6 + `CLAUDE.md` name the authoring session as the auto-advance actor; `docs/pr_review_instructions.md` §15 tells the reviewer the dev docs' merge→deploy flow is **not its own** and names `gh pr merge`/`make deploy`/`./scripts/deploy.sh`/`git push` as out-of-bounds; and the rubric's "verify your writes" step (output-contract item 4) is scoped to review writes only (dropped `gh pr create`/`gh pr merge` from its examples). `docs/spec.md`: B-054 Rule + Status actor binding, new **B-062** + **D-046**. `ADOPTION.md` **A-022** (mandatory C4 re-adoption) + shipped watermark → A-022; `VERSION` + `PROJECT_STARTER.md` per B-002. All six linters (incl. `check-rule-consistency` on the C4 region) + smoke-test green. Minor bump (new rule — session authority boundary). *Separately, the drifting BOFC reviewer session is reined in verbally there; B-062 is what prevents recurrence across consumers.*

## v1.65.1 — 2026-12-03

**Root-anchor bare-basename inert patterns (addresses PR #33 review — 1 Block).** Codex blocked v1.65.0: the default `INERT_PATHS` glob `*.md` matched **nested** paths, because a Bash `case` glob lets `*` cross `/` — so a deployable `src/terms.md` (or a Markdown test fixture) classified **inert**, ran only the no-op `doc_suite()`, and forced `DEPLOY=0`, meaning a deployable change could skip **both** the code suite and deploy. That directly contradicts B-061's fail-closed guarantee. Fix: `classify_diff()` now **root-anchors bare-basename patterns** — a pattern containing no `/` (`*.md`, `*.rst`, `LICENSE`) matches **only a root-level file** (a path with no `/`), while a slashed pattern (`docs/*`) still matches the full path (so nested docs stay covered). `README.md`/`CHANGELOG.md`/`docs/**` remain inert; `src/terms.md`, `tests/fixtures/x.md`, and any nested non-`docs/` Markdown fall through to the **full suite + deploy**. The default `INERT_PATHS` set is unchanged — only the matcher is tightened; to mark another nested docs tree inert, add its prefix (`handbook/*`). Touches: `templates/scripts/merge-deploy.sh` (matcher in `classify_diff()` + `INERT_PATHS` comment); `docs/spec.md` B-061 Rule + Test (2) + D-045 `Implemented in`; `ADOPTION.md` A-021 Adopt step. Stub re-verified (`src/terms.md` → full, `tests/fixtures/x.md` → full, `docs/a/b/c.md` → inert); `shellcheck` + `bash -n` clean; all six linters + smoke-test green. Patch bump (fail-closed semantics corrected, not extended).

## v1.65.0 — 2026-12-02

**An inert (docs/spec-only) net diff scopes the merge suite and skips deploy (B-061 + D-045).** The merge→deploy node ran the **full** code suite and deployed even when a branch changed only prose — pure wall-clock cost for zero signal, and nothing deployable changed. Fix: scope both to the branch's **net diff**. `scripts/merge-deploy.sh` gains an editable **`INERT_PATHS`** glob set, a **`doc_suite()`** prose-validation tier (never runs the code test suite), and a **`classify_diff()`** step 1b that computes `git diff --name-only origin/<base>...<reviewed-head>` and returns inert **only if every changed file matches `INERT_PATHS`**. Inert → run `doc_suite()` + **skip deploy** (`DEPLOY=0`); anything else — a non-inert file, an empty diff, or any error — → **full suite + deploy** (**fail-closed**, so a misclassification runs too much, never too little). One declared set drives both skips, so they can't drift. This is **diff-determined** detection, consistent with D-044 (which refused to auto-detect deploy *intent* because "I want to wait" isn't on the diff; here "does this touch code/the artifact?" fully is) — they compose: inert → auto-skip deploy, `--no-deploy` → hold deploy on a non-inert branch. The inert set is **per-project** ("docs are inert" is not universal — a **docs-site** repo's docs ARE the product, so it narrows `INERT_PATHS`); the kit's own inert set is meta-prose (`docs/`, root `*.md`) **excluding `templates/**`** (shipped product) and `scripts/**`, applied inline by the review skill. The B-054 auto-advance inherits it. Backward-compatible: a non-prose diff behaves exactly as before. Touches: `templates/scripts/merge-deploy.sh` (`INERT_PATHS` + `doc_suite()` + `classify_diff()` + step 1b; `uv sync` moved into `full_suite()`; step 2 runs the selected suite; step 5 + header + exit-code docs); `docs/spec.md` (B-061 + D-045; B-060 Status extended); `templates/manifest.yaml` purpose; `templates/.claude/skills/review/SKILL.md` step 5 (inline inert predicate, `templates/**`+`scripts/**` excluded); `templates/CONTRIBUTING.md` §6 + `WORKFLOW.md` + `templates/CLAUDE.md`; `ADOPTION.md` A-021 + shipped watermark → A-021; `VERSION` + `PROJECT_STARTER.md` per B-002. All six linters + smoke-test green; `shellcheck` + `bash -n` clean; classifier branches verified with a stub. Minor bump (new behavior rule).

## v1.64.0 — 2026-11-21

**Deploy is the merge→deploy node's optional tail — `--no-deploy` (B-060 + D-044).** `scripts/merge-deploy.sh` (A-019) ran `scripts/deploy.sh` unconditionally as its final step, so a **docs-only** merge, or a merge you wanted to **batch/time** rather than ship on merge, was forced to deploy immediately. The operator raised exactly these two cases. Fix: add an optional **`--no-deploy`** flag — `scripts/merge-deploy.sh <PR#> <reviewed-head-sha> --no-deploy` runs steps (1)–(4) **identically** (head-binding → full suite → re-query → bound merge → `git pull`) and then **holds** `deploy.sh`, printing "deploy HELD; run scripts/deploy.sh when ready". The full suite still gates the **merge** (it is the unconditional first step), so the gate is **not** weakened — only the deploy is deferred. The flag is **explicit, never diff-detection** ("this is docs" / "I want to wait" are caller intent, not readable off the file list — a heuristic would silently skip a wanted deploy or run an unwanted one); an unknown argument exits 64. The B-054 clean-review **auto-advance** stays **deploy-on** by default (no human in that path to pass the flag, and auto-deploy on a clean code PR is the point); `--no-deploy` is for a hand-run merge. Backward-compatible: without the flag, merge **and** deploy as before. Touches: `templates/scripts/merge-deploy.sh` (flag parse + conditional step 5 + header/usage/exit-code docs); `docs/spec.md` (B-060 Rule + Test (7) + Status "extended by D-044"; new D-044); `templates/manifest.yaml` purpose; `templates/.claude/skills/review/SKILL.md` step 5 (auto-advance deploy-on; flag noted for hand-run holds); `templates/CONTRIBUTING.md` §6 + `WORKFLOW.md` + `templates/CLAUDE.md`; `ADOPTION.md` A-020 + shipped watermark → A-020; `VERSION` + `PROJECT_STARTER.md` per B-002. All six linters + smoke-test green; `bash -n` clean. Minor bump (new behavior — an optional capability on the node).

## v1.63.1 — 2026-11-21

**Bind the executable merge→deploy node to the caller-verified reviewed head (addresses PR #31 review — 1 Block).** Codex blocked v1.63.0: `scripts/merge-deploy.sh` took only `<PR#>`, resolved the PR's **live** head, and ran the suite + merged it — without establishing that SHA had the clean overall review + per-commit coverage the merge contract requires (B-054). A push landing after the review cleared but before the script runs, or a direct invocation on an unreviewed PR, could therefore be **tested-then-merged**; `--match-head-commit` only rejects a *later* push, not an already-unreviewed starting head. Fix (the reviewer's first remedy — require the verified SHA as input, keeping the clean-review predicate in the review skill where it belongs, not re-derived in a stack-agnostic script): `merge-deploy.sh` now takes **`<PR#> <reviewed-head-sha>`** — the caller's B-054-verified SHA — resolves the live head, and **refuses before the suite or any merge (exit 3)** if the live head differs; it merges `--match-head-commit <reviewed-head-sha>` and re-queries after the suite. `templates/.claude/skills/review/SKILL.md` step 5 passes the verified `headRefOid`; `docs/spec.md` B-060 Rule + Test (2) updated + D-043 `Implemented in` extended; `templates/manifest.yaml` purpose, `ADOPTION.md` A-019, and the `CONTRIBUTING.md`/`WORKFLOW.md`/`CLAUDE.md` usage lines carry the 2nd arg. All six linters + smoke-test green; `bash -n` clean. Patch bump (address-review fix; B-060 tightened before it lands).

## v1.63.0 — 2026-11-21

**The enforceable gate is an executable merge→deploy node, not a server-side merge queue (B-060 + D-043; supersedes B-059/D-042).** v1.62.0 shipped a `merge_group` **merge-queue** workflow as the enforceable merge-node gate. On first real adoption that proved **incompatible with synchronous merge→deploy**: enabling GitHub's merge queue makes merges **asynchronous** — `gh pr merge` *enqueues* the PR, GitHub builds a candidate, runs the suite, and merges later — so the kit's inline `gh pr merge --match-head-commit → git pull main → ./scripts/deploy.sh` can no longer run, and `--match-head-commit` (which assumes an immediate merge) no longer fits. It was a repo-wide infra change, not a setting flip. Fix: **withdraw the merge queue** and ship the merge→deploy node as an **executable script** — `templates/scripts/merge-deploy.sh <PR#>`, whose **mandatory first step is the full suite** (run against the PR's live reviewed head; a red suite exits non-zero and **nothing merges**), then merge bound to the verified SHA (`--match-head-commit`), then `git pull` + `deploy.sh`, synchronously inline. The suite is *always* part of merge→deploy because it is literally step 1 of the one command that merges. This upgrades the reviewer's "documentation only" complaint to a **real executable gate** — while staying a **local** gate: a human merging via the GitHub UI bypasses it, the deliberately accepted trade-off (D-043) for keeping merge→deploy synchronous (the only server-side alternative, the merge queue, is what broke it; `protect-main`'s require-PR is the companion guard). Touches: `docs/spec.md` (B-060 + D-043; B-059 Status → superseded, D-042 → superseded note, B-058 Status refined-by → B-060); new `templates/scripts/merge-deploy.sh` + manifest entry; **removed** `templates/.github/workflows/merge-queue.yml` + its manifest entry; `templates/.claude/skills/review/SKILL.md` step 5 names the node; `templates/CONTRIBUTING.md` §6 + `WORKFLOW.md` + `templates/CLAUDE.md` Test cadence name the executable node; `ADOPTION.md` (A-018 marked withdrawn; new A-019 withdraws the queue + adopts the node; A-017 gate → the node) + shipped watermark → A-019; `VERSION` + `PROJECT_STARTER.md` per B-002. All six linters + smoke-test green; the full suite runs at this PR's merge boundary per the rule. Minor bump (new behavior rule, supersedes B-059's).

## v1.62.0 — 2026-11-21

**Enforceable merge-node gate — optional merge-queue full-suite workflow (B-059 + D-042).** The first real consumer to adopt A-017 (B-058: drop the per-push full-suite CI job) drew a **Strong** reviewer finding — removing the `pytest` job left that repo with no executable full-suite gate (no required status check, no merge wrapper), so a merge could proceed with no full suite at all and the merge-node requirement was documentation only. That is the D-041 trade-off made concrete, and it exposed that A-017's Adopt step treated B-058's "the merge node runs the suite" presumption as a parenthetical rather than a load-bearing precondition, and offered no path that keeps the dedup **with** an enforced gate. Fix (does not walk back B-058): (1) A-017's Adopt/Skip is sharpened so the precondition is explicit — remove the CI full-suite job **only if** the full suite is enforced at your merge node (local cadence B-044/B-056, or a required merge-queue check); a consumer with neither keeps the CI job or adopts the enforceable variant. (2) The kit ships `templates/.github/workflows/merge-queue.yml` — the full suite (`uv run pytest`) on the `merge_group` event, the **machine-enforced** form of the merge-node gate: made a required status check with GitHub's merge queue enabled, it runs the suite once on the merge candidate **per merge, not per PR push** — exactly B-058's intent, and enforceable where GitHub's lack of a "review is green" trigger otherwise made it impossible. The file ships **dormant** (`merge_group` fires only when the merge queue is enabled), so it is inert until opt-in. Touches: `docs/spec.md` (B-059 + D-042; B-058 Status refined-by note), new `templates/.github/workflows/merge-queue.yml` + `templates/manifest.yaml` entry, `ADOPTION.md` (A-017 Adopt/Skip sharpened + new A-018) + shipped watermark → A-018, `VERSION` + `PROJECT_STARTER.md` per B-002. All six linters + smoke-test green; the full suite runs at this PR's merge boundary per the rule. Minor bump (new behavior rule).

## v1.61.0 — 2026-11-20

**Full suite is the merge-node gate, not a per-iteration CI job (B-058 + D-041).** The shipped CI workflows ran the full suite on **every** PR push — `templates/.github/workflows/ci.yml`'s `test` job (`uv run pytest`) and the meta-repo's `template-self-test.yml` `smoke-test` — so a PR with many address-review rounds re-ran the whole suite each iteration, for near-zero marginal value (the only run that matters is against the reviewed head at the merge boundary). B-056 set the local cadence (targeted per commit, full suite once before merge) but was silent on CI, so the two coexisted. Fix: the full suite leaves per-iteration CI entirely — CI on a PR push runs only the **fast checks** (`ruff` + `mypy`; the fast linters for the meta-repo) — and the full suite runs **once, at the merge boundary** (B-056's local merge-node pre-merge gate, against the live reviewed head). GitHub CI has no "the review is green" trigger (the Codex reviewer posts `event=COMMENT`, not a GitHub approval), so the only place both after-green-review and before-merge is the local merge node, which already owns that run. A **red** pre-merge full suite now **halts the merge, reports, and proposes concrete fixes** (B-049 shape) rather than merely being "surfaced." Accepted trade-off (D-041): a repo merged outside the local cadence (e.g. the GitHub UI) loses an automated full-suite gate from CI — the local merge-node run is the gate by design. Touches: `docs/spec.md` (B-058 + D-041; B-056 Status refined-by note), both workflow files, `templates/.claude/skills/review/SKILL.md` (step 5 red-suite path), `templates/CONTRIBUTING.md` §6 + `WORKFLOW.md` + `templates/CLAUDE.md` Test cadence (red-suite wording + CI-exclusion clause), `ADOPTION.md` (A-017) + shipped watermark → A-017, `VERSION` + `PROJECT_STARTER.md` per B-002. Fast linters green; the full suite (smoke-test) runs at this PR's merge boundary per the new rule. Minor bump (new behavior rule).

## v1.60.1 — 2026-11-19

**Advance the watermark only across a contiguous decided prefix (addresses PR #28 review — 1 Block).** Codex blocked v1.60.0: `/updates` step 4 wrote the **newest journal entry** ID into `.claude/kit-adopted-through` regardless of which surfaced entries the user actually chose — so adopting A-016 while **deferring** A-017/A-018 would write `A-018` and permanently suppress the undecided entries, contradicting the watermark's "highest entry **decided**" meaning. The draft conflated a deliberate **skip** (a decision — advances past it) with a **defer** (no decision this run — must not advance past it). Fix: the watermark now advances only across the **contiguous prefix** of entries explicitly decided (adopted or deliberately skipped) above the old watermark, stopping at the first **deferred** entry; a defer halts the advance at the entry below it, leaving it and everything above it to re-surface next run. Never write a later ID just because a later entry was adopted. `templates/.claude/skills/updates/SKILL.md` step 4 item 2 rewritten with worked examples; `docs/spec.md` B-057 Rule + Test (5) + D-040 (`Chose` / `Implemented in`); `ADOPTION.md` A-016 "What" amended; PR #28 body updated. All six linters + smoke-test green. Patch bump (address-review fix; B-057 semantics corrected, not extended).

## v1.60.0 — 2026-11-19

**Adoption watermark — `/updates` tracks what has been decided (B-057 + D-040).** `/updates` re-ran **every** `ADOPTION.md` entry's Check on every invocation, and a Check is a coarse one-line grep that cannot tell *not adopted* from *adopted-then-reworded* or *deliberately skipped* — so settled entries re-surfaced as "unadopted" every run and had to be re-dismissed (observed live re-proposing a decision already made). Fix: a project records a single **watermark** — the highest entry it has **decided** on (adopted **or** deliberately skipped) — in a dedicated file `.claude/kit-adopted-through` (one `A-NNN` token, highest wins). `/updates` reads it, **skips** every entry ≤ it (Check never runs), Checks only entries > it, and the gated adoption proposal **advances** the watermark to the newest decided entry — advancing even over skipped entries (a skip is a decision), which is **decided-through**, not adopted-through, semantics. A project with no watermark file falls back to check-everything, and the first proposal establishes it. B-047 already prescribed recording an adoption ID but named no location/semantics; this operationalizes it. The template ships `templates/.claude/kit-adopted-through` at the kit's latest entry (**A-016**), so a fresh bootstrap starts settled through the latest; `scripts/check-adoption-journal.sh` gains an invariant that the shipped watermark equals the newest `A-NNN` (and excludes the file from the "needs an entry" rule, like `manifest.yaml`). Touches: `docs/spec.md` (B-057 + D-040; B-047 + B-050 Status refined-by notes), `templates/.claude/kit-adopted-through` (new), `templates/.claude/skills/updates/SKILL.md` (steps 2–4 + Notes), `scripts/check-adoption-journal.sh`, `templates/manifest.yaml`, `ADOPTION.md` (A-016 + Rules/How-to-use), `BOOTSTRAP.md`, `VERSION` + `PROJECT_STARTER.md` per B-002. The globally-installed `/updates` skill (`~/.claude/skills/updates/`) is the host's live copy and is synced separately. All six linters + smoke-test green. Minor bump (new behavior rule).

## v1.59.2 — 2026-11-18

**Bind the auto-advance merge to the verified head SHA (addresses PR #27 re-review — 1 Block).** v1.59.1 ran the pre-merge suite against the target's live head and re-queried the head afterward, but still issued an **unqualified** `gh pr merge` — leaving a residual TOCTOU window between the post-suite head query and the merge mutation: a push landing in that window would be merged untested despite the "never merge a head the suite did not cover" guarantee. Fix: `templates/.claude/skills/review/SKILL.md` step 5 now passes the verified SHA to `gh pr merge --rebase --delete-branch --match-head-commit <headRefOid> <PR#>`, so GitHub **rejects** the merge atomically if the head changed in that final window; a rejection is treated as a moved head (halt the auto-advance + re-review, never retry unqualified). B-056 Rule gains the `--match-head-commit` clause + Test (8); D-039 `Implemented in` extended; A-015 range → `v1.59.0..v1.59.2`. All six linters + smoke-test green. Patch bump (address-review fix; closes the final merge-window gap in the B-056 auto-advance path).

## v1.59.1 — 2026-11-18

**Bind the pre-merge full suite to each target PR's reviewed head (addresses PR #27 review — 1 Block).** Codex blocked v1.59.0: the new B-056 full-suite step in the review skill's step-5 auto-advance said only "run the full test suite" — it never bound the run to the target PR's live `headRefOid`, nor re-checked the head afterward. Since `review-post!` processes **every** open PR, the dispatcher could run the suite against its unrelated local checkout (the wrong branch for all but one target), or merge a push that landed *during* a long suite — exactly the live-head failure mode B-053 / the v1.57.x B-054 refinements already guard the clean verdict against. Fix: `templates/.claude/skills/review/SKILL.md` step 5 now checks out / `git worktree`s the target's live `headRefOid` and runs the full check set **there**, then re-queries `gh pr view <PR#> --json headRefOid` after the run — a moved head halts the auto-advance for a re-review (never merge a head the suite did not cover); merge proceeds only on a green suite against the still-current head. B-056 Rule gains the head-binding clause + Test (7); D-039 `Implemented in` extended; A-015 range → `v1.59.0..v1.59.1`. All six linters + smoke-test green. Patch bump (address-review fix; B-056/D-039 semantics unchanged beyond the head-binding tightening).

## v1.59.0 — 2026-11-18

**Tiered test scope — targeted per commit, full suite before merge (B-056 + D-039).** Adds an explicit test-cadence discipline the kit lacked (the atomic-commit shape ended at commit+push). Per commit, run the **targeted** set — the edited modules' tests + the tests of every **caller** of a changed symbol, found by a **mandatory** grep of the changed symbols (functions, constants, classes, schema columns, env vars, migration ids) across `src/` + `tests/`, plus `ruff`/`mypy` on the diff. A leaf change (comment/doc/version bump) runs only its own module's tests; a migration/schema change pulls in the schema/model consumer tests; a "test file for a module" is `test_<module>.py` + any importer; DB-gated tests use `TEST_DATABASE_URL`. **The full suite runs once, before merge** — the single net, gating both the gated merge and the B-054 clean-review auto-advance; a red full suite blocks the merge (and halts the auto-advance) and is surfaced. **Boundary is merge, not PR-open** (operator's call, D-039): PR iterations stay fast, and the reviewer reviews logic not test-execution. **Providers** (the dependency side) are out of scope — consumers only. Placed **non-C4** (the cadence is pytest-preset-specific; the C4 regions are the stack-agnostic gate semantics): `templates/CLAUDE.md` standing-rule "Test cadence" section, `templates/CONTRIBUTING.md` §2 Commits + §6 Merge, `WORKFLOW.md` rationale section, and `templates/.claude/skills/review/SKILL.md` step 5 (full suite before the auto-advance merge). B-044 + B-054 Status gain refined-by notes. `ADOPTION.md` A-015; `VERSION` + `PROJECT_STARTER.md` per B-002. The globally-installed review skill (`~/.claude/skills/review/`) is the host's live copy and is synced separately. All six linters + smoke-test green. Minor bump (new behavior rule).

## v1.58.1 — 2026-10-05

**Ship the `apply-github-rulesets.sh` fleet-rollout script (addresses PR #26 review — 1 Block).** Codex blocked v1.58.0: `BOOTSTRAP.md` and `ADOPTION.md` documented `scripts/apply-github-rulesets.sh --apply`, but the release neither included nor exported that script, so the documented fleet command would fail. Resolution (operator chose to bring Item 2 forward into this PR rather than defer): add the script. `scripts/apply-github-rulesets.sh` + a byte-identical `templates/scripts/apply-github-rulesets.sh` (consumer copy) apply the canonical `protect-main` payload (`docs/branch-protection-ruleset.json`, auto-detected across the consumer/meta layouts) across every **non-archived** repo of a GitHub user account: owner from `gh api user` or `--owner`, repo list from `gh repo list --limit 500`, **dry-run by default** with `--apply` to write, missing → `POST` / present-and-differs → `PUT` reconcile (or `--create-only` to skip existing), idempotent, with `--extra-bypass`, `--include`, `--exclude` controls and a per-repo plan + final tally. `templates/manifest.yaml` gains both entries; `VERSION` + `PROJECT_STARTER.md` per B-002; D-038 `Implemented in` + A-014 updated to record the script now ships (B-055 Rule already named it the single-source-of-truth reader). All six linters + smoke-test green; `bash -n` clean on both copies; a live dry-run against the account's 24 repos printed the expected plan. Patch bump (address-review fix; no new rule — B-055/D-038 unchanged).

## v1.58.0 — 2026-10-05

**Server-side `protect-main` ruleset becomes the primary branch-protection gate (B-055 + D-038).** Enabling Claude Code **cloud sessions** (the Claude GitHub App, `Contents: write` + `Pull requests: write`) means a cloud session could direct-push / force-push / delete the default branch — and the kit's only prior guard, `.githooks/pre-push`, rides on local `core.hooksPath` and never runs in a fresh/cloud clone. The kit adopts a GitHub **ruleset** named `protect-main` as the server-side gate on every repo's default branch (`~DEFAULT_BRANCH`, not hardcoded `main`): require-PR with **0 approvals** (review is out-of-band), block `non_fast_forward`, block `deletion`, sole bypass actor = **Repository Admin role** (`actor_id: 5`, `always`) so the owner can still direct-push, Claude GitHub App **deliberately not** a bypass actor, enforcement `active`. This **reverses the B-042/D-026 premise** that server-side protection 403s on GitHub Free private repos — verified empirically 2026-10-05 that `GET .../rulesets` → `[]` and `GET .../branches/<default>/protection` → `404 "Branch not protected"` (neither `403`) on a private repo of this Free account; rulesets are now free on private + public repos. The local `.githooks/pre-push` hook is **kept but demoted** to a belt-and-suspenders local-fast-feedback backstop. Because the account is a User (not an Org), the policy is applied per-repo — the fleet rollout script ships in a follow-up PR (Item 2). Touches: `docs/spec.md` (B-055 frozen + D-038; B-044 Status refined-by note; B-042/D-026 snapshots untouched); new `templates/docs/branch-protection-ruleset.json` (canonical payload, single source of truth) + `templates/manifest.yaml` entry; `BOOTSTRAP.md` §Branch-protection rewritten to lead with the ruleset + §Verify de-403'd; the C4 `proposal-format` clause corrected **byte-exact** across `WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md`; `WORKFLOW.md` §stake-branch note + `templates/CONTRIBUTING.md` §Branching line; `.githooks/pre-push` + `templates/.githooks/pre-push` comments; `ADOPTION.md` (A-014); `PROJECT_STARTER.md` per B-002. All linters + smoke-test green. Minor bump (new behavior rule).

## v1.57.8 — 2026-10-04

**Finding-wins tie rule for equal-timestamp artifacts in the clean predicate (addresses PR #25 re-review — 1 Block).** v1.57.7 made step 5 sort by retained `submitted_at`/`created_at`, but GitHub exposes those at **second precision**, so concurrent artifacts can share an ordering key and the sort had no tiebreak — an equal-time clean could arbitrarily beat a finding and trigger a false clean auto-merge. Fix: step 5 of `templates/.claude/skills/review/SKILL.md` resolves ties **finding-wins** — a finding is superseded only by a **strictly-later** no-finding/resolution artifact on the same commit, an equal-timestamp finding stays unresolved, and a tied non-clean tip verdict keeps the PR unclean. A tie can therefore never yield a false clean (the safe direction); the only cost is a false-negative a strictly-later re-review clears. B-054 Rule tightened and Test (13) added. D-037 `Implemented in` extended; A-013 range → `v1.57.0..v1.57.8`. All linters + smoke-test green. Patch bump.

## v1.57.7 — 2026-10-04

**Retain artifact timestamps/IDs so latest-artifact-wins is deterministic (addresses PR #25 re-review — 1 Block).** v1.57.6 made the clean verdict depend on the *latest* overall review and each commit's *most-recent* artifact by `submitted_at`/`created_at`, but step 4's collection `--jq` only emitted body/state/`commit_id` — discarding the timestamps and IDs (`id`, `pull_request_review_id`) the predicate needs, so "latest" would fall back to endpoint return order and could select a stale clean result. Fix: step 4 of `templates/.claude/skills/review/SKILL.md` now retains `submitted_at`/`created_at`, `id`, and `pull_request_review_id` for each artifact, and step 5 selects "latest" by **explicitly sorting** on those fields (associating comments to their review) rather than trusting endpoint order. B-054 Rule tightened and Test (12) added. D-037 `Implemented in` extended; A-013 range → `v1.57.0..v1.57.7`. All linters + smoke-test green. Patch bump.

## v1.57.6 — 2026-10-04

**Resolve superseded findings in the clean predicate via the latest tip verdict (self-caught before merge).** With fixes landing as **new commits**, the earlier commits — and their original finding comments — stay in the PR's live range, so v1.57.5's "no finding across the current set" condition would have treated those already-resolved findings as blocking, and the mechanism would have called even an all-clear PR unclean. Fix: step 5 of `templates/.claude/skills/review/SKILL.md` now resolves supersession **latest-artifact-wins** — clean requires the **latest** completed overall review against the tip to report zero findings (the authoritative aggregate verdict, since the reviewer re-assesses the whole PR each round), every commit in the live set to have a coverage artifact at its own SHA, and no commit's **most recent** per-commit artifact to be an unresolved finding; an earlier finding superseded by a later resolution no longer blocks. B-054 Rule tightened and Test (11) added. D-037 `Implemented in` extended; A-013 range → `v1.57.0..v1.57.6`. All linters + smoke-test green. Patch bump.

## v1.57.5 — 2026-10-04

**Derive each PR's commit range from live GitHub refs, not the dispatcher's local checkout (addresses PR #25 re-review — 1 Block).** v1.57.4 computed the current commit set with `git rev-list origin/main..HEAD`, but `review-post!` reviews **every** open PR in one dispatch: for any PR other than the session's checked-out branch, local `HEAD` is the wrong branch, and a stale local `origin/main` adds or omits commits — so the clean predicate could inspect the wrong range (blocking a valid merge, or auto-merging a PR whose current commits were never covered). Fix: step 5 of `templates/.claude/skills/review/SKILL.md` now derives each target's commit set from live GitHub — `gh api repos/<owner>/<repo>/pulls/<N>/commits` with tip `gh pr view <N> --json headRefOid` — never the local checkout. Same live-state discipline as B-053. B-054 Rule tightened and Test (10) added. D-037 `Implemented in` extended; A-013 range → `v1.57.0..v1.57.5`. All linters + smoke-test green. Patch bump.

## v1.57.4 — 2026-10-04

**Scope the clean verdict to the `main..HEAD` commit range, preserving per-commit coverage (addresses PR #25 re-review — 1 Block).** v1.57.3's predicate filtered every artifact to `commit_id == headRefOid` (the tip). But the output contract posts per-commit coverage comments against **each commit's own SHA**, not the tip — so on any multi-commit PR the tip-only filter discarded all the coverage for earlier commits and the clean condition could never be satisfied. Fix: step 5 of `templates/.claude/skills/review/SKILL.md` now computes the current commit set with `git rev-list origin/main..HEAD` and treats an artifact as current when its `commit_id` is in that set (keeping per-commit coverage); clean requires (a) a completed overall review against the **tip** with zero findings, (b) a no-finding coverage artifact for every commit in `main..HEAD` at its own SHA, and (c) no finding at any severity across the current set. Out-of-range (prior/amended-head) artifacts are still excluded both ways. B-054 Rule tightened and Test (9) added. D-037 `Implemented in` extended; A-013 range → `v1.57.0..v1.57.4`. All linters + smoke-test green. Patch bump.

## v1.57.3 — 2026-10-04

**Clean verdict requires the whole live-head artifact set to be finding-free (addresses PR #25 re-review — 1 Block).** v1.57.2 correctly excluded prior-head artifacts, but its predicate still accepted *a* completed clean package for the live `headRefOid` — so if reviewer A posted a finding on the current head and reviewer B later posted a clean package on that same head (no code change), B's package satisfied the rule and would auto-merge despite A's unresolved finding. B-054 requires *any* finding at *any* severity on the head to halt. Fix: step 5 of `templates/.claude/skills/review/SKILL.md` now evaluates the clean condition **aggregate over every artifact correlated to the live head** — at least one completed overall review for the head, per-commit coverage, and **no** review or comment on that head carrying a finding from any reviewer; a lone clean package no longer overrides a concurrent same-head finding. B-054 Rule tightened and Test (8) added. D-037 `Implemented in` extended; A-013 range → `v1.57.0..v1.57.3`. All linters + smoke-test green. Patch bump.

## v1.57.2 — 2026-10-04

**Correlate the clean-review verdict to the live head SHA (addresses PR #25 Codex review — 1 Block).** v1.57.0's B-054 said the clean verdict is judged against the live head, but the dispatch mechanism it shipped decided from the **unfiltered** step-4 relay — every comment and review on the PR, including artifacts from prior heads. Two failure modes: after an address-review fix, an earlier finding stays in the relay so the "zero findings" condition never becomes zero and the promised clean re-review auto-advance can never fire; and conversely nothing checked that a zero-finding review was actually posted for the live `headRefOid`, so a stale clean package could pass for a verdict on the current head. Fix: step 4 of `templates/.claude/skills/review/SKILL.md` now records the live head and each artifact's `commit_id`, and step 5 decides "clean" **only** from the head-correlated completed package (overall `event=COMMENT` review + per-commit coverage for that SHA), filtering out prior-head artifacts in both directions — relay to the user stays unfiltered and verbatim. B-054's Rule + Test (new item 7) tightened to match; D-037 `Implemented in` notes the follow-up. Adoption entry A-013 range → `v1.57.0..v1.57.2`. All linters + smoke-test green. Patch bump.

## v1.57.1 — 2026-10-04

**Sweep the non-C4 merge-gating prose for the B-054 clean-review auto-advance.** v1.57.0 changed the behavior and its two byte-exact C4 regions (`gate-clause` + `proposal-format`); this sweeps the prose mirrors outside those anchors so nothing still implies merge is *always* gated. Touches seven spots — `templates/CLAUDE.md` (on-branch cadence paragraph), `templates/CONTRIBUTING.md` (cadence line + the two merge-atomicity statements, including the "Never implicit" line that directly contradicted B-054), and `WORKFLOW.md` (the §lifecycle merge step, the merge-atomicity statement, and the "Deploy is bundled with merge" note) — each now noting that a zero-finding review auto-advances the same three sub-steps with no separate `gogogo!`, while any finding keeps the gated merge. The review-*publishing* "`review-post!` is the one exception" mirrors are untouched — they are correctly scoped to the prepare-first posting default, a different rule. No spec block (sweep only); adoption entry A-013 already spans `v1.57.0..v1.57.1`. All linters + smoke-test green. Patch bump.

## v1.57.0 — 2026-10-04

**A clean review auto-advances to merge + deploy (B-054 + D-037).** The operator's explicit decision: when a review dispatched on an open PR returns **zero findings at every severity** (no Block/Strong/Nit), the workflow auto-runs `gh pr merge --rebase --delete-branch` → `pull --ff-only` → deploy with **no separate `gogogo!`** — a second scoped exception to the gate alongside `review-post!`. Any finding at any severity (including a single Nit) halts to the normal gated merge proposal; "clean" is judged against the live-queried head (B-053); and a *fix* still requires its own `gogogo!` (B-048 (4) intact) — only the subsequent clean re-review auto-advances. **This knowingly reverses a deliberately-held safety stance** (D-029 option (c), B-051(4), B-007 — "keep the human between two models"): a wrong "no findings" verdict now merges and deploys with no human checkpoint. That accepted risk is recorded, not hidden — mitigated (not eliminated) by B-053's live-head basis and the all-severity halt. Lands in the C4 `gate-clause` + `proposal-format` regions byte-exact across `WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md`, and in `templates/.claude/skills/review/SKILL.md` (step 5). B-040 Status gains an amended-by line. Adoptable as A-013 — a safety-default reversal with a real **Skip if**. Non-C4 prose mirrors swept in v1.57.1. All linters green. Minor bump (behavior change to frozen blocks + gate model).

## v1.56.0 — 2026-10-04

**Review builds its target list from live GitHub state, never prior context (B-053 + D-036).** A live failure: a reviewer privileged a stale in-context summary over live GitHub state and acted on the wrong target. B-045 already scoped the target set to "every PR open at the moment the command is received," but "the moment" was being read from memory, not GitHub — so a merged, renumbered, or advanced PR went unnoticed. B-053 makes the live query mandatory: before reading any diff or reusing a PR number, enumerate open PRs live and build the target list from that; a PR number, branch, or head from conversation context is never valid without live confirmation; and a no-op review must report the PR number, branch, and live head it checked rather than failing silently. The guard lands in both surfaces — `templates/docs/pr_review_instructions.md` (output contract) and `templates/.claude/skills/review/SKILL.md` (step 4 collects from a live open-PR enumeration). Adoptable as A-012. Minor bump (new frozen spec block + changed consumer-facing rubric/skill).

## v1.55.2 — 2026-09-23

**Address Codex follow-up on PR #24 (1 Strong) — B-052.** The v1.55.1 reconciliation introduced a regression: Phase 5's blanket `git add {{VERSION_FILES}} CHANGELOG.md` could absorb a user's *pre-existing* uncommitted edit to one of those files — in the Python preset `pyproject.toml` is both a version marker and the dependency/tool config — while the filename-only `--stat` check still passed. Phase 5 now **guards the metadata files first**: if any version/changelog target was already dirty at Phase 0, the run saves the artifact as a draft and stops rather than folding the change in, and otherwise verifies the staged **hunks** (not just filenames) are the audit's own. Self-check and B-052's Test updated to match. Global `~/.claude/skills/audit/` copy re-synced. All 6 linters + smoke-test green. Patch bump.

## v1.55.1 — 2026-09-23

**Address Codex review of PR #24 (3 findings on the audit skill) — B-052 / D-035.** **Block:** Phase 5 said stage *only* `docs/audit-<id>.md` while its subject carried `v<X.Y.Z>` “following P3”, and `templates/CONTRIBUTING.md` requires every commit to bump the version markers + `CHANGELOG.md` — the two could not both hold. Reconciled toward the kit shape: the audit commit now stages the artifact **plus** `{{VERSION_FILES}}` + `CHANGELOG.md`, the only-file check expects exactly that set, and B-052's Test mirrors it; it is the ordinary per-commit shape, not an exception. **Strong:** the post-commit “record the artifact commit SHA in the header” step wrote into the artifact *after* committing it, leaving a dirty tree or a stale placeholder — removed, along with the `artifact commit:` skeleton line; the git commit is the record and the header already carries the audited `BASE_SHA`. **Strong:** slice D swept `docs/runbooks/**` but the kit ships `templates/docs/runbook.md` → `docs/runbook.md` in consumers, so the default runbook fell outside coverage — slice D now includes `docs/runbook.md` and discovers further runbooks from project docs. Global `~/.claude/skills/audit/` copy re-synced. All 6 linters + smoke-test green. Patch bump.

## v1.55.0 — 2026-09-23

**Kit ships a project-audit skill (B-052 + D-035).** `/audit` — also fired by the phrase `project-audit!` — runs a phased, read-only audit of the project it is in: verifies the kit contracts (P1–P6), runs **only** the commands the project declares (CI / `CONTRIBUTING.md` / `Makefile`), sweeps every active `B-`/`D-` spec entry against the code its Test clause names, and emits one `docs/audit-<id>.md` with typed-evidence findings and a commit plan. Every finding carries the evidence its `kind` requires or is demoted to a lead — never dropped, never invented; failing declared commands become `execution-failure` findings while blocked/timed-out/not-run ones are recorded as coverage limits, not findings. **`project-audit!` is a launch phrase, not an authorization token** (B-040 unbroken): the sweep mutates nothing, and the skill's only tracked write is the Phase-5 artifact commit, on its own `audit/<id>` branch through the ordinary `gogogo!` gate. It never applies its own findings' fixes — an audit that half-executes them is worse than none. Kit-scoped by design; not offered as portable. Adoptable as A-011 (same PR per B-047). Touches: `templates/.claude/skills/audit/SKILL.md` (new); `templates/manifest.yaml`; `docs/spec.md` (B-052 frozen + D-035); `ADOPTION.md`; `VERSION` + `CHANGELOG.md` + `PROJECT_STARTER.md`. All linters green. Minor bump (new shipped template file).

## v1.54.0 — 2026-08-24

**A live proposal numbered its plan steps and its options in one sequence, so the command line selected the wrong things.** Observed in `phoenix-mobile-proxy`:

```
Proposed: open PR + Codex review (atomic, one gogogo!):
1. gh pr create — head fix/renderer-registry-reload → base main …
2. codex exec resume 019fea86-… "review-post!"
3. Fetch + relay verbatim
4. ✏ [change] PR-open + review + relay
5. ✏ [change] PR-open only
6. 👀 [info] Hold

1 gogogo!, 2 gogogo!, or 3
```

`1 gogogo!` names a plan step, not an option. The options are `4.`–`6.`, and no number offered on the command line resolves to any of them. The user typed `1 gogogo!` and something ran — but which, and whether it matched intent, was down to interpretation in exactly the place the gate exists to remove interpretation.

**Two rules were missing, and a third was being violated.**

**Numbers belong to options, never to plan steps.** A plan is enumerated with bullets or letters; only selectable options carry `1.`, `2.`, `3.`, always starting at `1`, and the command line names those same numbers.

**The three invitation forms never mix.** The moment a proposal offers numbered options it is a `Choose one:` or `Choose any (in order):` and carries that header. `Proposed: <action>` belongs only to a proposal with no options at all. This is the enabling defect: a `Proposed:` header above a numbered list says *one action* while the body offers three, so nothing marks where the plan ends and the choices begin — and the two sequences merge.

**`6. 👀 [info] Hold` is a null option**, already forbidden by B-038 since v1.38.0 ("stop here", "wait", "do nothing" — the user can simply not respond). No rule change needed; it was being ignored.

Touches: the C4 `proposal-format` region byte-exact across `WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md` (B-022 verified green); `docs/spec.md` (B-049 Rule and a new Test 0); `ADOPTION.md` (A-010, same PR per B-047); `VERSION` + `CHANGELOG.md` + `PROJECT_STARTER.md`. All 6 linters green. Minor bump (C4 region edit + frozen block Rule change).

## v1.53.2 — 2026-08-24

**The corrected example was still malformed — `Choose any` with mutually exclusive options.** v1.53.1 fixed the missing classification markers but kept `Choose any (in order):` over two `[change]` options that cannot both be selected: *fix all three findings* and *fix the two Blocks only*. Overlapping scopes exclude each other, so the form should have been `Choose one:` — and B-049's required all-`[change]` combination is meaningless for options that cannot be combined.

The step now shows **both forms and the rule for choosing between them**: `Choose one:` when fix scopes overlap, with no combination listed; `Choose any (in order):` when the options are genuinely independent — one per finding, each fixable alone — and then the all-`[change]` combination must appear. A review with two unrelated Blocks is the second case; a review offering *all* versus *some* is the first.

Third round on the same example. Getting a demonstration of the proposal format to actually satisfy the proposal format took: classification markers (v1.53.1), then the right invitation form for the option shape (here). The rule was correct in B-049 throughout — what kept failing was applying it to a concrete case, which is precisely what the example exists to show.

Touches: `templates/.claude/skills/review/SKILL.md` (step 5 example), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump.

## v1.53.1 — 2026-08-24

**Two Block findings on PR #22, both in text added by that PR.**

**1. The example invitation violated the proposal format it exists to satisfy.** It had no `Choose any (in order):` header, no `✏️ [change]` / `👀 [info]` classification — options 1 and 2 mutate state while 3 is discussion — and no B-049 command line. A skill instructing sessions how to end a review with a proper proposal was demonstrating an improper one, and every session following it would have emitted unclassified proposals. The example is now a fully formed proposal.

**2. The mistaken-finding carve-out was judgement wearing a proposal's clothes.** v1.53.0 permitted the dispatcher to decide a finding was mistaken and propose a rebuttal, arguing this was acceptable *because* it was expressed as a proposal. That argument is wrong, and the reviewer put it plainly: calling the rebuttal a proposal does not remove the judgement. **Deciding a finding is wrong is the judgement**, whatever is done with the conclusion afterwards — and B-051 forbids exactly that before the user asks.

It is removed. Every fix proposed at step 5 is strictly responsive to a finding as written; a rebuttal may be proposed only once the user asks for the dispatcher's view. The v1.53.0 changelog paragraph presenting the carve-out as a feature is withdrawn.

Worth naming the pattern, since it is the third instance in two days: a rule is written, a case appears that the absolute does not cover, and rather than qualifying the rule an exception gets argued for — here by relabelling the forbidden act. The reviewer has now caught it in `never selects a session`, `never edits a file`, and `never judges a finding`.

Touches: `templates/.claude/skills/review/SKILL.md` (step 5 example and prohibition), `docs/spec.md` (B-051 Rule), `ADOPTION.md` (A-009), `CHANGELOG.md` (v1.53.0 paragraph withdrawn), `VERSION`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump (address-review fixes).

## v1.53.0 — 2026-08-22

**Review findings now arrive with the fixes already proposed.** `/review` relayed findings verbatim and then asked *"want me to propose fixes?"* — a question whose answer is always yes. That is a **null option** (B-038 forbids them precisely because the user can simply not respond) and it left the message **without a concrete proposal** (B-027). The skill's own step 5 said "wait for the user, then propose", which produced exactly that. Two frozen rules were being violated by the skill that shipped in the same kit.

The concrete cost, from a real review: three findings — two Block, one Strong, each naming a specific implementation gap — relayed correctly, followed by *"Want that?"* One round-trip spent confirming something already known, on every review.

**Proposing a fix is not judging a finding**, and that distinction is what makes this safe rather than a weakening of the never-judge rule. Judging decides a finding is valid, ranks it, dismisses it, or agrees with it ahead of the user. Proposing states what change would address it *as written* — endorsing nothing. The user still decides; they now decide on a real plan instead of on whether to be shown one.

**Mechanical findings never reach this step.** B-048's constraint (4) has already fixed, committed, updated the PR and re-dispatched them inside the bundled node. Only findings requiring judgement arrive at step 5, and they arrive with a plan attached.

Touches: `templates/.claude/skills/review/SKILL.md` (step 5 rewritten), `docs/spec.md` (B-051 Rule and Test 4), `ADOPTION.md` (A-009, same PR per B-047), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Minor bump (behaviour change to a frozen block's Rule).

## v1.52.5 — 2026-08-21

**`ALL=1` re-enabled the dispatch it was meant to prevent, and the picker showed sessions that could not possibly be the reviewer.**

**The verbose flag was a hole in a safety rule.** v1.52.4 skipped the subagent `continue` when `ALL=1` was set, so subagent rows were appended to the selectable list and became numbered candidates — contradicting B-051's *"never a valid target"* and re-enabling `review-post!` into a worker. A display flag must never widen what can be selected. Subagents are now never numbered in any mode; verbose lists them unnumbered and marked non-selectable.

**The picker also listed every repository's sessions.** A session that never posted to the repo you are in cannot be its reviewer, so listing it was noise the reader had to filter by eye — the same failure the subagent exclusion exists to prevent, one level up. The list is now scoped to the current repository via `gh repo view`.

The effect is stark: in this repo the picker went from **13 rows across 5 repositories to 1** — the actual reviewer — with 51 sessions reported as hidden rather than silently dropped. Verified in three projects; each shows exactly its own reviewer.

Where the repository cannot be determined (not a GitHub repo, or `gh` unavailable) it says so and falls back to showing all, rather than presenting an empty list that would read as "no reviewer exists".

Touches: `templates/.claude/skills/review/SKILL.md` (picker rewritten), `docs/spec.md` (B-051 Rule and Test 1), `ADOPTION.md` (A-008 amended — same adoptable change per B-047), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump.

## v1.52.4 — 2026-08-21

**Exclude Codex subagent sessions from the review picker.** Codex marks every thread `thread_source = 'user'` or `'subagent'` — the latter being sessions it spawned itself. On this box three exist, children of one parent run, carrying agent names (`Hilbert`, `Darwin`, `Arendt`) and paths like `/root/security_review`.

**A subagent is never a valid dispatch target.** It is a child of some parent run, exists only for that run's duration, and holds no reviewer context — `review-post!` sent into one injects the command into a worker rather than a reviewer.

**The exclusion happens at selection, not by asking the user to notice.** A subagent's `cwd` and GitHub repository are *identical* to a real session's in the listing — same folder, same repo, plausible timestamp. Once shown it is indistinguishable by eye, so leaving it visible would mean relying on the reader to catch what the data does not surface. That is the same reasoning that made the picker refuse recency and token-count heuristics: if the display cannot make a wrong choice visible, the wrong choice must not be offered.

Counted rather than silently dropped — the footer reports how many were excluded, and `ALL=1` still lists them, consistent with the other two hidden categories.

Touches: `templates/.claude/skills/review/SKILL.md` (picker query and filter), `docs/spec.md` (B-051 Rule and Test 1), `ADOPTION.md` (A-008 amended — same adoptable change per B-047, not a new entry), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump.

## v1.52.3 — 2026-08-21

**Two Block findings on PR #21 — both defects introduced by the fix on that same PR.**

**1. The lock check never ran.** It read the session id from `sys.argv[1]` or `$SESSION`, and nothing supplied either — so it printed *"no session id given"* and checked nothing, every invocation. v1.52.2 replaced a check that guessed wrong with one that did not execute. It also said *"if the lock state is ambiguous, attempt it"*, which is dispatch-time failure — precisely what B-048 forbids as the gate, since a bundled proposal that half-executes is worse than two proposals.

It now takes the session id resolved in step 1, and answers the real question by **attributing the lock file to a live file descriptor** in `/proc`: a Codex client holds a thread by keeping the lock open, so a lock with no holder is stale and a lock with one names the pid and its command line. Verified both ways against this box — `HELD by pid 14076` and `HELD by pid 360417` for two live threads, `FREE` for an unheld one. That answers *is this thread held*, where `ps | grep codex` only ever answered *does any Codex process exist*.

**2. B-051 contradicted itself.** It required `/review` to record a pin at `~/.claude/codex-review-sessions.json` while the same Rule and Test still said the skill *"never edits a file."* The pin is necessarily a write. This is the same class of defect as the B-048/B-051 conflict that PR #21 exists to resolve — introduced in the fix for it, a few hours later.

The contract now states the boundary rather than asserting an absolute that was already false: **the skill writes exactly one thing, the pin, and only after the user names the session.** That is a user-scoped preference record outside every repository, in `$HOME`, of the same class the gate already exempts (`~/.claude/**`, `.claude/settings.local.json`). It edits no tracked file, no project file, and nothing under the repository. Recording a choice the user made is bookkeeping; editing a file in response to a review is work that must be proposed and gated.

Touches: `templates/.claude/skills/review/SKILL.md` (step 2 rewritten, step 5 boundary stated), `docs/spec.md` (B-051 Rule and Test 5), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump (address-review fixes).

## v1.52.2 — 2026-08-20

**Two frozen blocks could not both be satisfied, so bundled review never fired. Three reported symptoms, one cause.**

B-048 requires a bundled PR-open proposal to *name the exact reviewer target*. B-051 said *"you do not select it, infer it, or fall back to a default."* Naming a target without asking was forbidden; asking is a round-trip; a round-trip is what bundling exists to remove. So the node never bundled — and B-048's **constraint (4)**, the clause permitting mechanical findings to be fixed inside the node, never got to run either, because it lives inside the bundle that never formed.

That accounts for all three reports: review not dispatching after PR-open; a version-number Nit offered as a numbered choice rather than simply corrected; and the loop not feeling self-contained. None was drift — the affected project had adopted every entry through A-006. The rules were present and mutually exclusive.

**The resolution distinguishes choosing from recalling.** B-051's protection is real: dispatch sends an autonomous agent with write access, and both auto-selection heuristics were caught picking wrong the same day. But it conflated *selecting a session* with *remembering one the user selected*. `/review` now reads a pin from `~/.claude/codex-review-sessions.json`, keyed by GitHub repo, written only after the user names a session — writing an unchosen pin would be selecting, and stays forbidden. A pin that no longer resolves stops the run rather than substituting.

**The reviewer-busy check was a guess, and behaved like one.** `ps | grep codex` is a proxy over the entire process table: it cannot tell which thread a process holds, matches unrelated Codex work in other repositories, and matches a dispatch the session started itself. It was observed reporting a lock that did not exist and asking the user to close a client that was already closed. It now checks that specific thread's lock file, verifies an owner is alive, and defers to the dispatch error — which is specific, names the thread, and changes nothing when it fails.

Touches: `templates/.claude/skills/review/SKILL.md` (steps 1 and 2 rewritten), the C4 `proposal-format` region byte-exact across `WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md`, `docs/spec.md` (B-051 Rule, conflict record, Test), `ADOPTION.md` (A-008, same PR per B-047), `VERSION` + `CHANGELOG.md` + `PROJECT_STARTER.md`. All 6 linters green. Patch bump (resolves a contradiction between existing blocks; no new behaviour beyond making B-048 reachable).

## v1.52.1 — 2026-08-20

**Two Block findings on PR #20: an undisclosed default reviewer, and hardcoded `/root` paths.**

**1. The skill would not have worked for anyone but me.** Session discovery hardcoded `/root/.codex/state_5.sqlite` — the author's home directory. Any adopter who is not root would get an empty listing and a skill unable to perform the one job B-051 requires of it. Paths now resolve `$CODEX_HOME`, defaulting to `~/.codex`.

This is precisely what the de-personalization work removed from this kit across v1.11.2–v1.13.0, reintroduced by hand into a brand-new shipped file. The placeholder linter did not catch it because `/root/.codex` is not a placeholder — it is a real path that happens to be true only here.

**2. B-051 overclaimed, and the PR body said so before it was frozen.** The block asserted the kit "configures no default reviewer" while shipping a skill that reads Codex state and dispatches `codex exec resume`. The PR body itself flagged this — *"a reader could reasonably call that a default in all but name"* — and it was frozen anyway. Raising a concern and then shipping past it is worse than not seeing it.

The block now states the scope outright: **the skill assumes Codex**, the rubric stays reviewer-agnostic, and the honest formulation is that the kit configures no reviewer *for the rubric* while offering an optional skill for one specific reviewer. The skill's own header says the same in the first paragraph a reader sees, and A-007's `Skip if` now names Codex explicitly so an adopter using anything else skips it deliberately.

What survives of B-010 unqualified: review is user-initiated, and the skill still asks which session to use rather than choosing.

Touches: `templates/.claude/skills/review/SKILL.md` (path resolution + scope header), `docs/spec.md` (B-051 Rule and supersession paragraph), `ADOPTION.md` (A-007 `Skip if`), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump (address-review fixes).

## v1.52.0 — 2026-08-20

**The kit ships a review-dispatch skill (B-051 + D-034), superseding B-010's no-reviewer-trigger clause.** `/review` lists the reviewer sessions on the host — deduplicated by GitHub repository, most recent per repo — **stops for the user to name one**, verifies it is not held by an interactive client, dispatches, and relays every finding verbatim.

**Why B-010's reasoning stopped applying.** It removed every reviewer trigger because each prior attempt was Claude doing a job the user was already doing better in another window. That held for one-shot launchers. It stopped holding once the reviewer became a **long-lived session per repository**, carrying the context of everything it has reviewed there. Dispatching into a warm session is not a launcher.

The difference is not marginal. Measured on this box: a warm dispatch costs **10–34k tokens** against a **median 6.6M** for the cold `look around, read pr review instructions` sessions it replaces, and **75% of all Codex consumption here had been cold starts** — 38 of them, each re-crawling the repo and re-reading the rubric from zero. The skill's job is to make the cheap path the default, because resuming by session id is harder to do by hand than opening a new tab, which is exactly why it did not happen.

**What B-010 protected is preserved by the never-judge rule, not by absence.** The skill relays findings in the reviewer's own words, order and severities — no ranking, filtering, dismissing, agreeing or summarising, and no opinion until asked and until the raw findings are on screen. A second model is worth having because it is not the first one; relaying it through Claude's judgement destroys exactly that (B-007).

**It refuses to pick a session, and that is not caution for its own sake.** Dispatch sends an autonomous agent with write access into whichever session is named. Both automatic heuristics were observed choosing wrong: recency selected a session that had drifted into fleet SSH hardening, and token count selected a stale thread because an *active* session's count **falls** after context compaction. So the skill lists and stops — and does not proceed on a single candidate, because one candidate is not consent.

The kit still configures **no default reviewer**: the skill asks which session to use and cannot answer that itself. B-010's out-of-band and reviewer-agnostic principles survive intact.

Touches: `templates/.claude/skills/review/SKILL.md` (new), `templates/manifest.yaml` (49 entries), `docs/spec.md` (B-051 frozen, D-034, B-010 status extended), `ADOPTION.md` (A-007, same PR per B-047), `VERSION` + `CHANGELOG.md` + `PROJECT_STARTER.md`. All 6 linters green. Minor bump (new frozen block + new shipped template file).

## v1.51.7 — 2026-08-20

**Align the linter's own prose with its behaviour — addresses the Nit on PR #19.** v1.51.6 excluded `templates/manifest.yaml` in code, but the script's header and FAIL-path text still asserted the pre-exclusion rule: *"every templates/ change needs a journal entry"*. Both now state the exclusion and distinguish it from an exemption.

Small, and fixed anyway because it is the same defect class that produced two Blocks on this branch: code changed, the prose describing it did not. A script whose comments contradict its behaviour is how the next person reasons their way to the wrong conclusion — and on this branch, twice, that person was me.

The FAIL message also gained a line worth having on its own: it now says `templates/manifest.yaml` is excluded and never appears in the list above, so someone reading a failure does not go looking for a file that was deliberately filtered out.

Touches: `scripts/check-adoption-journal.sh` (header, exemption note, FAIL text), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump (documentation correctness; no behaviour change).

## v1.51.6 — 2026-08-20

**`templates/manifest.yaml` is excluded as a derived file — closing the charter conflict without touching a frozen block.**

PR #19's review found that v1.51.5 had put B-050 in direct conflict with B-047: enforcement now demanded an entry for every `templates/` diff, while B-047 defines the journal as *what consumers should pick up* and states that absence positively means nothing is required. A-007 — an entry whose content was "nothing to do" — was the contradiction made concrete.

**The narrowing first proposed did not work, and checking said so.** Scoping by `exported_by_starter` would not have exempted `templates/manifest.yaml`, which is exported; and it would have been a no-op in general, since **zero** files under `templates/` are non-exported — all ten such manifest entries are meta-only scripts under `scripts/`, which this linter never examines.

That exposed the actual gap. The manifest genuinely reaches consumers, but the change to it — registering a script they never receive — needs no action from them. **B-047 has no way to express "consumer-facing file, no consumer action"**; its binary is entry = action needed, absence = nothing needed. Every scoping attempt failed because the fix was being attempted in the linter for something the charter does not model.

**The exclusion sidesteps that rather than papering over it.** `templates/manifest.yaml` is an *inventory of* the kit, not kit content — it changes because something else changed. So it never independently triggers the obligation, and A-007 is removed, because it only ever existed to satisfy a rule that should not have fired.

This is a **derived-file exclusion, not an exemption**. The difference is the one every failed attempt got wrong: it is a fixed property of one named file, visible in the script and unreachable from a commit message — not a per-change judgement anyone can invoke. Verified both ways: a real `templates/` change alongside a manifest edit still exits 1 and names only the real file; a manifest-only change exits 0.

B-047 is untouched. Amending a frozen block to make a linter pass was the alternative, and it would have changed what the journal means for every consumer to avoid excluding one bookkeeping file.

Touches: `scripts/check-adoption-journal.sh`, `ADOPTION.md` (A-007 removed), `docs/spec.md` (B-050 Rule), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump.

## v1.51.5 — 2026-08-20

**The exemption mechanism is removed entirely — it leaked three times and each fix moved the hole rather than closing it.**

| attempt | closed | opened |
|---|---|---|
| branch-wide trailer (v1.51.1) | — | a meta-only skip covered a later consumer-facing change |
| per-commit (v1.51.3) | that | an earlier untrailered commit became unjustifiable without rewriting pushed history — it blocked its own branch |
| per-file (v1.51.4) | that | a skip carried forward forever: a typo exemption on `templates/CLAUDE.md` silently covered a rule change to the same file |

Every leak was found by **review**, not by design. Three rounds on one script is a signal about the mechanism, not the implementation: scoping an exemption correctly turned out to be harder than the exemption was worth.

**So there is no exemption.** Every `templates/` change needs a journal entry, including changes consumers need not act on — those get an entry saying exactly that. `**Check:** n/a  **Adopt:** nothing to do — <why>` is a complete entry and costs one line.

Two things that buys. One line is cheaper than a mechanism that has been wrong three times. And the journal becomes a **complete** record of what touched `templates/`, rather than a record with invisible gaps where someone judged an exemption applied.

**The linter then demanded this of its own branch**, which is how A-007 exists: `templates/manifest.yaml` registers the script, consumers never receive it (`tier: meta-only`, `exported_by_starter: false`), and the entry says so plainly instead of being waved through.

Touches: `scripts/check-adoption-journal.sh` (trailer and env-var paths deleted; failure message now shows the no-action entry form), `ADOPTION.md` (A-007), `docs/spec.md` (B-050 Rule), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump.

## v1.51.4 — 2026-08-20

**Adoption-Skip is scoped per file, not per commit — the fix for finding 2 was itself too strict.** v1.51.3 scoped the trailer to the commit carrying it, which closed the bypass but created a new failure: an earlier untrailered commit cannot be justified without rewriting pushed history. That blocked this branch immediately. `templates/manifest.yaml` was touched by the v1.51.0 commit (no trailer) and again by v1.51.3 (trailered), so the file was simultaneously justified and not.

Two failure modes bracket the choice:

- **Branch-wide** (v1.51.2) — any trailer anywhere skipped everything. A meta-only commit's justified trailer let a later consumer-facing change bypass the journal.
- **Strictly per-commit** (v1.51.3) — closed that hole, but made history-rewriting the only way to fix a past omission.

**Per-file resolves both.** The justified set is the union of `templates/` files from every trailered commit. A trailer for `manifest.yaml` never licenses a change to `CLAUDE.md` — but it does cover `manifest.yaml` wherever it moved. Verified both ways: the bypass case still exits 1 and names `templates/CLAUDE.md` while `manifest.yaml` stays covered, and the amendment path still exits 0.

Worth recording that the linter blocked its own branch and the response was to fix the rule rather than weaken it to pass. The alternative on the table — adding an `ADOPTION.md` entry for a meta-only script consumers never receive — would have made the branch green by writing something untrue in the journal, which is precisely the failure the journal exists to prevent.

Touches: `scripts/check-adoption-journal.sh`, `docs/spec.md` (B-050 Rule), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump.

## v1.51.3 — 2026-08-20

**Two Block findings on PR #19, both defects in the linter this branch introduces.**

**1. It rejected valid amendments.** The check counted new `## A-NNN` headings only, but B-047 is per *adoptable change*, not per commit — a correction to an already-shipped change amends its existing entry rather than adding one. **This repo has already done that**: A-003 gained the timeout note in v1.48.2. The linter as written would have rejected that commit, and its author could not honestly have used `Adoption-Skip`, because the change genuinely was consumer-facing. A rule encoded as a proxy ("new heading") was never checked against the history of the rule it proxied for. It now accepts a substantive edit to an existing entry; whitespace-only churn deliberately does not count, or re-wrapping a paragraph would discharge the obligation.

**2. One trailer disabled the whole branch.** `Adoption-Skip` was matched anywhere in `merge-base..HEAD` and skipped everything. A harmless meta-only commit could carry a justified trailer, and a later consumer-facing `templates/` change on the same branch would then bypass the journal with no entry. The trailer now justifies only the `templates/` files changed in **its own commit**; unjustified files from other commits still fail, listed by name.

**A usability limit worth stating, found while fixing it.** Strict per-commit scoping means an earlier untrailered commit cannot be retroactively justified without rewriting pushed history. That surfaced on this very branch: v1.51.0 registered the script in `templates/manifest.yaml` with no trailer. The resolution was to touch that file legitimately here — its `purpose` line no longer described the behaviour — rather than weaken the scoping to make the branch pass.

Also fixed: the FAIL message referenced `$before`/`$after` after those variables were renamed, so the failure path died with `unbound variable` instead of printing its diagnosis. Only visible because the failure path was exercised rather than assumed — the third time on this branch that testing the unhappy path found a defect the happy path hid.

Touches: `scripts/check-adoption-journal.sh`, `templates/manifest.yaml`, `docs/spec.md` (B-050 Rule), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump (address-review fixes).

## v1.51.2 — 2026-08-20

**The vacuous-pass fix had a second layer, and the `WARN` wording is what found it.** v1.51.1 added `fetch-depth: 0` so CI would have the history to compute a merge-base. The next CI run warned anyway: `actions/checkout` gives full history but creates **no local branch for the base** — only `origin/main` exists, so `git rev-parse --verify main` still failed and the check still did not run.

The script now resolves `$BASE`, then falls back to `origin/$BASE`.

**This is the payoff for the change made one version earlier.** Had the cannot-compare path still printed `OK:` and exited 0, `fetch-depth: 0` would have looked like a complete fix — green CI, inert check, and no signal that anything was wrong. Instead the run said plainly *"This is NOT a pass; the check did not run"*, and the remaining layer was visible immediately.

A check that announces its own inability to run is worth more than one that is merely correct when it does.

Touches: `scripts/check-adoption-journal.sh` (base-ref resolution + the reason recorded inline), `docs/spec.md` (B-050 Test field), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump.

## v1.51.1 — 2026-08-20

**The new linter was passing vacuously in CI — fixed, and made incapable of doing so silently again.** Its first real CI run printed `OK: no 'main' ref to compare against — nothing to check` and exited 0. `actions/checkout@v4` defaults to a shallow single-branch clone, so `main` does not exist as a ref on the runner, and the script took its cannot-compare path on every PR. As merged it would have provided **zero protection while reporting green** — the worst available failure mode for a check whose whole job is catching an omission.

Found by reading what the step actually printed rather than trusting the green tick. It was flagged as a risk in PR #19's own reviewer notes ("a shallow clone could make it pass vacuously — the worst kind of green") and was already true at the time of writing.

**A third fix, found by the linter firing on its own branch.** Registering the new script in `templates/manifest.yaml` counts as a `templates/` change, so the check failed — correctly, by its own rule, on a change consumers never receive (`tier: meta-only`, `exported_by_starter: false`). That exposed a design flaw in the escape hatch: `ADOPTION_SKIP=1` is an environment variable **CI cannot see**, so the override worked locally while the build failed anyway. The hatch is now an `Adoption-Skip: <reason>` commit trailer — it travels with the commit, is visible to CI, and puts the justification in permanent history rather than a shell invocation nobody can audit later. The env var survives for local one-off runs and now says explicitly that it will not satisfy CI.

**Two fixes, and the second matters more.** The workflow now sets `fetch-depth: 0` so a merge-base exists. And the cannot-compare paths no longer print `OK:` — they print `WARN: cannot verify` on stderr, stating outright that this is **not a pass** and naming the shallow checkout as the usual cause. Exit stays 0, because a fresh local clone with no remote is a legitimate case; what changes is that a check which could not run can never again be mistaken for one that ran and found nothing.

That distinction is the actual lesson. The original wording collapsed "nothing to check" and "cannot check" into the same reassuring output, which is how the vacuous pass survived being written, reviewed, and shipped.

Touches: `.github/workflows/template-self-test.yml` (`fetch-depth: 0` with the reason recorded inline), `scripts/check-adoption-journal.sh` (both cannot-compare paths + header comment), `docs/spec.md` (B-050 Test field), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 6 linters green. Patch bump (defect fix in a check that shipped hours ago; no rule change).

## v1.51.0 — 2026-08-20

**The adoption-journal obligation is now mechanically checked (B-050).** `scripts/check-adoption-journal.sh` fails when a tracked file under `templates/` differs from the merge-base and `ADOPTION.md` has gained no new `## A-NNN` heading. Wired into `template-self-test.yml` alongside the other five linters, bringing the set to six.

**This closes a deferral that lasted exactly one commit.** D-031 recorded the mechanical check as deferred-not-rejected, reasoning that "the obligation is stated in B-047 and reviewable in a PR diff today" and that the format should survive a few real changes before mechanising. The very next `templates/` change omitted its entry (PR #16) and nothing caught it but a reviewer reading the diff. One commit was the answer to how long the format needed to settle.

**The check is deliberately shallow, and that is the design.** It verifies an entry was *added*, never that the entry is correct. PR #17's second Block finding was an adoption entry that existed but named two of three affected files — this script would have passed it. A linter that appeared to guarantee correct entries would make that miss *more* likely, not less, by displacing the review attention that actually caught it. What it buys is narrow and real: the entry can no longer be forgotten entirely, which is the failure that occurred.

**Escape hatch with a cost.** `ADOPTION_SKIP=1` covers a `templates/` change consumers genuinely need not mirror — a typo in a template comment, say, which the script cannot distinguish from a rule change. Using it obliges saying why in the commit message, because an unexplained override is precisely the failure the script exists to prevent.

**Planted-violation tested before shipping**, which caught a real bug: an inline bash pluralization (`$( (( x )) == 1 && ... )`) was a syntax error that made the script exit 2 on every invocation. It would have failed CI on arrival. All four paths now verified — templates/ change with no entry exits 1 and names the file; adding an entry exits 0; `ADOPTION_SKIP=1` exits 0 with the justification notice; a branch touching only `scripts/` exits 0 as not applicable.

Touches: `scripts/check-adoption-journal.sh` (new), `.github/workflows/template-self-test.yml`, `templates/manifest.yaml`, `docs/spec.md` (B-050 frozen + D-031 option (e) marked closed), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. **No `templates/` content change**, so no adoption entry is required — the new linter confirms this itself. All 6 linters green. Minor bump (new frozen block + new shipped check).

## v1.50.0 — 2026-08-20

**Proposals end with a command list, not a sentence (B-049 + D-033).** The invitation line becomes the valid inputs rendered as inline-code spans on one comma-separated line — `` `1 gogogo!`, `2 gogogo!`, `1 2 gogogo!` or `3` `` — replacing prose the reader had to decode into digits. Every entry is typed or tapped verbatim.

**Why the prose form failed.** *"Type `1 gogogo!` for the [change] option, or `2` / `3` for the [info] options"* required working out which digits take the token and which do not, every time, from a sentence whose shape changed with the mix of options. That is a decoding step standing between the user and an action already decided on. It also degraded with scale in a way that was easy to miss: two options read fine, four or five accumulated clauses while the underlying choice stayed simple.

**The bound is the design, not a detail.** "List the sensible variations" without a rule is the power set — five options produce thirty-one entries, worse than the sentence it replaces. The line is restricted to: every option individually; the all-`[change]` combination on a "Choose any" list carrying more than one; and any combination the proposal itself recommends. A "Choose one" list shows no combinations at all, since multi-select against that form is invalid.

**Rendering.** Inline-code spans are deliberate: terminal themes colour them, so each command separates visually from the surrounding text. Markdown cannot specify a colour directly, and rendering the commands as links was rejected — links imply navigation the entries do not have.

**A fenced block with one command per line was tried and discarded.** Clearer for long lists, but it costs five or six vertical lines on every proposal, and its per-command descriptions duplicate the numbered options directly above. One line carries the same information.

Gate conditions are untouched. B-028's three invitation forms are unchanged; B-037's `✏️`/`👀` markers still prefix numbered options and still never appear on the command line itself. A project on the old rendering and one on the new behave identically — only the last line of a proposal looks different, which is why A-006 documents skipping as genuinely free.

Touches: the C4 `proposal-format` region byte-exact across `WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md` (B-022 verified green); `docs/spec.md` (B-049 frozen + D-033); `ADOPTION.md` (A-006, same PR per B-047); `VERSION` + `CHANGELOG.md` + `PROJECT_STARTER.md`. All 5 linters green. Minor bump (new frozen block + C4 region edit).

## v1.49.1 — 2026-08-20

**Address two Block findings on PR #17 — stale non-C4 prose and an incomplete adoption entry.**

**Finding 1: the canonical workflow contradicted the region that overrides it.** v1.49.0 put B-048's bundled sub-steps into the C4 `proposal-format` region, but `WORKFLOW.md`'s detailed node (3) still ended *"After this, Claude stops — PR review is out-of-band."* A reader following the detailed workflow would never bundle, and the two halves of the same document disagreed.

This is the exact failure the kit has documented since v1.43.x: *Claude reliably applies what's in the loaded C4 region and reliably misses content that's only in non-C4 prose*, so a region edit obliges sweeping the mirrors. That lesson is written into this repo's own changelog and was reproduced anyway. Nodes (3) and (4) now carry the conditional bundled sub-steps, including constraint (4)'s mechanical-findings-only limit.

**Finding 2: A-005 named two of the three affected files.** The entry listed `CLAUDE.md` and `CONTRIBUTING.md` but omitted `WORKFLOW.md`, whose C4 region this PR also changes byte-exact. Worse than a documentation gap — the Affects list is what an adopter follows, so it would have produced a project that synced two of three tiers and then failed `check-rule-consistency.sh` with no clue why. The entry now names all three, says explicitly that they must move together and why, and directs adopters to update the `WORKFLOW.md` node prose alongside the region.

Both findings were mechanical under B-048's own constraint (4) — a stale prose mirror and a missing filename, neither requiring interpretation — so both were fixable in a bundled address-review round, which is the behaviour v1.49.0 introduced.

Touches: `WORKFLOW.md` (nodes 3 and 4), `ADOPTION.md` (A-005 Affects + Adopt), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. C4 region untouched and verified still byte-exact. All 5 linters green. Patch bump (address-review fixes; no rule change to B-048).

## v1.49.0 — 2026-08-20

**Review requests bundle into the PR-open and address-review nodes (B-048 + D-032).** Where a project has a reviewer that can be invoked non-interactively, PR-open becomes atomic over `gh pr create` → request review → relay verbatim, and each address-review node over fix commit → push → `gh pr edit` → re-request → relay. One `gogogo!` per node instead of two. Where review is manual or out-of-band, both nodes are unchanged.

**This does not weaken B-044.** The per-commit atom is untouched — each address-review fix is still one commit with one authorization. What changes is what a *node* is atomic over, and the precedent already existed: the merge node is atomic over three sub-steps because surfacing deploy separately after a merge is friction with no decision attached. Requesting review after opening a PR is the same shape.

**Four constraints, each from an observed failure rather than an anticipated one.** A dispatch was sent into a session chosen by heuristic before the rule required naming one; a bundled dispatch failed mid-flight on a writer lock that was checkable beforehand; a review command scoped to "every open PR" was invoked without stating which PRs that covered; and a "clear bug" was nearly auto-fixed that closer reading showed did not exist.

**Constraint (4) is the load-bearing one.** Bundled address-review fixes are limited to mechanical findings — a broken link, a missing entry, an absent flag. Anything requiring interpretation stops and is surfaced unfixed. Full autonomy was considered and rejected: auto-fixing inverts the never-judge rule from "do not dismiss findings" into "decide a finding is correct and act before the user reads it" — the same faculty, the same failure mode. A loop where Claude adjudicates the second model's findings removes the human that made the second opinion worth having (B-007).

**Also rejected:** a `PostToolUse` hook firing review automatically on `gh pr create`. A hook fires with no proposal in front of it — not "one token authorized two things" but "nothing authorized this" — and it is the one option where the user cannot see what is about to happen before it happens.

**The mechanism stays out of the kit.** B-010's no-default-reviewer rule is intact: this block governs *when* a review request may be bundled into a node, never *who* reviews or how they are invoked. The concrete dispatch command is host-specific and lives outside the repo — the same mechanism/content split as B-046.

Touches: the C4 `proposal-format` region byte-exact across `WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md` (B-022 verified green); `docs/spec.md` (B-048 frozen + D-032); `ADOPTION.md` (A-005, in the same PR per B-047); `VERSION` + `CHANGELOG.md` + `PROJECT_STARTER.md`. All 5 linters green. Minor bump (new frozen block + C4 region edit).

## v1.48.4 — 2026-08-20

**Add the `ADOPTION.md` entry v1.48.3 should have carried — addresses the Block finding on PR #16.** v1.48.3 changed `templates/docs/pr_review_instructions.md`, a consumer-shipped file, without adding a journal entry. B-047 requires one in the same PR for exactly that kind of change. `A-004` now covers the clarified per-commit coverage rule.

**This is the enforcement gap, arriving on schedule.** D-031 deferred the mechanical check — a linter failing when a `templates/` change merges with no new entry — on the reasoning that "the obligation is stated in B-047 and reviewable in a PR diff today." The very next `templates/` change omitted the entry, and nothing caught it except a reviewer reading the diff. The deferral was a judgement call about how long the format needed to settle before mechanising it; one commit is the answer.

`A-004` also documents the **skip** case honestly: a project that wants its reviewers held to the stricter reading — a commit-scoped comment on every commit regardless of inline findings — should not adopt this. That is more audit trail per review and a legitimate choice; the kit simply no longer requires it.

Touches: `ADOPTION.md` (A-004), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 5 linters green. Patch bump (journal entry for an already-landed change).

## v1.48.3 — 2026-08-20

**Fix a self-referential cross-reference in the review rubric, and state the per-commit alternatives explicitly.** Output-contract item 2 ended its third bullet with `(see 2)` — item 2 pointing at itself. The intended target is item 3, "Clean commits are NOT silently skipped." A reader following that pointer lands back where they started.

**The ambiguity it masked.** Item 2 lists three ways a commit can be covered — inline comments, a commit-level review, or an explicit clean-commit comment — but never says outright that *any one of them suffices*. Read strictly, "each commit gets at least one comment" can be taken as requiring a commit-scoped comment on top of whatever inline findings were already posted. Observed behaviour across two real reviews took both readings: PR #14 covered its single commit with four inline comments and no commit-scoped line, PR #15 posted `No findings on c03c76d`. Both are compliant under the intended reading; only one is compliant under the strict one. The rubric now says so directly, and names the actual failure — a commit with no comment of any kind.

Touches: `templates/docs/pr_review_instructions.md` (item 2), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 5 linters green. Patch bump (documentation correctness; no rule change — this states what was already meant).

## v1.48.2 — 2026-08-20

**Bound the network calls the `/updates` path makes — addresses two Strong findings from the PR #13 review.** All three `curl` invocations shipped with `-fsSL` and no timeout: the skill's journal fetch and both bootstrap install commands in `ADOPTION.md`. Each now carries `--connect-timeout 10 --max-time 60`.

**Why this mattered more than a missing flag.** The skill promises that on fetch failure it says so and stops, rather than answering from memory of a previous run. An unbounded `curl` defeats exactly that promise: a stalled DNS, TCP or TLS connection never returns, so the fail-and-stop path never executes and the session hangs instead. A hang is strictly worse than an error, because an error is actionable. The skill's step 1 now states the flags are load-bearing rather than decoration, so a future edit doesn't quietly drop them.

**The findings were reported before v1.47.0 merged and were not read.** Codex posted the first at 2026-08-18 19:26 against the skill fetch, and the second at 2026-08-19 04:12 against the bootstrap commands added in v1.48.1; PR #13 merged at 04:28. The merge proposal asserted that review was un-run without checking, so both Strong findings landed on `main` unaddressed. Recorded here because the process failure is the more useful lesson than the missing flag: the adoption journal and `/updates` were built in that PR to stop drift going unnoticed, and an unread review is the same class of problem one layer up.

**A-003 amended rather than a new entry**, per B-047 — the timeouts are a correction to an existing adoptable change, not a new one. The entry now tells anyone who adopted before v1.48.2 to re-copy the skill, since an unbounded fetch is the difference between a clean failure and an indefinite hang.

Touches: `templates/.claude/skills/updates/SKILL.md` (fetch + step-1 note), `ADOPTION.md` (both install commands + A-003 amendment), `VERSION`, `CHANGELOG.md`, `PROJECT_STARTER.md`. All 5 linters green. Patch bump (defect fix; no rule or format change).

## v1.48.1 — 2026-08-19

**Break the bootstrap paradox in `ADOPTION.md` — you cannot learn about `/updates` from `/updates`.** v1.48.0 shipped the skill as entry A-003, which meant a project created before v1.48.0 had no way to be told it existed: the skill announces adoptable changes, and the skill is itself an adoptable change. A-003's Check only helps someone already reading the journal by hand.

The "How to use it" section now leads with `/updates` and carries an explicit **"Don't have `/updates` yet?"** escape hatch — a `curl` one-liner that installs the skill directly, plus the reminder that this file is perfectly readable on its own since every Check is a plain command. Anyone who reaches the journal, by any route, can now get unstuck without already having the thing they came to learn about.

**A-003 gains the user-level install option, and recommends it.** The entry previously described only the per-project copy at `.claude/skills/updates/SKILL.md`. Claude Code also reads `~/.claude/skills/`, which applies to **every project on a machine** — one install instead of one per project, and it covers projects that do not exist yet. For anyone running several projects from one machine that is strictly better: the per-project copy has to be repeated and then kept in step everywhere.

That also means A-003 needs **two** Checks, and they can legitimately disagree: a user-level install leaves the per-project Check reporting `not-adopted` while `/updates` works fine. The entry now says so explicitly rather than leaving a false negative for the skill to trip over when it reports on itself.

Patch bump — documentation and an additional install path. No change to B-047's frozen rule, the entry format, or any `templates/` file.

## v1.48.0 — 2026-08-18

**`/updates` skill — the intended way to consume the adoption journal (A-003).** v1.47.0 shipped `ADOPTION.md` but left the invocation as "read this URL and tell me what's missing" — a paragraph to type, every time, in every project. Nobody types that. The skill holds the URL so it is never typed: in any project built from the kit, `/updates` fetches the live journal, runs each entry's Check against that project, and reports only what is not adopted.

**Quiet when current.** The skill is explicitly instructed to answer in one line and stop when nothing is missing — no table, no summary of what it checked, no restating adopted entries. Being up to date is the common case and must not produce a wall of text, or the skill stops getting run.

**Reports and proposes; never applies.** Adoption is a normal state-mutating change and goes through `gogogo!` like anything else. The skill carries the two rules that make adoption safe into its proposal: C4 regions are replaced **byte-exact and only where the project already has them** (a project that deliberately dropped a region must not have it re-added — re-imposing a removed rule is a regression, not an update), and entries flagged adopt-together are adopted together.

**Uses `curl` via Bash rather than WebFetch**, since WebFetch is frequently not permitted and this is a plain public file — the kit's own README already documents that friction. On fetch failure the skill says so and stops; it is explicitly forbidden from answering from memory of a previous run, because a stale answer here is worse than no answer.

**This commit exercises B-047's obligation one commit after freezing it.** The skill is a new file under `templates/`, so it ships to consumers, so it needs its own journal entry — `A-003`, with the Check `test -f .claude/skills/updates/SKILL.md`. New projects get the skill at bootstrap; the entry exists for projects created before v1.48.0.

Also considered and skipped: a page on `phoenixtemplate.com`. It would serve a human browsing the site, but it does not shorten anything — with the skill, no URL is ever typed or read. Different problem, different repo.

Touches: `templates/.claude/skills/updates/SKILL.md` (new); `templates/manifest.yaml` (registered, 47 entries, validator green); `ADOPTION.md` (A-003); `VERSION` + `CHANGELOG.md` + `PROJECT_STARTER.md` per B-002. All 5 linters green. Minor bump per WORKFLOW.md (new shipped template file).

## v1.47.0 — 2026-08-18

**Adoption journal — `ADOPTION.md` (B-047 + D-031).** Consumers drift silently: the kit ships a rule, every project built from it keeps the old text until someone remembers to hand-sync, and nothing surfaces the gap. The projects keep working; they just quietly disagree with the kit and with each other. `ADOPTION.md` is the consumer-facing feed of what a project built from the kit should pick up — distinct from `CHANGELOG.md`, which records every kit change including the large majority consumers never touch. **Absence of an entry is a positive statement that nothing is required.**

**Why a journal and not a sync script.** The obvious fix was `scripts/sync-kit-rules.sh` — fetch `templates/CLAUDE.md` from GitHub, replace the C4 regions in place. Measuring actual drift against a real consuming project killed it: that project carries **no `env-metadata-contract` region at all**, having dropped it deliberately because it does not apply, so a region-copying script would re-impose a rule it removed on purpose. And since most kit changes need no consumer action, the script must either over-apply or carry a hand-maintained exclusion list that rots. A journal moves the judgment to where the knowledge is, and keeps adoption inside the propose-and-confirm gate that governs everything else here. It also fails in the better direction: a forgotten journal entry is a visible omission; a subtly wrong sync script rewrites files nobody reads.

**Per adoptable change, not per commit or per version.** This kit routinely splits one rule across several commits — v1.44.0 put `review-post!` in the C4 regions and the rubric, v1.44.1 swept the non-C4 prose mirrors that still described the old unconditional behaviour. Adopting only the first leaves a consumer's docs contradicting the region that overrides them, so that is one entry, not two.

**IDs are merge-ordered, not version-ordered.** B-044's per-commit `VERSION` bumps plus rebase merges mean a long-lived branch lands commits numbered *below* what is already on `main` — a consumer tracking "adopted through v1.46.0" would skip a newer entry carrying an older number. Entries are therefore `A-NNN`, assigned at merge, never reused, and that ID is what a consumer records. Entries are created at **merge**, not at commit: unmerged work is not adoptable.

The merge-time rule came from a real case rather than speculation — **PR #10 sat unmerged for 77 days** and landed on 2026-08-17 carrying June commits. It touched only `DEV_NOTES.md`, so it needs no entry at all, which is exactly the wanted behaviour: staleness matters to the journal only when the change is consumer-facing.

**Backfilled entries:** `A-001` — `review-post!` (v1.44.0..v1.44.1, B-045/D-029), C4 `gate-clause` + `proposal-format` byte-exact plus the non-C4 review prose and the rubric, with an explicit note to adopt both versions together. `A-002` — host capabilities (v1.46.0, B-046/D-030), a non-C4 section that is safe to paste, noting that v1.45.0's superseded per-capability form must **not** be adopted. Each entry carries a one-line **Check** command a consuming project runs as-is.

Mechanical enforcement (a linter failing when a `templates/` change merges with no journal entry) is **deferred, not rejected** — the obligation is stated in B-047 and reviewable in a PR diff today; the check is worth building once the format has survived contact with a few real changes.

Touches: `ADOPTION.md` (new); `docs/spec.md` (B-047 frozen + D-031); `VERSION` + `CHANGELOG.md` + `PROJECT_STARTER.md` per B-002. **No `templates/` file changes**, so this commit requires no entry in its own journal. All 5 linters green. Minor bump per WORKFLOW.md (new frozen spec block + new consumer-facing surface).

## v1.46.0 — 2026-08-18

**Host capabilities discovered through an index, not a per-capability list (B-046 amended, D-030 (f)).** v1.45.0 named one capability directly — *"if `~/docs/file-exchange.md` exists, read it."* That form survived exactly as long as there was one capability doc. A second one made the flaw concrete: the kit would accrete one vendor-shaped bullet per capability the operator happens to run, arriving slowly enough not to look like the de-personalization regression it is, and forcing a kit change plus a consumer re-sync every time a doc is added.

**The section now names a single entry point:** `~/docs/README.md`, an index of one line per capability — what it is and when to reach for it. If it exists, the session reads it, then reads a specific doc on demand when a task calls for that doc. If it does not exist, the host provides no capabilities and the absence is **completely silent** — no warning, no prompt, no mention.

**The property this buys:** adding a capability on a host requires **no kit change at all** — a new index line and a new doc, both host-side. The kit's surface stops growing with one operator's infrastructure, which is what B-046 existed to guarantee and what the per-capability form quietly gave up.

**Token cost is now bounded too.** Only the index loads by default; capability docs are read on demand. Under the v1.45.0 form every capability's description sat in the loaded section whether or not the session ever touched it.

Amended in place rather than superseded: v1.45.0 has not been merged and no PR is open, so B-046 gains a corrected Rule and Test instead of a B-047 superseding a block that would otherwise have shipped wrong. D-030 gains `Considered` option (f) recording the rejected per-capability form and why a second doc was what exposed it, plus an `Implemented in` note covering both versions.

Test (3) is new and is the real regression guard: *adding a capability must require no kit change.* Test (4) additionally forbids any capability **name** appearing in the kit, not just hosts and domains.

Touches: `templates/CLAUDE.md` (section rewritten — still non-C4, no C4 region touched, B-022 green by construction); `docs/spec.md` (B-046 Rule + Test; D-030 Considered + Implemented in); `VERSION` + `CHANGELOG.md` + `PROJECT_STARTER.md` (per B-002). All 5 linters green. Minor bump per WORKFLOW.md (behavior change to a frozen block's Rule).

## v1.45.0 — 2026-08-18

**Host capabilities discovered by convention, never assumed (B-046 + D-030).** `templates/CLAUDE.md` gains a **Host capabilities (optional)** section: capabilities the *host* provides but the *project* does not ship are discovered at a fixed documented path, and **absence is silent** — the session proceeds without the capability and never reports it as missing. First capability is file exchange at `~/docs/file-exchange.md`.

**The kit ships the mechanism, never the content.** The section names a path and a contract — no host, project, domain, or infrastructure. A consumer who has never heard of host capabilities sees no behavior change, no warning, and no prompt; a consumer who wants host-local extension docs gets a convention that works for them too.

**Why it isn't just a concrete path.** Putting `/root/projects/<name>/docs/file-exchange.md` in the kit would work immediately and — since `docs/spec.md` already names sibling projects throughout the decision log — leak nothing new. It was rejected anyway: it reverses the deliberate de-personalization of A1–A3 (v1.11.2–v1.13.0, `denisbalon/` parametrized to `<GITHUB_USER>`, vendor specifics removed or explicitly labeled), and ships every clone on every machine a line that is true on exactly one machine. Splitting mechanism from content resolves both: the convention is honest public kit content, the subject matter stays on the host.

**Why a fixed path rather than a search.** Instructing the session to *find* the doc by name costs a filesystem scan every session and can match an unrelated same-named file inside some project's `docs/` directory — the wrong file, silently. A documented path is the disciplined form of the same idea.

**Also rejected:** a private overlay repo plus a fetch hook (over-engineering — the content was already versioned in a private repo cloned on the host, so an overlay added a second access grant for nothing); encrypting internal docs into the public repo via git-crypt/SOPS/age (the ciphertext would be public *permanently*, so one key compromise or enough elapsed time makes it retroactively readable, and filenames and sizes leak regardless); host-level `~/.claude/CLAUDE.md` with no kit change (viable and zero-footprint, but invisible to the kit and un-versioned, so every machine re-derives it). Full comparison in D-030.

The section carries an explicit **no-exfiltration clause** — host capability docs are host-local, not project content, and their contents must never be copied into a tracked file, commit message, PR body, or any surface that leaves the host. That clause exists because the realistic failure mode is habit rather than mechanism: a session holding such a doc in context can paste it somewhere public, which no convention can prevent and must therefore name.

Touches: `templates/CLAUDE.md` (new non-C4 section between §"Session start" and §"Sensitive context" — **no C4 region touched**, so B-022 is green by construction); `docs/spec.md` (B-046 frozen + D-030); `VERSION` + `CHANGELOG.md` + `PROJECT_STARTER.md` (per B-002). Deliberately not touched: `WORKFLOW.md` and `templates/CONTRIBUTING.md` — a session-facing capability note is neither a workflow rule nor an operational procedure, so B-021's three-tier redundancy doesn't apply. All 5 linters green. Minor bump per WORKFLOW.md (new frozen spec block + new shipped template behavior).

## v1.44.1 — 2026-08-17

**Sweep non-C4 `review-post!` prose mirrors (commit #2 of the B-045 / D-029 rollout).** v1.44.0 put the rule in the two C4 regions (`gate-clause`, `proposal-format`) and in `templates/docs/pr_review_instructions.md`, but six non-C4 prose mirrors still described prepare-then-offer as unconditional with no mention of the exception. Left alone they'd contradict the C4 region that now overrides them — and the C4 region is the text Claude actually applies, so the mirrors would read as a second, stricter rule that no longer exists. Same failure mode B-041 named: content stranded outside the loaded region drifts and misdirects.

Highest-impact of the six is the `templates/CLAUDE.md` "Review is out-of-band" one-liner, which loads into context on every consumer session.

Touches: `WORKFLOW.md` §"PR review" — reviewer-flow step 3 and the output-contract summary paragraph. `templates/CONTRIBUTING.md` — §6 of the workflow list, reviewer-flow step 3, and the review-heuristics bullet. `templates/CLAUDE.md` — the review one-liner below the C4 blocks. Each gains a clause naming `review-post!`, its open-PR-set semantics ("every PR open when the command lands"), and its three-artifact scope boundary, worded to match the surrounding tier's voice rather than pasted verbatim. No C4 region is touched, so B-022 stays green by construction.

After this commit, `git grep -n "offer a separate posting action"` and the equivalent gated-action phrasings all carry the exception clause; no active surface describes prepare-then-offer as unconditional. `PROJECT_STARTER.md` Template-version header bumped to v1.44.1 + changelog row added (per B-002). All 5 linters green (C4 / spec / doc-refs / placeholders / manifest). Branch `feat/review-post-command` is ready for PR-open as a separate `gogogo!`, title `feat: review-post! scoped review-publishing token v1.44.0..v1.44.1`. Patch bump (prose sweep; no behavior change beyond what landed in v1.44.0).

## v1.44.0 — 2026-08-17

**`review-post!` — scoped immediate-publish token for PR reviews (B-045 + D-029).** Commit #1 on `feat/review-post-command`. Adds a second authorization token alongside `gogogo!`, deliberately narrow: the exact command `review-post!` authorizes reviewing **every PR that is open at the moment the command is received** and publishing each prepared review package immediately after preparing it — no separate `gogogo!`, no per-PR confirmation round-trip.

The package shape is unchanged from B-043: per-commit coverage across `main..HEAD` including an explicit "no findings on `<sha>` — `<subject>`" comment on every clean commit, inline review comments where a finding attaches to specific lines, exactly one overall PR review with `event=COMMENT`, and a separate read-back query confirming every write actually landed on GitHub.

**Hard scope boundary.** `review-post!` authorizes three artifact classes and nothing else — per-commit comments, inline review comments, and the one `event=COMMENT` overall review. PR creation, merge, close, approval, labels, PR-description edits, issue actions, local repository changes, and every other GitHub mutation keep their existing `gogogo!` gate. A plain request to review, draft, or prepare comments carries no publishing authorization at all: it produces the package and stops before any GitHub write, exactly as B-043 specifies.

**Why an exception at all.** The gate exists to keep a misread cheap. For merges, force-pushes, deletes, and deploys a misread is expensive and often irreversible, so those stay gated per-action. Review comments are the opposite: additive, non-destructive, editable and deletable after the fact, and — under B-043 — already fully inspected in-session before any token gets typed. Charging both classes the same confirmation price is what made bulk review passes annoying enough that reviews stopped landing on GitHub at all (recorded as DEV_NOTES item 7), which is worse for the audit trail than the fan-out risk. The exception is therefore drawn along blast radius rather than along state-mutation.

**What B-040 keeps.** `review-post!` is a *distinct literal token*, not a widening of `gogogo!`. Authorization is still carried by an exact string the user types — never by natural-language imperative, never by Claude's confidence that it understood a request. B-040's anti-misread core is untouched; only its "the **only** authorization channel" clause is amended to "only, with exactly one narrow scoped exception."

**Accepted cost, chosen explicitly.** One token publishes to an unbounded open-PR set with no per-PR checkpoint — `review-post!` typed while five stale PRs are open publishes five reviews. A narrower variant was surfaced with this tradeoff spelled out (bare `review-post!` → current branch's PR, `review-post! <PR#>` → explicit, `review-post! --all` → fan-out) and rejected in favor of the sweep, because the multi-PR pass is the ergonomic point of the command. See D-029.

Touches: `docs/spec.md` (B-045 added frozen; D-029 added; B-043 Status gains a refined-by line; B-040 Status gains an amended-by line); the C4 `gate-clause` + `proposal-format` regions byte-exact across `WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md` (B-022 verified green); `templates/docs/pr_review_instructions.md` (preamble ¶ + output-contract item 1, using the wording from the source spec); `PROJECT_STARTER.md` (Template-version header + changelog row per B-002); `CHANGELOG.md` + `VERSION`. Commit #2 (v1.44.1, its own `gogogo!`) sweeps the non-C4 prose mirrors at `WORKFLOW.md` §"PR review", `templates/CONTRIBUTING.md` §6 + §review-heuristics, and the `templates/CLAUDE.md` review one-liner. All 3 linters green (C4 / spec / doc-refs). Minor bump per WORKFLOW.md (new frozen spec block + C4 region edit).

## v1.43.5 — 2026-05-28

**Close rule gap surfaced by PR #9 re-review — PR title + body update on each address-review commit (B-044 / D-028 address-review iteration #2).** The v1.43.4 commit fixed the two Strong findings from the original review, but the v1.43.0 rule as shipped only described title-range generation at PR-open time; it didn't explicitly say "and gets updated when address-review commits extend the range." On PR #9 itself the reviewer caught this — after `eee3756` landed, the PR title still said `v1.43.0..v1.43.3` and the body said "4 atomic commits", contradicting the very rule the PR introduces. The honest reading is that the rule had an implicit clause that the operator (me) failed to apply because it wasn't written down explicitly. This commit writes it down: the C4 `proposal-format` region across `WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md` now appends an explicit obligation to the title-range claim — **"each address-review commit that extends the range obligates a `gh pr edit <PR#> --title \"...\" --body \"...\"` in the same turn as the commit's push, so PR metadata stays in sync with the branch's commits"** (B-022 verified green byte-exact). The WORKFLOW.md §"The on-branch workflow" node (4) Address-review iterations + the templates/CONTRIBUTING.md mirror + the docs/spec.md B-044 Rule clause (4) all get the same addition for consistency. The metadata edit on PR #9 itself happens as a separate `gh pr edit` action authorized by the same `gogogo!` that authorized this rule amendment (the user's multi-action authorization for option 2 of the proposal). PROJECT_STARTER.md Template-version header bumped to v1.43.5 + changelog row added (per B-002). All 3 linters green (C4 / spec / doc-refs). Patch bump (rule-text clarification; no behavior change to B-044's frozen rule — closing an implicit-vs-explicit gap, not adding new mechanics).

## v1.43.4 — 2026-05-28

**Address PR #9 review findings — C4 commit-shape ordering bug + B-005 Rule stale-numbered-step (B-044 / D-028 address-review iteration).** Both Strong findings on the on-branch per-node cadence rollout PR. **Finding #1 (Strong, C4-loaded surface — high impact):** the `proposal-format` C4 region across `WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md` carried `spec? → bump → code → CHANGELOG section → commit`, but the non-C4 expansion at `WORKFLOW.md:113-119` (and B-044 spec text, and `templates/CONTRIBUTING.md` §"On-branch per-node cadence") puts CHANGELOG BEFORE code: `(a) spec → (b) bump → (c) CHANGELOG → (d) code → (e) commit`. The (a)-(e) order is the original spec; the C4 wording was the bug, inherited verbatim from phoenixcnc PR #13's C4 text (their PR has the same bug — to be reported back upstream). Fixed by surgical swap "code → own `## v<X.Y.Z>` CHANGELOG section" → "own `## v<X.Y.Z>` CHANGELOG section → code" in all 3 byte-exact-synced files (B-022 verified green). **Finding #2 (Strong):** `docs/spec.md:49` (B-005 Rule) said "Step 5 of the `gogogo!` workflow (deploy) is a no-op for `phoenixtemplate`" — but after B-044, deploy is no longer "Step 5"; it's the third sub-step of the merge `gogogo!` (which is node 5 of the per-node cadence). Rewrote the Rule to describe deploy as "the deploy sub-step of the merge `gogogo!` (third of three sub-steps per B-044, atomic over `gh pr merge --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy)" while preserving the frozen behavior (deploy still no-op for this meta-repo; documented-as-no-op rather than skipped so the merge `gogogo!` stays atomic over the same three sub-steps as consumer projects). Rationale + Test fields left intact (they didn't reference numbered steps). PROJECT_STARTER.md Template-version header bumped to v1.43.4 + changelog row added (per B-002). All 3 linters green (C4 / spec / doc-refs). Patch bump (address-review fixes; rule wording fixes, no behavior change to either frozen rule).

## v1.43.3 — 2026-05-28

**Sweep stale 6-step refs in active workflow surfaces (commit #4 of the per-node-cadence rollout — B-044 / D-028; final commit on the rollout branch before PR-open).** Three active surfaces still pointed at the bundled-6-step model and would have misdirected the user at exactly the wrong moments. Touches: `.githooks/pre-push` line 18 — the post-block guidance message printed when someone tries to push directly to `main`; stale text here is high-impact because it's seen at the exact violation moment. Updated to "See CLAUDE.md / WORKFLOW.md for the on-branch per-node gogogo! cadence." `templates/.githooks/pre-push` line 18 — same message in the hook shipped to consumer projects via `make install-hooks`. `templates/.claude/skills/spec-block/SKILL.md` line 39 — closing "Stop" step of the `/spec-block` skill, loaded into Claude's context every time the skill runs; rewrote so the Block insert maps to **sub-stage (a) of the next atomic commit** on the on-branch per-node `gogogo!` cadence (was "step 2 of the next `gogogo!` on-branch 6-step workflow"). After this commit, `git grep -nE "6-step|on-branch 6-step"` returns nothing in tracked files outside historical CHANGELOG entries (`CHANGELOG.md` + `templates/CHANGELOG.md` — none after this rollout), `PROJECT_STARTER.md` changelog table rows for v1.41.0 / v1.42.0 (audit trail), and the superseded `B-042` / `D-026` spec blocks in `docs/spec.md` (audit trail). PROJECT_STARTER.md Template-version header bumped to v1.43.3 + changelog row added (per B-002). Branch is now ready for PR-open as a separate `gogogo!` (title `feat: per-node gogogo! cadence v1.43.0..v1.43.3`). All 3 linters green (C4 / spec / doc-refs). Patch bump (active-surface sweep; no spec/behavior change beyond what landed in v1.43.0).

## v1.43.2 — 2026-05-28

**Sweep stale 6-step refs in bootstrap/template surfaces (commit #3 of the per-node-cadence rollout — B-044 / D-028).** v1.43.0 + v1.43.1 covered the C4 trio + WORKFLOW.md + templates/CONTRIBUTING.md + root CONTRIBUTING.md + docs/spec.md, but bootstrap-tier and template-shipped surfaces still described the bundled 6-step (or older 5-step) flow. These files are linked from `README` / `PROJECT_STARTER` as live user-facing process docs (and `templates/CLAUDE.md` is loaded every consumer session), so anyone bootstrapping the kit, importing the process layer, or just running a Claude session in a consumer project would have received contradictory guidance after v1.43.0 lands without this sweep. Touches: `PROJECT_STARTER.md` lines 6 (kit-index process-layer description) + 13 (WORKFLOW.md doc-table row) + Template-version header (1.42.1 → 1.43.2) + Template changelog backfill rows for v1.43.0 / v1.43.1 / v1.43.2 (process miss from commits #1/#2 fixed retroactively per B-002 — those commits should have bumped PROJECT_STARTER.md too). `BOOTSTRAP.md` lines 11 (Process-layer scope table), 19 (reading-order item 2), 155 (first-commit template body — the wording NEW projects bootstrapping from the kit see in their seed commit). `MIGRATION.md` line 32 ("Importing just the process layer"). `README.md` line 13 (top-level Process row). `templates/CLAUDE.md` line 43 — full rewrite of the non-C4 gate-section paragraph for per-node cadence (the four C4 anchor regions are untouched; only surrounding prose changed; C4 linter still passes byte-exact). `templates/docs/karpathy-claude-rules.md` lines 72-76 — rules-mapping rewritten from old "Step 2 / Step 4 / Step 5" numbering to per-commit atomic sub-stages (a)/(d)/(e) as defined in the new WORKFLOW.md node (2). `templates/docs/spec.md` line 11 — Process & versioning paragraph rewritten (the template that ships to consumers; mirrors the docs/spec.md fix in v1.43.1). `templates/CHANGELOG.md` seed wording — "part of step 3 of the 6-step workflow" → "part of sub-stage (c) of each atomic commit on the on-branch per-node cadence". Out of scope (deferred to v1.43.3 per the rollout plan): active workflow surfaces — `.githooks/pre-push` + `templates/.githooks/pre-push` (the message printed when blocking direct-to-main push — wrong moment to misdirect) + `templates/.claude/skills/spec-block/SKILL.md` (loaded into Claude's context every time `/spec-block` runs). After v1.43.3, `git grep -nE "6-step|on-branch 6-step"` will return nothing in tracked files outside historical CHANGELOG entries and the superseded B-042 / D-026 spec blocks (audit-trail). All 3 linters green (C4 / spec / doc-refs). Patch bump (docs sweep; no spec/behavior change beyond what landed in v1.43.0).

## v1.43.1 — 2026-05-28

**Sweep stale 6-step refs in meta/process tier (commit #2 of the per-node-cadence rollout — B-044 / D-028).** v1.43.0 updated the C4 `proposal-format` region + WORKFLOW.md prose for §"The on-branch workflow (per-node cadence)" + §Branching + §Pull requests, but binding workflow text in the non-C4 sections of `templates/CONTRIBUTING.md` + root `CONTRIBUTING.md` + remaining `WORKFLOW.md` prose + `docs/spec.md` Process & versioning paragraph still described the bundled 6-step (or even older 5-step) flow. Without this sweep, readers and agents would see contradictory binding instructions after v1.43.0 lands, and the new rule wouldn't actually be coherent. Touches: `templates/CONTRIBUTING.md` — Canonical-scope paragraph (line 5), Quick rules cheat-sheet rows (lines 11-15), Principles bullets (lines 22-25 + 2 new bullets: branch-name-no-suffix and no-WIP-commits), Phase frequency table (lines 35-39), TL;DR (lines 45-50), §1 "Set up the feature branch" prose (line 65), §3 "Open the pull request" intro (line 111), and full rewrite of §"Mandatory on-branch 6-step sequence" → §"On-branch per-node `gogogo!` cadence" (line 269+) mirroring WORKFLOW.md's new 5-node life-cycle with per-commit shape (a)-(e) inside node (2). Root `CONTRIBUTING.md` (line 7) — meta-repo workflow pointer updated. `WORKFLOW.md` — line 3 canonical-source description, line 5 B-021 scope clause, Phase frequency table (lines 314-318), and `gogogo_gate_workflow.md` auto-memory-seed row (line 391) updated. `docs/spec.md` Process & versioning paragraph (line 15) rewritten to describe per-node cadence + corrects the inaccurate "VERSION is single source of truth, never duplicated in prose" wording (since B-042 the three markers move together for Python projects: `VERSION` + `pyproject.toml` + `__init__.py`; the meta-repo carries only `VERSION` because the other markers are template content). Out of scope (deferred to v1.43.2 / v1.43.3 per the rollout plan, each its own `gogogo!`): bootstrap/template surfaces (PROJECT_STARTER / BOOTSTRAP / MIGRATION / README / karpathy / templates/docs / templates/CLAUDE.md non-C4 paragraph / templates/CHANGELOG.md seed) and active surfaces (.githooks/pre-push + templates/.githooks/pre-push + spec-block SKILL.md). All 3 linters green (C4 / spec / doc-refs).

## v1.43.0 — 2026-05-28

**On-branch per-node `gogogo!` cadence + N≥1 commits per branch (B-044 + D-028).** Replaces B-042's bundled-6-step-per-`gogogo!` on-branch atomic with **per-node cadence**: each of the five nodes (stake-branch, each commit, open-PR, each address-review iteration, merge) is its own concrete proposal + `gogogo!`. A feature branch may now carry N≥1 atomic commits before its PR opens; the per-commit shape (spec? → bump → CHANGELOG → code → commit + push) is preserved as the atomic unit *inside* node (2). Branch names drop the `-v<X.Y.Z>` suffix from B-042 (versions span a range across a branch's commits); the PR title carries the range `v<X.Y.A>..v<X.Y.B>` (collapses to `v<X.Y.A>` for single-commit branches). No WIP commits — every commit on a branch stays deliberate and gated. Reference implementation: phoenixcnc PR #13 (5 atomic commits across v0.34.7..v0.34.11, developed under live address-review pressure across 3 reviewer rounds). This commit (#1 of 4 on the rollout branch) updates the C4 `proposal-format` region byte-exact across WORKFLOW.md + templates/CONTRIBUTING.md + templates/CLAUDE.md (B-022 verified green); rewrites WORKFLOW.md §"The on-branch 6-step atomic sequence" → §"The on-branch workflow (per-node `gogogo!` cadence)" as a 5-node branch life-cycle with per-commit shape (a)–(e); updates WORKFLOW.md §Branching (branch-name no version suffix; PR-opens-after-N≥1-commits bullet) and §Pull requests (version-range title); adds B-044 frozen block + D-028 + supersession lines on B-042 + D-026 in `docs/spec.md`; updates `CHANGELOG.md` header prose (line 3) to describe per-node cadence. Commits #2–#4 (separate `gogogo!`s under the new cadence): v1.43.1 sweeps remaining stale 6-step refs in `templates/CONTRIBUTING.md` non-C4 + root `CONTRIBUTING.md` + remaining `WORKFLOW.md` prose + `docs/spec.md` Process & versioning paragraph; v1.43.2 sweeps bootstrap/template surfaces (`PROJECT_STARTER.md` / `BOOTSTRAP.md` / `MIGRATION.md` / `README.md` / `templates/docs/karpathy-claude-rules.md` / `templates/docs/spec.md` / `templates/CLAUDE.md` non-C4 paragraph / `templates/CHANGELOG.md` seed); v1.43.3 sweeps active workflow surfaces (`.githooks/pre-push` / `templates/.githooks/pre-push` / `templates/.claude/skills/spec-block/SKILL.md`). Historical CHANGELOG rows + B-042 / D-026 themselves NOT rewritten beyond the supersession line (audit-trail preservation). Minor bump per WORKFLOW.md (C4-region rewrite of the most-loaded text; mirrors v1.41.0's minor bump for B-042's rule rewrite).

## v1.42.1 — 2026-05-26

**Address-review fixes from codex on PR #8 — merge-shorthand drift swept across the bug class + BOOTSTRAP verify step made tier-aware.** Patch bump per WORKFLOW.md (doc fix; no behavior rule change — the canonical wording already lived in the C4 region, only the prose mirrors had drifted).

### Codex finding 1 (Strong) — merge 3-substep shorthand was missing `git checkout main`

The canonical merge 3-substep in the C4 `proposal-format` region reads `gh pr merge --rebase --delete-branch <PR#>` → `git checkout main && git pull --ff-only origin main` → deploy. Several non-C4 prose mirrors had drifted to `git pull --ff-only origin main` or `git pull --ff-only` without the prerequisite `git checkout main`. `gh pr merge` may leave the working tree on the (now deleted) feature branch or some other state, so the shorthand-without-checkout would update / deploy from whatever branch happens to be current — not `main`.

Codex flagged 4 spots (`WORKFLOW.md:248`, `templates/CONTRIBUTING.md:25`, `templates/CONTRIBUTING.md:156`, `CONTRIBUTING.md:11`). Repo-wide grep surfaced 7 more in the same bug class (transfer-note Key Insight #1: code-review-by-diff doesn't see files outside the PR's changes — sweep the bug class proactively): `WORKFLOW.md:285` (§Deploy timing), `templates/CONTRIBUTING.md:16` (cheat-sheet), `templates/CONTRIBUTING.md:51` (TL;DR), `templates/CONTRIBUTING.md:280` (Mandatory footer), `templates/CONTRIBUTING.md:290` (Deploy timing), `templates/CLAUDE.md:43` (non-C4 quick-ref), `docs/spec.md` D-026 `Chose:` line. Plus 1 spot in `CHANGELOG.md`'s v1.41.0 entry — the entry is still on the unmerged PR, so correcting it now keeps the audit trail accurate rather than locking in the typo. All 12 spots now spell the shorthand as `git checkout main && git pull --ff-only origin main` matching the C4 canonical form.

### Codex finding 2 (Nit) — BOOTSTRAP verify step probed an endpoint that 403s on the documented tier

`BOOTSTRAP.md` §Verify said `gh api /repos/<GITHUB_USER>/$PROJECT_SLUG/branches/main/protection 2>&1 | head  # should NOT be 404`. But the same release's §Branch protection now documents that GitHub Free private repos get **`403`** on this endpoint (both classic Branch Protection and Rulesets APIs). On the exact tier this change documents, the verify command tests something that's expected to fail.

Rewrote tier-aware: the `gh api` line stays but with both possible outcomes named explicitly (`200` on Pro/public = server-side protection live; `403` on Free private = expected, local hook is the fallback). Added a sibling local-hook check (`git config core.hooksPath` should print `.githooks` after `make install-hooks` runs). The bootstrap verify now closes the loop whichever tier the user is on.

### What did NOT change

- No new B-block or D-entry — the rule is unchanged; only prose drift and a verify-step rewrite.
- C4 `proposal-format` region untouched (its shorthand was already canonical).
- Smoke test, manifest, placeholder, doc-references, spec-consistency linters all stay green.

## v1.42.0 — 2026-05-26

**Interactive review sessions now draft the exact GitHub review package and offer to post it (B-043 / D-027).** Refines the v1.7.0 "review is out-of-band and reviewer-agnostic" pivot without re-introducing any reviewer launcher or default reviewer. Minor bump per WORKFLOW.md: behavior/spec change in a load-bearing workflow area.

### Why

The current docs required GitHub comments as the review deliverable, but they still left an interaction gap for interactive reviewers like Claude/Codex: the reviewer could summarize findings in chat, stop there, and force the user to remind it to convert those findings into the actual PR comments the rubric already required. That is wasted friction and a source of drift between "the review result" and "what lands on GitHub."

Auto-posting would be worse: review comments are still state-mutating GitHub writes and must stay previewable + gated. The right middle path is to keep review out-of-band and reviewer-agnostic, but make interactive reviewers draft the exact GitHub artifact first and then offer one explicit posting action.

### What shipped

- `templates/docs/pr_review_instructions.md` now says that when the reviewer can converse with the user before writing to GitHub, it first prepares the full GitHub review package in final postable wording, shows it in-session, and only then offers a separate posting action. The output-contract list was expanded accordingly.
- `WORKFLOW.md`, `templates/CONTRIBUTING.md`, and `templates/CLAUDE.md` now all state the same behavior in both the review prose and the byte-exact C4 `proposal-format` region: review stays out-of-band, but if Claude is the reviewer in that separate session it prepares the exact comments/review first and offers to publish them as a separate gated `[change]` action. No auto-posting.
- `docs/spec.md` keeps B-010 only as historical audit trail (superseded by new B-043), adds B-043 as the new active rule for interactive reviewer packaging, and adds D-027 as the architectural rationale. B-042's review cross-reference now points at B-043.

### What did NOT come back

- No `request-codex-review` skill
- No Makefile review target
- No default reviewer
- No launcher/dispatcher flow in Claude

## v1.41.0 — 2026-05-26

**On-branch 6-step workflow + branch-PR-merge flow + local pre-push fallback (B-042 / D-026).** Most invasive workflow-rule change since v1.23.0's verb-prefix → propose-and-confirm rewrite. Touches the loaded C4 `proposal-format` region across the doc trio + non-C4 mirrors across the kit + adds `.githooks/pre-push` for the kit and the template. Minor bump per WORKFLOW.md (rule rewrite of the most-loaded region).

### Why

The C4 `proposal-format` region had taught a **5-step "spec → bump+CHANGELOG → code → commit+push → deploy, every commit deploys"** sequence since v1.23.0. That framing contradicted the rest of the kit:

- §Branching: *"Never commit to `main`. Every change lives on a feature branch."*
- §Pull requests: user-triggered PR after `gogogo!`
- §Merge: `gh pr merge --rebase --delete-branch` on a separate merge `gogogo!`
- §Deploy timing: *"Deploy runs on every commit to `main`, i.e., immediately after the rebase-merge lands; topic-branch commits do not deploy."*

The phoenixcnc instance surfaced the contradiction in PR #6 (v0.30.0 → v0.31.3 across 4 commits + 3 rounds of codex Block/Strong/Strong findings) and resolved it with an on-branch 6-step shape + pre-push hook + non-C4 sweep. This release lifts that resolution back into the kit so consumer projects ship coherent guidance from day one. Same root cause as B-041 (negative handlers): Claude reliably applies what's in the loaded C4 region and reliably misses what's only in non-C4 prose, so the durable fix is to make the loaded region match the rest of the doc kit.

### What shipped

**C4 region (byte-exact across `WORKFLOW.md` + `templates/CONTRIBUTING.md` + `templates/CLAUDE.md`)** — the `proposal-format` region's "multi-step actions" clause now reads "the on-branch feature workflow is 6 steps: branch → spec → bump+CHANGELOG → code → commit+push (to feature branch) → open PR, all six must appear as explicit items in the proposal when starting fresh work" + new merge-`gogogo!`-is-atomic-over-3-substeps clause + direct-push-to-main-forbidden clause + GitHub Pro server-side-protection deferral clause. The positive marker shape (`✏️`/`👀`), the three invitation forms (Single suggestion / Choose one / Choose any (in order)), the null-action-forbidden rule (B-038), the conservative-`[change]`-default and bare-`N`-against-`[change]` re-prompt handlers (B-041) are unchanged. C4 linter (B-022) green.

**Non-C4 mirrors:**

- `WORKFLOW.md` — §"The 5-step atomic sequence" renamed to §"The on-branch 6-step atomic sequence" with steps renumbered 1–6 (branch / spec / bump+CHANGELOG / code / commit+push / open PR); §Branching's "Topic branches accumulate many commits" replaced by "One PR per branch, opened with the first commit"; §Pull requests intro rewritten; §Merge gains the atomic-over-3-substeps clause; §Deploy timing rewrites "every commit to main" → "bundled with merge"; §Phase frequency table rows adjusted (Branch creation, Open PR, Merge+deploy).
- `templates/CONTRIBUTING.md` — cheat-sheet rows; principles rewritten ("Topic branches accumulate" → "One PR per branch, opened with first commit"; "PR is user-triggered" → "Merge is user-triggered"); phase-frequency table; TL;DR items 3 / 5 / 6 / 8; §3 "Open the pull request" preamble; §6 renamed "Merge + deploy" with atomic clause; §"Mandatory 5-step sequence" → §"Mandatory on-branch 6-step sequence" with step renumbering; §Deploy timing.
- `templates/CLAUDE.md` — non-C4 line ("When the proposed action is a 5-step feature workflow, the atomic sequence is: spec → ... → deploy") rewritten to the on-branch 6-step + merge phase.
- `CONTRIBUTING.md` (meta top-level) — line 7 + line 11 (deploy step of the on-branch 6-step is no-op per B-005).
- `BOOTSTRAP.md` — §Branch protection on `main` rewritten to attempt classic protection first but acknowledge the GitHub Free private-repo 403 and document `git config core.hooksPath .githooks` (kit) / `make install-hooks` (consumer projects) as the local fallback; the first-bootstrap-push exemption preserved.
- `MIGRATION.md`, `PROJECT_STARTER.md`, `README.md`, `templates/docs/spec.md`, `templates/docs/karpathy-claude-rules.md`, `templates/.claude/skills/spec-block/SKILL.md`, `templates/CHANGELOG.md` — softened 5-step references; active step numbers shifted where the doc tracks them.

**New files:**

- `.githooks/pre-push` (kit root, executable) — refuses pushes whose `remote_ref` is `refs/heads/main`; bypassable via `git push --no-verify`. Activated by `git config core.hooksPath .githooks`.
- `templates/.githooks/pre-push` (executable) — identical content for consumer projects; activated by `make install-hooks`.
- `templates/Makefile` — new `install-hooks` target.

**Spec:** B-042 (frozen — the on-branch 6-step rule + branch-PR-merge flow + local pre-push fallback) and D-026 (frozen — the design rationale, Considered/Why for the five alternatives, mapping to the file changes). Historical CHANGELOG rows and historical-superseded spec blocks that reference the 5-step shape are intentionally NOT rewritten — they capture the rule that WAS in force at their version, and rewriting them would erase the audit trail. Active 5-step refs in `B-027` / `B-028` / `D-004` / `D-006` / `D-008` / `B-001` / `B-006` / `B-011` rationale fields are left intact for the same reason — those fields describe past states.

### Eat our own dog food

This release IS the first commit landed under the new on-branch 6-step flow: feature branch `feat/branch-pr-workflow-on-branch-v1.41.0` → B-042 spec update → VERSION + CHANGELOG → doc edits + new pre-push hooks → single commit ending `v1.41.0` → PR ready (not draft). Merge happens via a separate `gogogo!` atomic over `gh pr merge --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy (no-op on this meta-repo per B-005).

## v1.40.1 — 2026-05-25

**Reviewer rubric: `gh`-CLI invocation discipline added to the template (`templates/docs/pr_review_instructions.md`), generalized per B-019.** Patch bump per WORKFLOW.md (additive operational rules to an existing rubric — no behavior block, no script/linter changes).

### What shipped

New `### Invoking \`gh\` directly` subsection inserted right after the output-contract numbered list, with five operational rules adapted from the phoenixcnc project's evolution of the rubric and rewritten in vendor-neutral terms per B-019:

1. **Direct command shapes.** Prefer bare `gh api ...` / `gh pr ...` over `bash -lc`, helper scripts, pipes, redirections, command substitution — wrappers obscure the actual command, complicate retry and debugging, and may interfere with environment-specific command-approval or auditing mechanisms.
2. **Retry transient failures once.** A `gh` call failing with `error connecting to api.github.com` retries once before being treated as a persistent network/credential/environment failure.
3. **Batch related writes after a confirmed failure.** If the retry still fails, batch the remaining related writes so any required human/operator intervention happens once rather than per-command.
4. **Read-back verification of state-mutating writes.** After `gh api` review/comment posts, `gh pr create`, `gh pr merge`, edits — query GitHub and confirm the expected result is visible. Local command success ≠ landed.
5. **Verification reads are separate and direct.** Use distinct `gh pr view ...` / `gh api ...` reads — no wrappers — so the output proving the write landed is quotable on its own.

The output-contract closing sentence was narrowed to `(items 1–4)` so it no longer implicitly extends to the CLI-only subsection (was previously self-contradictory: "applies to every reviewer" sat directly above a shell-CLI-scoped subsection).

### Why subsection (not items 5–9 in the main list)

Items 1–4 of the output contract are reviewer-agnostic — they apply to a human reading the diff in the web UI, to `/ultrareview`, to any reviewer with a native PR-comment integration. The CLI invocation rules are scoped to shell-driven `gh` usage. Folding them into the same numbered list muddied the rubric's reviewer-agnostic framing the doc opens with. Scoping them under `### Invoking \`gh\` directly` with an explicit "When the reviewer is running `gh` from a shell" preamble keeps the headline output contract short and preserves universal applicability.

### Why generic (B-019)

The phoenixcnc source rules were harness-specific (Codex CLI vocabulary: *already-approved* `gh` *prefixes*, *approval prompts*, *sandbox/network restriction*, *escalate*). B-019 requires active template docs to stay vendor-neutral by default. The rules were rewritten in neutral terms — wrappers "obscure the actual command and may interfere with environment-specific command-approval or auditing mechanisms" rather than "bypass approved prefixes"; transient retry framed against any persistent failure cause rather than "sandbox/network restriction"; "escalate" replaced by "batch so any required human/operator intervention happens once". The underlying retry-once / batch-once / verify-on-GitHub principles are preserved unchanged. Surfaced during the first reviewer pass against the new rubric — the rubric exercised its own contract on its own first PR (PR #7 Block).

The `docs/pr_review_instructions.md` pointer file is unchanged (it just resolves to the template file). No spec block, no `PROJECT_STARTER.md` mirror needed (template-doc-only).

## v1.40.0 — 2026-05-20

**Kit made public + onboarding validated end-to-end; spec housekeeping (D-025).** Decision/record + doc hygiene; no behavior-rule change.

### What shipped

- **Kit repo flipped to public.** Required for the B-039/D-021 onboarding to work: the canonical bootstrap prompt and the website's "For Claude" block both fetch `raw.githubusercontent.com/denisbalon/phoenixtemplate/main/ONBOARDING_PROMPT.md`, which 404s anonymously while the repo is private. Private was an oversight for an adoption-oriented kit.
- **Onboarding validated end-to-end.** First live test of `Start a project with phoenixtemplate.com` surfaced two infra prerequisites — (1) kit must be public; (2) the apex domain must carry no dead `AAAA`/IPv6 record (an unserved IPv6 made `WebFetch` fail `ECONNREFUSED` even though IPv4 served fine). Both fixed; the full fetch → follow-to-raw-prompt → Steps 1–4 chain now works.
- **D-025 added** recording the above; the website itself ships from the separate `denisbalon/phoenixtemplate.com` repo on cPanel over FTPS (see that repo's D-001), superseding the GitHub-Pages assumption in D-021's prose.
- **B-039 Test field** updated: live-flow marked validated, names the two prerequisites.
- **Spec housekeeping:** moved two already-resolved items out of "Open project-level decisions" — the PROJECT_STARTER.md split (resolved v1.22–v1.26, B-025) and its cloned-project role (settled v1.27.1, D-012) — and checked the fully-resolved "De-personalize the template" item.

No B-block, no code/script/linter changes. All 5 linters green.

## v1.39.1 — 2026-05-20

Mirrors `PROJECT_STARTER.md` template v1.39.1. **Fixes two Codex review findings on the B-039 bootstrap flow (`ONBOARDING_PROMPT.md`).** Patch bump per WORKFLOW.md (bug fix — no new behavior).

### What shipped

`ONBOARDING_PROMPT.md` Step 3 (lines 88 + 101) changed `git init && git add . && git commit ...` → `git init -b main && uv lock && git add . && git commit ...`:

- **Block (Codex):** the flow never ran `uv lock`, but shipped CI uses `uv sync --frozen` and `BOOTSTRAP.md:85-92` makes the lockfile mandatory — a project bootstrapped exactly per this flow would fail its first push/PR. `uv lock` now runs after the `mv`/`sed` substitution so the committed lockfile reflects the renamed package.
- **Strong (Codex):** bare `git init` left the user on `master` on hosts where `init.defaultBranch` is unchanged, breaking the later `git push -u origin main` + branch protection. `git init -b main` aligns with the `BOOTSTRAP.md:45-51` invariant.

Spec: B-039 Step 3 bullet updated to match the corrected flow (`git init -b main` + `uv lock`). No code/script/manifest/linter changes. All 5 linters green; CI smoke test green.

## v1.39.0 — 2026-05-20

Mirrors `PROJECT_STARTER.md` template v1.39.0. **Negative handlers live in the loaded C4 region, not stranded in spec blocks (B-041 + D-024).** Seventh feature on `improvements-4`. Minor bump per WORKFLOW.md (new spec block + C4 region edit).

### What shipped

Consolidates three proposal-time negative handlers that existed in spec blocks but were absent from the C4 `proposal-format` region Claude loads each session — folded byte-exact into the region across WORKFLOW.md + templates/CONTRIBUTING.md + templates/CLAUDE.md (synced + B-022-enforced):

1. **Marker placement is exclusive (B-037 negative scope).** `✏️`/`👀` markers appear ONLY at the start of numbered options — never on status lines, section headers, the invitation line, single-suggestion proposals, or running prose.
2. **Conservative classification default (B-028).** When in doubt classifying an option, default to `✏️ [change]` (the gated side).
3. **Bare-`N`-against-`[change]` re-prompt (B-028 failure-mode handler).** A bare digit never executes a state change — re-prompt for `N gogogo!`. (The inverse of the bare-`gogogo!` handler, which was already a loaded region.)

### Why

Two shipped failures this session shared one root cause: the `proposal-format` region taught Claude what to *do* (positive shape) but stranded what to *refuse* (negative handlers) in unloaded spec blocks. B-040 fixed one orphan (imperatives); an audit prompted by the user ("we need to fix your rules so this does not happen") found three total — including the emoji-on-a-status-line slip that B-037's own failure-mode note had *predicted*. B-041 fixes the pattern, not just the instances, and freezes the standing invariant: any "never here / re-prompt on misuse / default conservatively" clause belongs in the loaded C4 region. No CI can validate chat-shaped proposals (they aren't tracked files); loaded-region presence IS the enforcement, so relocation is the fix.

### What stayed

- **B-037 / B-028 spec blocks** remain the canonical rationale/audit home; the handlers are now *also* in the loaded region (deliberate B-021-style redundancy). No script/manifest/linter changes. All 5 linters green.

## v1.38.0 — 2026-05-20

Mirrors `PROJECT_STARTER.md` template v1.38.0. **Gate hardening: natural-language imperatives do not discharge the gate (B-040 + D-023).** Sixth feature on `improvements-4`. Minor bump per WORKFLOW.md (new spec block + C4 region edit).

### What shipped

- **B-040 (frozen)** — a direct natural-language instruction to perform a `[change]` action ("create the PR", "commit this", "push it", "merge it", "delete X") does NOT by itself satisfy B-026's gate conditions (a)/(b); it's a request to be restated as a concrete proposal and confirmed with `gogogo!`. The token is the only authorization channel for state mutation; **confidence in the interpretation never substitutes for it** — a correct guess is indistinguishable from a lucky one until after the irreversible action.
- **C4 `gate-clause` region edit** — the clause is folded byte-exact into the canonical region across WORKFLOW.md + templates/CONTRIBUTING.md + templates/CLAUDE.md, so it's synced and B-022-enforced like the rest of the gate.
- **D-023 added** — records the Chose/Considered/Why, including that the rule already existed in weaker, orphaned form.

### Why

Shipped failure earlier this session: user said "create a PR for this branch and I will do review" (bare imperative, no `gogogo!`); Claude ran `gh pr create` directly, publishing self-authored title/body prose to GitHub without surfacing it for confirmation first. The read was correct — which is the trap. The gate is an anti-misread mechanism; treating natural language as the token reopens the channel the token was built to close. The rule had existed as a single un-enforced one-liner in templates/CLAUDE.md (outside every C4 region, absent from the other two tiers) — an orphan, which is why it didn't hold. B-040 promotes it into the enforced canonical region.

### What stayed

- **templates/CLAUDE.md line-39 one-liner** (`Imperatives without gogogo! do not authorize`) kept as session-facing reinforcement (Option A) — matches B-021's redundancy pattern for the bare-`gogogo!` and mid-execution-deviation rules. No script/manifest/linter changes. All 5 linters green.

## v1.37.0 — 2026-05-20

Mirrors `PROJECT_STARTER.md` template v1.37.0. **Project rename: `phoenixprojecttemplate` → `phoenixtemplate` (D-022), Phase A (in-repo text).** Fifth feature on `improvements-4`. Minor bump per WORKFLOW.md (notable identity change).

### What shipped

Global text rename across the 8 files that referenced the old name — 50 occurrences total (25 bare `phoenixprojecttemplate` + 25 `phoenixprojecttemplate.com`), all converted via one `sed s/phoenixprojecttemplate/phoenixtemplate/g`:

- `CHANGELOG.md` (7), `docs/spec.md` (14), `ONBOARDING_PROMPT.md` (7), `README.md` (3), `presets/PRESET_ARCHITECTURE.md` (2), `PROJECT_STARTER.md` (2), `MIGRATION.md` (1), `CONTRIBUTING.md` (1).
- Includes the `github.com/denisbalon/phoenixprojecttemplate` + `raw.githubusercontent.com/.../phoenixprojecttemplate/main/...` bootstrap-prompt URLs (now point at `…/phoenixtemplate/...`).
- Historical CHANGELOG + spec entries rewritten too (per D-022's "rewrite all" decision — consistency over audit-purity; git history + merged-PR titles preserve the old name as provenance).

### What stayed

- **`phoenixtgstat_bot`** — the original source-project name in audit trail (4 occurrences) — untouched. Different string; the rename sed didn't match it.
- **`templates/`** — uses placeholders, not the literal name; zero occurrences, untouched.
- **No code/script/linter changes** — pure text rename in docs.

### Spec

- **D-022 added** — rename decision (Chose / Considered / Why; decision-only, no B-block — follows the D-001 `code!`→`gogogo!` precedent). Documents the three-phase rollout: Phase A (this commit, in-repo text); Phase B (GitHub repo rename + git remote); Phase C (local dir + auto-memory dir rename at session boundary).

### Verified

- `grep -rc phoenixprojecttemplate` → 0 across the repo.
- `phoenixtgstat_bot` → 4 (provenance intact).
- New mentions: 25 `phoenixtemplate` + 25 `phoenixtemplate.com`.
- All 5 linters green.

### Still to do (separately authorized)

- **Phase B:** `gh repo rename phoenixtemplate` (GitHub auto-redirects old URLs) + `git remote set-url origin …/phoenixtemplate.git`. Shared-infrastructure action — needs explicit authorization.
- **Phase C:** rename `~/github/phoenixprojecttemplate/` → `~/github/phoenixtemplate/` + the auto-memory project dir, at session boundary (invalidates cwd mid-session).
- Website rollout then uses `phoenixtemplate.com` from the start (no rename needed — repo + domain not created yet).

## v1.36.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.36.0. **Fourth feature on `improvements-4` — onboarding bootstrap prompt for newbies (B-039 + D-021).** First commit of the website-rollout sequence; ships the kit-side artifact that the future `phoenixtemplate.com` landing page will direct users to. Minor bump per WORKFLOW.md (new artifact + new spec block).

### Motivation

Target audience for the kit is "Claude vibe-code developers, many young and not enough overall experience." Current first-contact surface (BOOTSTRAP.md / WORKFLOW.md / TEMPLATE_INVENTORY.md / etc.) is excellent reference material but assumes the reader knows what to look for. Newbies bounce on "read all this before you can start." Solution: a structured prompt-document Claude reads and executes, walking the user through six setup questions and scaffolding the project. Newbie → working project in ~5 minutes; the doc-set becomes reference AFTER bootstrap, not the entry point.

### What shipped

**`ONBOARDING_PROMPT.md`** at kit meta-repo root — structured four-step guide Claude follows when a user invokes the bootstrap flow:

- **Step 0 — WebFetch sanity check.** Opportunistic; non-blocking. If WebFetch is disabled, the bootstrap proceeds via paste-on-demand; Steps 1–4 are self-contained.
- **Step 1 — Greet + introduce + ask Q1.** One assistant turn: greeting + one-paragraph kit introduction + Q1 (project description) as `👀 [info]`.
- **Step 2 — Ask remaining 5 questions, one per turn.** Q2 display name → Q3 URL slug (validated) → Q4 Python package name (validated) → Q5 GitHub repo? (`Choose one:` with 3 options) → Q6 VPS deploy? (host + domain or skip).
- **Step 3 — Propose the concrete bootstrap as `✏️ [change]`.** Single proposal with the substitution map + every file (sourced from `templates/manifest.yaml`) + `git init` + first commit. After `gogogo!`: reuse `scripts/render-example.sh` substitution logic. If Q5 = create-now: `gh repo create` flow surfaced as separate follow-up `✏️ [change]`.
- **Step 4 — Hand off to normal session conduct.** Summary + suggested first-feature task + one final concrete proposal (no null-action options per B-038).

**`README.md` Quickstart section refactored** — now opens with the bootstrap path (paste-into-Claude-Code prompt + WebFetch troubleshooting), references `phoenixtemplate.com` (not yet live; will land in next step of the website-rollout sequence). Existing "Already have a project?" pointer at MIGRATION.md retained below.

**`templates/manifest.yaml`** gets the ONBOARDING_PROMPT.md entry: `tier: meta-only`, `placeholders: []`, `exported_by_starter: false`. Total: 45 entries (was 44).

### Spec

- **B-039 added** (frozen) — four-step structure, Q1–Q6 question shape, WebFetch fallback at Step 0, substitution-logic-reuse from render-example.sh, manifest-driven file list, test recipe.
- **D-021 added** — Considered/Why covering: mechanism (WebFetch+landing-page hybrid chosen over raw-URL / curl-pipe-bash / MCP-server alternatives); website-repo location (separate `denisbalon/phoenixtemplate.com` chosen over kit-`web/` subdirectory — strict kit governance is overkill for a static page); ONBOARDING_PROMPT.md export status (`meta-only`/`exported_by_starter: false` chosen over `common`/exported — file is bootstrap-time-only, exporting would litter every new project's root with a "what's this?" artifact); question count (6 chosen over 3 / 10+); WebFetch fallback shape (opportunistic non-blocking chosen over hard-blocking-on-enablement). Failure-mode analysis: newbie WebFetch confusion, mid-flow abandonment, substitution-map sync with render-example.sh, website downtime, branch-vs-main URL pinning, manifest drift (self-healing — Step 3 reads manifest as source-of-truth).

### Wiring

- **`scripts/export-starter.sh` `ROOT_DOCS`** — NOT touched. ONBOARDING_PROMPT.md is bootstrap-time-only; doesn't ship in archive.
- **`scripts/check-doc-references.sh` `VIRTUAL_TEMPLATES_FILES`** — NOT touched. No links from `templates/*` reference ONBOARDING_PROMPT.md (only kit root README.md does; root README isn't bundled in the templates archive).
- **`templates/manifest.yaml`** — one new entry as described above.

### Kit cleanliness

Per the user's explicit caution ("be sure that current template repo does not have signs of website etc."): this commit adds **zero website source code** to the kit. No HTML, no CSS, no `web/` directory, no landing-page assets. Only mention of `phoenixtemplate.com` is as a URL pointer in README + ONBOARDING_PROMPT + D-021 prose — references to an external resource, not embedded site. The actual website lives in the separate repo `denisbalon/phoenixtemplate.com` (next commit / next step of rollout).

### What didn't change

- No C4 region edits (ONBOARDING_PROMPT.md is not gate-related; it's a bootstrap procedure, not a workflow rule).
- No `WORKFLOW.md` / `templates/CONTRIBUTING.md` / `templates/CLAUDE.md` edits — these are post-bootstrap docs; bootstrap procedure lives in its own file.
- No script changes; no linter changes beyond the new manifest entry.
- No edits to other docs (BOOTSTRAP.md / MIGRATION.md / etc.) — they remain reference material for post-bootstrap reading.

### Verified

- All 5 linters green (C4 + C2 doc-ref + C3 placeholders + C5 spec-consistency + manifest).
- `templates/manifest.yaml` now 45 entries; no orphans, no stale paths, placeholders match content.
- `ONBOARDING_PROMPT.md` internal links resolve (`templates/CLAUDE.md`, `templates/manifest.yaml`, `scripts/render-example.sh`, `docs/spec.md`).
- `README.md` Quickstart references `phoenixtemplate.com` (not yet live; intentional — site comes in the next step).

### Next

- **User-side actions for website rollout:** `gh repo create denisbalon/phoenixtemplate.com --public` + clone to sibling directory `~/github/phoenixtemplate.com/` + I drop the 5 site files (index.html / style.css / CNAME / README.md / LICENSE) via Edit/Write + commit + push + enable Pages + buy domain + DNS config.
- **PR open + merge for `improvements-4`** after website rollout completes (bundles B-036 + B-037 + B-038 + B-039 into one PR).

## v1.35.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.35.0. **Third feature on `improvements-4` — forbid null-action options in proposals (B-038 + D-020).** Gate-rule refinement removing the silly-and-redundant "stop here / wait / pick up later / wrap up / do nothing" trailing options from numbered proposal lists. Baked into the C4 `proposal-format` region across the trio. Minor bump per WORKFLOW.md (notable behavior change to gate; new spec block).

### Motivating observation

Across the session ending v1.34.0, many of my proposals included a trailing "stop here" / "pick up later" / "leave it open" / "wrap for now" option. User flagged: *"lets not offer any kind of wait or pickup later. lets update that rules set, its silly and redundant."* Correct read — the option adds zero choice (the user already has the implicit option to not respond, close the terminal, or steer in a different direction). Making "do nothing" a numbered choice doubles the action surface for no benefit, trains the user to ignore a third of every list, and dilutes the corrective swing back to clear authorization scope that B-028 was designed to restore.

### What shipped

New sentence inserted into the C4 `proposal-format` region's existing "Concrete means specific files..." paragraph:

> "...not 'commit the changes.' **Every option must represent a real action** — code change, information lookup, navigation, or continued discussion. Null-action options ('stop here,' 'wait,' 'pick up later,' 'wrap up,' 'do nothing') are forbidden; the user can simply not respond. Null options dilute the gate signal and add visual clutter without surfacing real choice. An option to continue discussion or surface more information IS a real action and stays. For multi-step actions..."

### Carve-out

Continue-discussion / surface-more-information options ARE real `[info]`-class actions and stay. The distinction is: a real action moves the conversation forward concretely; a null action just terminates without progressing. "Discuss the blast-radius question more — give me a recent example" is real (continues discussion productively); "stop here for now" is null (terminates without producing anything).

### Files touched

- **WORKFLOW.md + templates/CONTRIBUTING.md + templates/CLAUDE.md** — C4 `proposal-format` region, byte-exact across the trio; B-022 linter green.
- **`docs/spec.md`** — B-038 added (frozen); D-020 added.

### Spec

- **B-038 added** (frozen) — forbidden-phrasings list (non-exhaustive; the test is intent, not literal-match); carve-out for discussion-continuation / info-surfacing; refines B-027 (proposal-when-path-to-surface) + B-028 (per-option classification); test recipe.
- **D-020 added** — Considered/Why covering: forbid-entirely (chosen) over allow-but-discourage-in-prose (wouldn't fire reliably) + add-`[pass]`-or-`[skip]`-third-type (contradicts D-019 stay-binary); kit-scope (matches B-036 / B-037 precedent); non-exhaustive list (intent-test catches bypass-by-rewording). Failure-mode analysis: over-restriction on legitimate no-op situations (mitigation: B-027 permits messages without trailing proposals when no path fits naturally — the rule forbids the null OPTION, not the null SITUATION); carve-out wording confusion; rule applies to agent not user; no linter coverage (deferred per D-014 bar).

### What didn't change

- B-028's binary `[change]` / `[info]` classification — explicitly preserved over the rejected sub-tier option.
- Any other rule, marker, or behavior beyond the prohibition on null-action options.
- No script changes; no linter changes; no manifest changes.

### Verified

- All 5 linters green (C4 + C2 doc-ref + C3 placeholders + C5 spec-consistency + manifest).
- C4 `proposal-format` region byte-exact across all 3 trio files.
- Smoke test pre-flight (B-031 §0b) C4-content check still green.

### Effective immediately

Starting from the proposal that ends this changelog entry's corresponding assistant message, no null-action options appear in numbered lists.

## v1.34.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.34.0. **Second feature on `improvements-4` — emoji-prefixed `[change]` / `[info]` proposal markers (B-037 + D-019).** Visual marker refinement to B-028's per-option classification; baked into the C4 `proposal-format` region across the trio. Minor bump per WORKFLOW.md (notable UX change to gate; new spec block).

### What shipped

The proposal-format markers now carry an emoji prefix:

- **`✏️ [change]`** — pencil emoji (edit / modify) for state-mutating options.
- **`👀 [info]`** — eyes emoji (look / read) for read-only options.

The emojis are visual markers only — semantic contract from B-028 is unchanged. Authorization rules, gate scope, and multi-select syntax all the same: `✏️ [change]` still requires `gogogo!`; `👀 [info]` still takes bare `N`. The literal `[change]` / `[info]` text remains the formal classification token; the emoji is just a visual prefix.

### Scope of the emoji prefix

- **Applied** at the start of each numbered option in a `Choose one:` or `Choose any (in order):` list.
- **Applied** at the marker definitions in the C4 `proposal-format` region (the lines documenting what each marker means).
- **Not applied** in running prose that references the type (e.g. "Multi-select against `[change]` options" stays bare).
- **Not applied** to `Single suggestion` proposals (no numbered options to mark).
- **Not applied** to section headers, status indicators, or anywhere else.

Visual weight stays where it matters — the per-option markers.

### Files touched

- **WORKFLOW.md, templates/CONTRIBUTING.md, templates/CLAUDE.md** — C4 `proposal-format` region: marker definition line + the two bullet items. Byte-exact across all three trio files; B-022 linter verified green.
- **`docs/spec.md`** — B-037 added (frozen); D-019 added.

### Spec

- **B-037 added** (frozen) — emoji-prefix rule, scope, in-spec-vs-presentation-layer choice (in-spec chosen), pair (✏️/👀 chosen), explicit not-applied list, test recipe.
- **D-019 added** — Considered / Why covering scope (kit-level chosen over session-only + personal-global), placement (in-spec chosen over presentation-layer), pair (#3 ✏️/👀 chosen over pairs #1 🔧/📖, #2 ⚙️/ℹ️, #4 🛠️/🔍 — comparison on terminal-rendering reliability, semantic clarity, visual humility), vocabulary expansion (stay binary chosen over adding `[risky]` or `[push]` sub-tiers — preserves B-028's deliberate corrective swing back to clear authorization scope). Failure-mode analysis on terminal rendering inconsistency, emoji-fatigue, AI-parsing impact, binary-vocabulary lock-in.

### Why kit-scope (b)

Matches B-036 precedent (this branch's prior commit, v1.33.0). Visual benefit applies in every session of every project adopting the kit, not just the user's own sessions.

### Why in-spec (vs. presentation-layer)

C4 linter (B-022) is byte-exact; running it after the emoji edit verifies the trio stays in sync without separate render-rule plumbing. Presentation-layer would have doubled the contract surface (specification + render-rule both needing to stay synced) for no benefit.

### Why pair #3 (✏️ + 👀)

User picked it directly from the four candidates. Pencil and eyes are action verbs that match the semantic intent (editing vs. looking) without requiring users to learn an arbitrary glyph mapping. Renders reliably across major terminals.

### Why stay binary (vs. adding `[risky]` / `[push]`)

B-028's binary classification was a deliberate corrective swing back to clear authorization scope after the v1.24.0 always-`gogogo!` pattern had diluted the gate signal. Expanding to 3+ tiers reintroduces dilution risk. Blast-radius judgment lives in the proposal prose (per system-prompt "executing actions with care" guidance); the marker's job is gate scope, not risk tier. If real adoption surfaces consistent miscalibrations, a sub-tier is the natural next refinement — earned by demonstrated need, not preemptively shipped.

### What didn't change

- B-028's semantic contract — `[change]` / `[info]` classification rules + authorization scope unchanged.
- The four C4 regions themselves (gate-clause / proposal-format / bare-gogogo / env-metadata-contract) — same four, content refined in one of them.
- No script changes; no manifest changes; no linter changes.
- All other C4-region content unchanged — only the marker definition line + the two bullet items in `proposal-format` were touched.

### Verified

- C4 linter (B-022) green — proposal-format region byte-exact across all 3 trio files.
- C2 doc-ref linter green — 87 link targets resolved.
- C3 placeholder linter green — no canonical placeholders in plain prose.
- C5 spec-consistency linter green — no forbidden phrases triggered (emoji prefix doesn't match any pattern).
- Manifest linter green — 44 entries.
- Smoke test pre-flight (B-031 §0b) C4-content check still green — region content well above 100 non-blank-char threshold.

## v1.33.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.33.0. **First feature on `improvements-4` branch — web-search-before-iterate rule for external surfaces (B-036 + D-018).** Standing-rule addition extending Karpathy Pitfall #1 with the explicit `WebSearch`-first tactic for APIs / SDKs / 3rd-party services / library versions. Minor bump per WORKFLOW.md (notable behavior change to standing rules).

### Motivating incident

Real bug on one of the user's other projects, fought code-side for **half a day**, turned out to be a known upstream issue that everyone works around. A `WebSearch` of the symptom early in that session would have surfaced the workaround in seconds. The Karpathy Pitfall #1 ("verify load-bearing facts before depending on them") covered this in spirit but didn't name `WebSearch` as the concrete tactic; in practice the agent reached for "let me try a different code change" instead of "let me check what the docs/community actually say." B-036 closes that gap.

### What shipped

**`templates/CLAUDE.md` Pitfall #1 extension** — the session-facing summary now reads:

> "**Think before coding.** State assumptions explicitly; surface alternatives when ambiguous; verify load-bearing facts (file, signature, schema) before depending on them. **For external surfaces specifically** (APIs, SDKs, 3rd-party services, library versions): propose a `WebSearch` *first* — before writing integration code against an unfamiliar surface, before attempting a code-side fix for any external error/exception, after 2 failed iterations of the same external-behavior fix (the N=2 trip-wire), and any time you notice you're guessing about external behavior. "Maybe one more code change" past N=2 is forbidden. Half a day fighting a "bug" that turns out to be a known upstream issue with a community workaround is the canonical failure mode this prevents (B-036)."

**`templates/docs/karpathy-claude-rules.md` §1** — new `### Web-search before iterate on external surfaces (B-036)` subsection with full rationale (training-cutoff drift; the iterate-then-search trap), the four triggers enumerated with examples, the `[info]`-class classification of `WebSearch` proposals per B-028 (bare `N` proceeds, no `gogogo!` — one keystroke between "we should check this" and "the answer is on screen"), the motivating incident, and the in-training-data caveat (rule applies even when the code looks familiar — library minor versions ship breaking changes routinely).

### Four triggers

| # | Trigger | Action |
|---|---|---|
| 1 | New external surface (unfamiliar API/SDK/service/library) | `WebSearch` before writing integration code |
| 2 | External error / exception | `WebSearch` of the exact error string before attempting any code-side fix |
| 3 | N=2 failed iterations of the same external-behavior fix | STOP iterating; `WebSearch` for the specific symptom |
| 4 | Self-noticed guessing about external behavior | STOP and `WebSearch` |

### Scope decision

Not a C4 region — Karpathy standing rules are not gate-related per B-021's three-tier model. The C4-anchored regions (gate-clause / proposal-format / bare-gogogo / env-metadata-contract) stay limited to gate semantics; standing coding rules live in `templates/CLAUDE.md` + the dedicated reference doc at `templates/docs/karpathy-claude-rules.md` (no duplication to WORKFLOW.md or templates/CONTRIBUTING.md needed).

### Spec

- **B-036 added** (frozen) — four triggers; `[info]`-class gate classification per B-028; in-training-data applicability caveat; scope explicitly named (external surfaces only, not internal reasoning); test recipe.
- **D-018 added** — Considered / Why / Failure-mode analysis covering placement (Karpathy-extension chosen over new-5th-rule + Coding-Conventions-entry), trigger shape (all-four chosen over any single trigger), N=2 threshold (chosen over N=1 + N=3+), gate classification (`[info]` chosen over `[change]`). Failure modes analyzed: offer-fatigue (mitigation: triggers deliberately narrow); search results wrong/stale (not the rule's job; agent + user assess downstream); no linter coverage possible (agent-behavior runtime rule; structural prevention deferred to follow-up if rule gets ignored in practice); rule expansion creep (mitigation: scope strictly to external surfaces).

### What didn't change

- No C4 region edits — Karpathy section is outside the four anchored regions; C4 linter remains green.
- No `WORKFLOW.md` or `templates/CONTRIBUTING.md` edits — those tiers don't carry Karpathy rules per B-021.
- No linter changes — agent-behavior rule has no static-analysis surface. Structural prevention (a "code-side fix to external-error symptom without preceding `WebSearch` in the same session" linter) is flagged as a possible follow-up if the rule gets ignored in practice; not built in this commit.
- No script changes; no manifest changes (templates/CLAUDE.md and karpathy-claude-rules.md are already manifest entries).

### Verified

- All 5 linters green (C4 + C2 doc-ref + C3 placeholders + C5 spec-consistency + manifest).
- `grep -nE "WebSearch.*first|search-then-iterate|N=2 trip-wire" templates/CLAUDE.md templates/docs/karpathy-claude-rules.md docs/spec.md` shows the rule landed in all three files.
- B-036 + D-018 inserted in `docs/spec.md` in their correct slots (B-036 right after B-035; D-018 right after D-017).

### Next

First commit on `improvements-4` complete. Future commits on this branch will be sequenced as `gogogo!`-authorized proposals.

## v1.32.5 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.32.5. **Rewrite `codex improvement plan.md` as closed-status archive doc.** Post-merge follow-up: now that PR #3 closed the entire Codex improvement plan (Phases 1-5 resolved across v1.9.0 → v1.32.4), the plan document itself was rewritten from a live "active priorities + phases + acceptance criteria" doc into a compact "Status: Closed" archive that preserves the audit trail of what shipped + names the source-of-truth docs to consult for future work. Patch bump per WORKFLOW.md (typical doc rewrite).

### What it was

Pre-rewrite, `codex improvement plan.md` was still shaped as a live plan with Phase 1-5 sections, per-§ Work + Acceptance bullets, and resolution paragraphs appended below each item. The doc had been edited additively across this session's commits (commit 3 of the v1.31.x trio bundled an earlier rewrite from the user's working tree; subsequent commits added per-§ resolution notes inside the Phase 5 section + a "Plan status: closed" appendix below Recommendations). That additive style made the doc readable but ~500+ lines and structurally pre-closure.

### The rewrite

Doc restructured to a compact closed-status archive (~108 lines, was ~290):

- **`## Status`** — plain "Closed on 2026-05-19" header with a one-paragraph summary pointing at D-017.
- **`## What Was Delivered`** — 8 numbered outcomes describing what the plan actually shipped across all 5 phases. Replaces the original Phase 1-5 detailed sections.
- **`## Remaining Work`** — 5 numbered items naming the future roadmap that's *outside* the closed plan's scope: implement the layered preset structure (B-030); add a second preset; revisit bootstrap modes only after layered presets are real; revisit `new-project.sh` only if adoption friction surfaces; handle new drift case-by-case in `docs/spec.md`. Each item has Current-state / Still-to-build (or Still-to-decide) / Why-this-matters fields.
- **`## Recommended Next Focus`** — three-step sequencing recommendation: layered structure first, then a second preset, then re-evaluate bootstrap modes + helper tooling against that real structure.
- **`## Source Of Truth`** — explicit pointer at the three authoritative docs to consult instead of this closed plan: `docs/spec.md`, `presets/PRESET_ARCHITECTURE.md`, `CHANGELOG.md`.

### Why this matters

Keeping the closed plan readable in archive form (rather than as a sprawling document with resolution markers scattered through original-plan text) makes it easier for future contributors to see the lifecycle at a glance: what got done, what's *intentionally* still open, where to look for current authoritative state. The pre-rewrite shape conflated "what was originally planned" with "what's still active" — confusing for new readers; the closed-status archive separates them cleanly.

### What didn't change

- No spec changes — the closed-status records what already shipped; the rule changes themselves (B-NNN / D-NNN entries) live in `docs/spec.md` unchanged.
- No code changes; no linter changes; no template changes.
- No new spec block — the rewrite is editorial, not behavioral.
- No changes to any other doc — `docs/spec.md` D-017 and the per-phase changelog entries already record the closures.

### Verified

- All 5 linters green (codex improvement plan.md is excluded from `scripts/check-placeholders.sh` per its existing exclusion; not in any active-doc / C4 / manifest scope so the other linters don't scan it either, but the doc-references linter does check its Markdown links — all internal links resolve).
- `docs/spec.md` Source-Of-Truth references point at existing files.

## v1.32.4 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.32.4. **Fix Strong finding from Codex review of PR #3** — `TEMPLATE_INVENTORY.md:71` carried pre-split language describing `templates/CONTRIBUTING.md` as a "verbatim copy of `PROJECT_STARTER.md` §2 with project specifics filled in," which has been stale since v1.25.0 (`WORKFLOW.md` became canonical for the workflow) and v1.27.1 (D-012 settled `PROJECT_STARTER.md` as a permanent thin index). Reviewer flagged this as Strong on commit `06c34ea` (B-032, v1.31.0) because the newly-blessed human-readable companion to `templates/manifest.yaml` carried an inconsistent ownership claim — exactly the kind of finding B-032's tier classification was meant to prevent going forward. Commit 2 of 2 of the review-fix sequence. Patch bump per WORKFLOW.md (typical doc fix, no spec change).

### What it was

`TEMPLATE_INVENTORY.md:71` row for `templates/CONTRIBUTING.md`:

> | `templates/CONTRIBUTING.md` | Process rules — **verbatim copy of `PROJECT_STARTER.md` §2** with project specifics filled in | `<PROJECT_NAME>`, version-marker list |

Pre-v1.25.0 the workflow rules lived in `PROJECT_STARTER.md` §2 and `templates/CONTRIBUTING.md` was indeed a verbatim copy with project specifics filled in. The v1.25.0 extract (`WORKFLOW.md`) made `WORKFLOW.md` the canonical workflow doc; v1.27.1 (D-012) settled `PROJECT_STARTER.md` as a permanent thin entry-point index. B-021's three-tier model (v1.18.0) defined the relationship: WORKFLOW.md is canonical for the workflow; templates/CONTRIBUTING.md is the per-project operational tier; templates/CLAUDE.md is the session-facing AI tier. The four C4-anchored regions (gate-clause, proposal-format, bare-gogogo, env-metadata-contract) appear byte-exact in all three tiers as deliberate AI-safety redundancy; the C4 linter (B-022) enforces the byte-exactness.

The TEMPLATE_INVENTORY.md row never got updated in that sequence of changes — it's been carrying pre-split language across v1.18.0 / v1.25.0 / v1.27.1 / v1.31.0 (when the manifest committed it as the human-readable companion).

### The fix

Row rewritten to:

> | `templates/CONTRIBUTING.md` | Per-project operational process doc — carries the four C4-anchored rule statements (`gate-clause`, `proposal-format`, `bare-gogogo`, `env-metadata-contract`) as deliberate AI-safety redundancy per B-021's three-tier model. Canonical source for the workflow is [`WORKFLOW.md`](WORKFLOW.md) since v1.25.0; this per-project tier holds the same rule text byte-exact for per-project enforcement (the C4 linter — B-022 — keeps the three tiers in sync mechanically). | `<PROJECT_NAME>`, version-marker list |

Changes:
- Dropped "verbatim copy of `PROJECT_STARTER.md` §2 with project specifics filled in" (pre-split language).
- Added explicit tier role: "Per-project operational process doc."
- Named the four C4-anchored regions explicitly.
- Pointed at WORKFLOW.md as the canonical source (with the "since v1.25.0" temporal marker for audit-trail clarity).
- Referenced B-021 (three-tier model) and B-022 (C4 linter) so readers can navigate to the binding rules.
- Used "byte-exact for per-project enforcement" to make the deliberate-redundancy framing explicit.

### What didn't change

- No changes to `templates/CONTRIBUTING.md` itself — the file is fine; only the inventory's description of it was stale.
- No changes to `templates/manifest.yaml` — the machine-readable companion already has `templates/CONTRIBUTING.md` tier-classified as `common` (correct per B-030 layer model).
- No spec changes — the rule (B-021) and the file's role were already correct; this commit fixes documentation about them.
- No new spec block, no new linter invariant, no behavioral change.

### Verified

- `grep -nE "verbatim copy" TEMPLATE_INVENTORY.md` returns nothing — pre-split phrase fully removed.
- Spec-consistency linter (Invariant B) still green — the new text positively asserts `WORKFLOW.md is canonical for the workflow`, not the forbidden form `PROJECT_STARTER.md is canonical for...`. (Active-doc scope doesn't include TEMPLATE_INVENTORY.md anyway, so the invariant doesn't scan it — but the new wording is conservative either way.)
- C4 link target resolves: `WORKFLOW.md` is in `VIRTUAL_TEMPLATES_FILES` of `scripts/check-doc-references.sh`, so the in-table link resolves both in the meta-repo and in the exported archive layout.
- All 5 linters green.

### Codex review on PR #3 closure

This commit closes both findings from the Codex review:
- **Block** (commit `1653ad6`) — fixed in v1.32.3.
- **Strong** (commit `06c34ea`) — fixed in this commit.

After push, both review findings will appear addressed. The PR is ready for re-review or merge.

## v1.32.3 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.32.3. **Fix Block finding from Codex review of PR #3** — `templates/CLAUDE.md:13` carried an unconditional "Every assistant message ends with a concrete proposal" sentence that contradicted the qualified C4-anchored form 5 lines below it (and the canonical form in `WORKFLOW.md` + `templates/CONTRIBUTING.md`). Reviewer flagged this as a Block on commit `1653ad6` (B-028, v1.28.0). Patch bump per WORKFLOW.md (typical doc fix, no spec change).

### What it was

Line 13 of `templates/CLAUDE.md` — supplementary prose between the gate-clause C4 region (above) and the proposal-format C4 region (below):

> "**Every assistant message ends with a concrete proposal** — never leave the user without something to `gogogo!`; clarification turns end with "continue with [next queued item] or describe a different direction.""

This unconditional form was pre-v1.28.0 language. B-028 (v1.28.0) refined B-027's always-propose rule to "propose *when there's a path to surface*" — pure discussion turns where no list-of-paths fits naturally MAY end without a trailing proposal. The C4 region at line 18 correctly reflects the refinement; line 13's prose summary did not get the corresponding update.

Result: the session-facing AI doc (auto-loaded every Claude Code session) was internally contradictory. The C4 linter's byte-exact check on the proposal-format region (lines 18-onwards) passes — the region itself is correct across all three trio files. The unconditional line above the region is outside any C4 anchor, so the linter doesn't see it. The spec-consistency linter's invariants (Invariants A/B/C in B-029) don't currently include a pattern for "unconditional proposal-end claim" — added to the considered-but-not-shipped patterns list (D-014 bar: "we've shipped this exact bug already" was just met for the first time by this Codex review finding; a fourth invariant pattern is now justified, but deferred to its own commit so this fix stays surgical).

### The fix

Line 13 rewritten to:

> "**Most assistant messages end with a concrete proposal** *when there's an action or navigation path to surface* — see the proposal-format C4 region just below for the full contract; pure discussion / clarification turns where no list-of-paths fits naturally can end without a trailing proposal."

Changes:
- `**Every assistant message**` → `**Most assistant messages**` (matches the relaxed semantic).
- Added `*when there's an action or navigation path to surface*` qualifier (mirrors the C4 region's italicized phrase exactly).
- Replaced the "clarification turns end with..." prescription (which was prescribing a specific phrasing for clarification turns — not actually a B-028 rule) with the C4-region-accurate "pure discussion / clarification turns ... can end without a trailing proposal" permission.
- Added pointer "see the proposal-format C4 region just below for the full contract" so the prose summary explicitly defers to the canonical anchored region.

### What didn't change

- No C4 region edits — the proposal-format region in all three trio files (WORKFLOW.md + templates/CONTRIBUTING.md + templates/CLAUDE.md) is unchanged; C4 linter remains green.
- No spec changes — B-027/B-028 are the canonical rule; this commit aligns prose to the existing spec, doesn't change it.
- No new spec block — the fix is editorial, not behavioral.
- No changes to `WORKFLOW.md` or `templates/CONTRIBUTING.md` — both already carry only the qualified form (verified via `grep -n "ends with a concrete proposal"` — only `templates/CLAUDE.md:13` had the unconditional form).
- No new linter invariant — deferred (D-014 bar met for the first time; adding the invariant is its own future commit if the user wants the structural prevention).

### Verified

- All 5 linters green.
- Post-fix `grep -n "Every assistant message ends with"` returns nothing — unconditional form fully removed.
- `grep -n "Most assistant messages end with"` returns the single new line in templates/CLAUDE.md.
- C4 region byte-exact match preserved across the trio.

### Next

Commit 2 of 2 (review-fix sequence): TEMPLATE_INVENTORY.md row update for `templates/CONTRIBUTING.md` (Strong finding from same review), v1.32.4.

## v1.32.2 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.32.2. **Phase 5.3 of Codex improvement plan — defer `scripts/new-project.sh` (D-017). Closes the Codex improvement plan in full.** Commit 3 of 3 of the Phase-5 trio. Docs-only change; no infrastructure or behavior change. Patch bump per WORKFLOW.md.

### What shipped

D-017 in `docs/spec.md` Decision log records that the candidate `scripts/new-project.sh <slug> <package>` one-shot bootstrap helper named in Phase 5.3 is **deferred**. Manual bootstrap path documented in `BOOTSTRAP.md` is sufficient given adjacent work that shipped this trio.

**Reasoning summary** (full Chose / Considered / Why / Failure-mode analysis in D-017):

- Friction reduced by `scripts/render-example.sh` (B-035, v1.32.1) which shows consumers substituted output in one command.
- Selective-import use cases covered by `MIGRATION.md` (B-034, v1.32.0) without needing a bootstrap helper at all.
- `templates/manifest.yaml` (B-032, v1.31.0) gives consumers a machine-readable per-file placeholder set if they want to script their own substitution.
- Remaining friction (typing `mv` + `sed` once per new project) is small vs. the cost of building / testing / maintaining a helper covering the hard parts — `gh repo create` + branch-protection + merge-settings via `gh api`. Those are largely irreversible side effects sensitive to `gh` auth context, GitHub org permissions, and per-team repo-settings opinions.
- Four options considered: (a) defer chosen; (b) thin substitution-only helper deferred-but-not-rejected as cheapest revisit path; (c) full helper rejected on `gh`-side fragility; (d) gated-by-flag rejected on principle (gating the hard part doesn't reduce maintenance cost).
- Trigger for revisit: adoption friction observable in the wild — option (b) is the cheapest first step at that point.

### Codex improvement plan closes

| Phase | Status | Resolution |
|---|---|---|
| Phase 1 — fix active doc regressions | done | v1.26.x |
| Phase 2 — tighten documentation architecture | done | v1.18.0 / v1.27.1 / v1.29.2 |
| Phase 3 — extend drift-detection automation | done | v1.27.0 / v1.29.x / v1.29.3 |
| Phase 4 — formalize inventory + preset boundaries | done | v1.30.0 / v1.31.x (incl. D-016 for §4.4) |
| Phase 5 — improve adoption UX | done | v1.32.0 / v1.32.1 / v1.32.2 (incl. D-017 for §5.3) |

All five phases resolved. Future roadmap work — actual `_common/` + `presets/python-uv/` file move (gated by B-030); second language preset; new failure modes that emerge in real-world adoption — is outside the Codex plan's scope and tracked separately in `docs/spec.md` "Open project-level decisions."

### Docs

- **`codex improvement plan.md`** — Phase 5 header gains a "Resolved" line; Phase 5 §1/§2/§3 each gain a per-§ resolution paragraph; new "Plan status: closed" appendix below Recommendations summarizing all five phases.

### What didn't change

- No spec block — D-017 is a Decision-log entry, no new B-NNN.
- No script changes; no template changes; no linter changes.
- No changes to existing C4 regions, gate semantics, manifest contents, MIGRATION.md/render-example.sh from this trio's prior commits, or any consumer-facing behavior.

### Verified

- All 5 linters green (C4 + C2 doc-ref + C3 placeholders + C5 spec-consistency + manifest).
- D-017 inserted between D-016 and "Open project-level decisions" section in `docs/spec.md`.
- `codex improvement plan.md` Phase 5 §3 records the deferral; "Plan status: closed" table at the bottom enumerates all five phases.

## v1.32.1 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.32.1. **Phase 5.2 of Codex improvement plan — on-demand example rendering (B-035).** Commit 2 of 3 closing Codex Phase 5. Patch bump per WORKFLOW.md (new convenience script + narrow spec block; no behavioral surface change).

### What shipped

New `scripts/render-example.sh` (~80 lines, meta-only — not exported by `scripts/export-starter.sh`) produces a deterministic, fully-substituted instantiation of the kit for inspection. Output: `OUT_DIR` (default `~/Downloads/phoenixproject-example/`; wiped + recreated on every run).

**Canonical substitution map** covers every B-024 canonical placeholder:

| Placeholder | Value |
|---|---|
| `<PROJECT_NAME>` | `ExampleProject` |
| `<PROJECT_SLUG>` | `example-project` |
| `<PROJECT_DESCRIPTION>` | `An example project rendered from the kit.` |
| `<package_name>` | `exampleproj` |
| `<PACKAGE_NAME>` | `EXAMPLEPROJ` |
| `<GITHUB_USER>` | `example-org` |
| `<HOST>` | `example.host` |
| `<DOMAIN>` | `example.com` |
| `<COPYRIGHT_HOLDER>` | `Example Org` |
| `<YEAR>` | `$(date +%Y)` |

**Substitution-logic invariant:** matches `scripts/smoke-test.sh` phase 3 byte-for-byte — same canonical pattern (one `mv` for `src/<package_name>` rename; one `sed` across `*.py` / `*.toml` / `Makefile` / `*.yml` / `*.yaml` / `*.sh` / `*.example`). If the smoke-test substitution logic changes, this script changes in the same commit. The smoke test is the executable-and-tested reference; `render-example.sh` is the inspectable-by-humans companion. Extended scope for the canonical-map application: `*.md` + `LICENSE` (smoke-test doesn't apply non-`<package_name>` substitutions because they don't affect tooling correctness; this script applies them all because the purpose is humans-reading-output).

### Shape decision: script-only, no committed example-project/

The Codex Phase 5.2 acceptance is "consumers can compare template form to instantiated form concretely." Two shapes satisfy it: (a) static committed `example-project/` directory + CI drift check; (b) on-demand render script. Picked (b): script + README + MIGRATION pointers. Maintenance cost dramatically lower (no 30-file duplication, no drift surface); same comparison affordance. If (a) becomes wanted later for GitHub-browsable-without-checkout, the renderer becomes the CI re-render source — extension is straightforward.

### Wiring

- **`templates/manifest.yaml`** — new entry: `scripts/render-example.sh`, `tier: meta-only`, `placeholders: []`, `exported_by_starter: false`. Total: 44 entries (was 43).
- **`README.md`** — new paragraph at the end of Quickstart: "Want to see what a rendered project looks like first? Run `./scripts/render-example.sh`..."
- **`MIGRATION.md`** — new paragraph above the When-to-use section: same surface, framed for selective-import audience.

### Spec

- **B-035 added** (frozen) — canonical substitution map (table) + substitution-logic invariant (matches smoke-test phase 3 byte-for-byte) + shape rationale (script-only vs static-committed) + test recipe.

### What didn't change

- No changes to `scripts/smoke-test.sh` — substitution logic already correct; render-example matches it.
- No changes to `templates/` content (all substitutions are runtime; template files retain `<...>` placeholders).
- No changes to existing C4 regions, gate semantics, manifest schema, or any consumer-facing tooling behavior.
- No new linter — render-example correctness is verified by spec.

### Verified

- Clean run: `OUT_DIR=/tmp/rx ./scripts/render-example.sh` exits 0; 29 files rendered.
- Post-render grep: no canonical placeholders remain (`<package_name>` / `<PACKAGE_NAME>` / `<PROJECT_NAME>` / `<PROJECT_SLUG>` / `<GITHUB_USER>` / `<HOST>` / `<DOMAIN>` / `<COPYRIGHT_HOLDER>` / `<YEAR>` / `<PROJECT_DESCRIPTION>` all substituted in their bare form).
- Instructional meta-syntax preserved: `<PROJECT_DESCRIPTION — one or two sentences.>` in `templates/README.md` correctly untouched (not in canonical set).
- `templates/src/<package_name>/` renders as `src/exampleproj/`.
- All 5 linters green; manifest count: 44.

### Next

Commit 3 of 3: D-017 defer `scripts/new-project.sh` + close Codex plan (v1.32.2).

## v1.32.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.32.0. **Phase 5.1 of Codex improvement plan — migration guide (B-034).** Commit 1 of 3 closing Codex Phase 5 (the final phase). Minor bump per WORKFLOW.md (new root-exported artifact + new spec block).

### What shipped

New `MIGRATION.md` at meta-repo root (~280 lines) — the canonical guide for adopting the kit selectively or incrementally into an existing project, as opposed to greenfield bootstrap which `BOOTSTRAP.md` already covers.

**Six sections:**

- **When to use the full kit vs. import selected parts** — decision table mapping situation to path.
- **Importing just the process layer** — `gogogo!` gate + 5-step workflow + C4-anchored trio + standing rules. Files: `CONTRIBUTING.md` + `CLAUDE.md` + `.claude/settings.json` + `.claude/skills/spec-block/`. Includes merge-with-existing guidance for projects that already have their own `CONTRIBUTING.md`/`CLAUDE.md`.
- **Importing just docs** — PR review rubric + Karpathy standing rules + spec-block format. Reviewer-agnostic per B-010 — works with any reviewer (Codex CLI, `/ultrareview`, manual, any LLM).
- **Importing just env-bootstrap** — the four-file self-contained unit (`.env.example` + `_env-schema-parse.sh` + `bootstrap.sh` + `check-env.sh`). Includes `.claude/settings.json` `SessionStart` hook wiring snippet.
- **Importing just the linter set** — per-linter standalone-vs-coupled assessment in a table. `check-doc-references.sh` standalone; `check-rule-consistency.sh` / `check-placeholders.sh` / `check-spec-consistency.sh` need local adaptation; `check-manifest.sh` requires the manifest convention (B-032).
- **Adoption order** — recommended week-by-week sequence for projects that want the whole kit eventually but phased across time. Highlights that each layer is independent and reversible (delete the files = back where you started; no schema migration, no persistent state).
- **What this kit doesn't try to be** — explicit non-goals: not a framework; not Python-only except today; not a forced-migration kit.

### Wiring

- **`scripts/export-starter.sh`** — `MIGRATION.md` added to `ROOT_DOCS` array. Archive now ships 7 root docs (was 6).
- **`scripts/check-doc-references.sh`** — `MIGRATION.md` added to `VIRTUAL_TEMPLATES_FILES` so links inside `templates/` resolve correctly in the archive layout (B-023).
- **`templates/manifest.yaml`** — new entry: `tier: common`, `placeholders: []`, `exported_by_starter: true`. Total: 43 entries (was 42).
- **`README.md`** — Quickstart preamble: "Already have a project? Read MIGRATION.md instead..." surfacing the toolkit path before the greenfield path. New docs-table row for MIGRATION.md.

### Spec

- **B-034 added** (frozen) — the kit is consumable as a toolkit (selective import), not only as a fresh-start template; `MIGRATION.md` is canonical for the toolkit path; the four selective-import layers (process / docs / env-bootstrap / linter set) are named explicitly; each has a known file list and a standalone-vs-coupled assessment.

### What didn't change

- No changes to `BOOTSTRAP.md` (greenfield path remains the default; this is additive).
- No changes to existing C4 regions, gate semantics, manifest schema, or any consumer-facing tooling behavior.
- No new scripts; no new linter invariants.

### Verified

- All 5 linters green (C4 + C2 doc-ref + C3 placeholders + C5 spec-consistency + manifest). C2 link target count now 80+ (new MIGRATION.md links land in scope).
- Manifest count: 43 entries.
- `scripts/export-starter.sh` `ROOT_DOCS` includes MIGRATION.md; archive includes it.

### Next

Commit 2 of 3: `scripts/render-example.sh` + B-035 (v1.32.1). Commit 3 of 3: D-017 defer `scripts/new-project.sh` + close Codex plan (v1.32.2).

## v1.31.2 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.31.2. **Phase 4.4 of Codex improvement plan — bootstrap-mode deferral decision (D-016).** Final commit (3 of 3) closing Codex Phase 4. Docs-only change; no infrastructure or behavior change. Patch bump per WORKFLOW.md.

### What shipped

D-016 in `docs/spec.md` Decision log records that bootstrap modes (the candidate set `full-python-vps`, `python-local-only`, `docs-only` named in `presets/PRESET_ARCHITECTURE.md` and Phase 4.4 of the Codex plan) are **deferred** until after the actual `_common/` + `presets/python-uv/` file move ships.

**Reasoning summary** (full Chose / Considered / Why / Failure-mode analysis in the D-016 entry):

- Stacking mode-selection on top of preset-selection before the single-preset multi-tier layout (B-030) even exists doubles the optionality surface for no current consumer.
- The kit ships exactly one preset today (Python/uv/FastAPI/VPS); all candidate modes describe subsets/variants of that one preset, so the mode design can't be validated against multi-preset reality until multi-preset exists.
- The orthogonal-axes shape (`--preset` × `--mode`) is the likely long-term form when the question is revisited.
- Phase 5.1 migration guidance (covered separately in the Codex plan) handles the `docs-only` use case as a manual procedure in the interim — cheaper than mode infrastructure.

### Docs

- `presets/PRESET_ARCHITECTURE.md` "What's deferred" §: replaced the inline "tracked separately" prose for bootstrap-mode decision with a pointer at D-016, plus the orthogonal-axes long-term-form note.
- `codex improvement plan.md` Phase 4 §4: appended a "**Resolved (v1.31.2, D-016): deferred**" paragraph below the existing Acceptance line; original text unchanged.

### Phase 4 of the Codex improvement plan now closes

- §4.1 (machine-readable manifest) — shipped v1.31.0 (B-032).
- §4.2 (core / optional / preset-specific classification) — shipped v1.31.0 as `tier` field in the manifest.
- §4.3 (`_common` vs preset boundary design) — shipped v1.30.0 (B-030 + D-015).
- §4.4 (bootstrap-mode decision) — resolved this commit (D-016, deferred).

All Phase 4 acceptance criteria met. Remaining roadmap work: actual `_common/` + `presets/python-uv/` file move (gated by B-030; separate proposal); Phase 5 adoption-UX work (migration guidance, instantiated-project snapshot, evaluate `scripts/new-project.sh`).

### What didn't change

- No spec block — D-016 is a Decision-log entry, no new B-NNN.
- No linter changes; no script changes; no template changes.
- No changes to existing C4 regions, gate semantics, manifest contents, or any consumer-facing behavior.

### Verified

- All 5 linters green (C4 + C2 doc-ref + C3 placeholders + C5 spec-consistency + manifest).
- D-016 inserted between D-015 and the "Open project-level decisions" section in `docs/spec.md`.
- `presets/PRESET_ARCHITECTURE.md` "What's deferred" § now references D-016.
- `codex improvement plan.md` Phase 4 §4 records the resolution.

## v1.31.1 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.31.1. **Phase 4.1 + 4.2 of Codex improvement plan — manifest linter (B-033).** Commit 2 of 3 closing Codex Phase 4. Patch bump per WORKFLOW.md (typical linter extension; no behavior change).

### What shipped

`scripts/check-manifest.sh` (executable) enforces three invariants on `templates/manifest.yaml`:

- **Invariant 1 — no orphans:** every regular file under `templates/` has a manifest entry. Scope intentionally limited to `templates/`; `scripts/*.sh` meta-only entries listed in the manifest for completeness but not enforced as orphans (avoids forcing manifest edits on every new linter).
- **Invariant 2 — no stale entries:** every `path` in the manifest resolves to an existing file. Covers all three tiers.
- **Invariant 3 — placeholders match:** for each manifest entry under `templates/` (except the self-referential `manifest.yaml`), the declared `placeholders` list equals the B-024 canonical placeholders that actually appear in the file's content. Root-exported docs and meta-only scripts excluded from this invariant — they mention placeholder strings as references TO the substitution targets, not as substitution targets themselves.

### Manifest gap fix (caught by the new linter)

Adding the linter exposed two manifest gaps from v1.31.0 (orphan check):
- `templates/manifest.yaml` itself wasn't listed → added as `common` / `[]` / exported.
- `scripts/check-manifest.sh` (this commit's new linter) added as `meta-only` / `[]` / not exported.

Total entries now 42 (was 40).

### CI / smoke-test wiring

- New step in `.github/workflows/template-self-test.yml` (between `check-spec-consistency` and the smoke test).
- New pre-flight check 0c in `scripts/smoke-test.sh` (after B-031's 0a parse-check and 0b C4-content check). Belt-and-suspenders for local-dev runs that invoke smoke-test directly without running the linters separately.

### Implementation notes

- Manifest parsing uses awk field-by-field extraction; no YAML library dependency.
- Placeholder-set comparison uses `LC_ALL=C sort -u` for locale-stable ordering.
- Pipefail-safe: `grep` calls that may return exit 1 on no-match are wrapped `(grep ... || true)` so empty cases produce empty output instead of killing the script. (Initial run without these wrappers exposed the issue immediately — the linter died silently on the first file with no canonical placeholders.)

### Spec

- **B-033 added** (frozen) — three invariants + scope rules + the `templates/*` placeholder-check restriction + the manifest.yaml self-exclusion + pipefail-safe parsing notes.

### Verified

- Clean run: `OK: manifest valid — 42 entries, no orphans under templates/, no stale paths, placeholders match content.`
- Planted-violation tests: invariant 1 fires on `touch templates/test_orphan.tmp`; invariant 2 fires on appending `templates/this-does-not-exist.txt` to the manifest; invariant 3 fires when adding `HOST` to `templates/Makefile`'s declared list while the file doesn't contain `<HOST>`.
- All 5 linters green (4 existing + new): C4 + C2 doc-ref + C3 placeholders + C5 spec-consistency + manifest.
- Smoke test pre-flight phase 0 now reports 3 checks; phase 1–7 unchanged.

### What didn't change

- No edits to the manifest data itself beyond the two missing-entry fixes.
- No changes to the other 4 linter scripts.
- No changes to gate semantics, C4 regions, version-bump rules, or any consumer-facing behavior.

### Next

Commit 3 of 3: D-016 bootstrap-mode deferral decision (v1.31.2). Phase 4 of the Codex improvement plan closes after that.

## v1.31.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.31.0. **Phase 4.1 + 4.2 of the Codex improvement plan — machine-readable template manifest (B-032).** First commit of three closing Codex Phase 4 (4.3 already shipped v1.30.0 as design; this trio handles 4.1 manifest, 4.2 tier classification, 4.4 bootstrap-mode deferral). Minor bump per WORKFLOW.md (new artifact + new spec block).

### What shipped

A new `templates/manifest.yaml` declaring every file the kit ships or maintains, with per-entry `path` / `purpose` / `tier` / `placeholders` / `exported_by_starter`. Covers three categories: (a) the six root docs in `scripts/export-starter.sh`'s `ROOT_DOCS` array; (b) every file under `templates/` (28 entries); (c) every meta-only script under `scripts/` (the four current linters + export-starter + smoke-test). Total: 40 entries.

**Tier vocabulary** matches B-030's layer model exactly so the future `_common/` + `presets/python-uv/` file move is mechanical:

- `common` — stack-agnostic content; lands in future `_common/`. Includes the workflow + gate trio (CONTRIBUTING.md, CLAUDE.md), the spec-block skill, env-bootstrap core, Karpathy rules, review rubric, meta scaffolding.
- `python-preset` — stack-specific to Python/uv/FastAPI/VPS; lands in future `presets/python-uv/`. Includes Makefile, pyproject.toml, .python-version, CI workflow, deploy.sh, src/ + tests/ sample tree, docs/setup.md (Python prereqs), DEPLOY_BASELINE.md (VPS baseline).
- `meta-only` — lives only in the meta-repo; never exported. The four linter scripts plus export-starter + smoke-test.

**Placeholder tracking** lists canonical B-024 names (without angle brackets) per file. Illustrative angle-bracket syntax in prose (`<METHOD>`, `<N>`, `<CMD>`, `<DEPLOY_CMD>`, `<TARGET>`, `<VAR>`, `<IP>`, `<NAME>`, `<DB_PATH>`, `<URL>`, `<ERE>`, `<PRE_MVP_CAVEAT_OR_OMIT>` — anything outside the B-024 set scanned by `scripts/check-placeholders.sh`) is intentionally NOT tracked.

### Spec

- **B-032 added** (frozen) — manifest format + tier vocabulary + scope + the YAML-but-flat parsing constraint. Inserted in the active section right after B-031.

### Docs

- `TEMPLATE_INVENTORY.md` gains a one-paragraph header pointing at the manifest as the machine-readable source of truth. The human-prose table below remains for narrative orientation; the manifest is authoritative for tooling.

### What didn't change

- No linter yet — the manifest is a data file in this commit. `scripts/check-manifest.sh` ships in the next commit (v1.31.1, B-033) and wires into CI.
- No file moves — `templates/` flat structure unchanged; `_common/` and `presets/python-uv/` directories still don't exist (per B-030 v1.30.0 deferral).
- No bootstrap-mode decision yet — that's commit 3 of this trio (v1.31.2, D-016).
- No changes to existing C4 regions, gate semantics, or any shipped script behavior.

### Verified

- `python -c "import yaml; yaml.safe_load(open('templates/manifest.yaml'))"` round-trips clean (40 entries).
- Every `path` in the manifest resolves to an existing file (`for p in $(grep '^  - path:' templates/manifest.yaml | awk '{print $3}'); do [ -e "$p" ] || echo "MISSING: $p"; done` is silent).
- All four existing linters green: C4 (3 regions × 3 trio files) + C2 doc-ref (76 link targets, 6 URL fragments validated across 25 files now adds manifest.yaml as a non-Markdown asset) + C3 placeholders (12 files) + C5 spec-consistency (10 invariant patterns).

### Next

Commit 2 of 3: `scripts/check-manifest.sh` + CI wiring (v1.31.1, B-033). Commit 3 of 3: D-016 bootstrap-mode deferral decision (v1.31.2).

## v1.30.1 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.30.1. **Fix stale `<feature-verb> gogogo!` meta-syntax in `templates/CONTRIBUTING.md` heading** — flagged-not-fixed during Commit 3 (v1.29.2) of the improvements-3 sequence; addressed now as a quick follow-up before PR-open. Patch bump.

### What it was

`templates/CONTRIBUTING.md` line 267 had the heading:

> `## Mandatory 5-step sequence on \`<feature-verb> gogogo!\``

That `<feature-verb>` meta-syntax is the pre-v1.23.0 verb-prefix gate phrasing — the v1.23.0 + v1.23.1 sweeps replaced concrete verbs (`feat`/`commit`/`PR` etc.) and meta-references to the verb model with propose-and-confirm wording. The angle-bracketed meta-syntax `<feature-verb>` escaped the sweep because the v1.23.1 grep pattern targeted literal verb names (`\b(feat|commit|PR|...) gogogo!`) not the meta-syntax form `<...-verb> gogogo!`.

The heading text was internally inconsistent post-v1.23.0: it described the workflow as keyed by `<feature-verb> gogogo!` but the body section is the standard 5-step (spec → bump+CHANGELOG → code → commit → deploy) that runs when the user `gogogo!`s any state-mutating proposal. The verb-prefix gate model has been gone since v1.23.0.

### The fix

Heading rewritten to:

> ``## Mandatory 5-step sequence on a `gogogo!`-authorized feature proposal``

Added a one-line preamble pointing at WORKFLOW.md's canonical "The 5-step atomic sequence" section, with anchor `#the-5-step-atomic-sequence-on-gogogo` validated by the new B-029 URL-fragment linter (6 URL fragments validating now across 25 files, was 5).

### What didn't change

- The 5-step procedure itself (spec → bump+CHANGELOG → code → commit → deploy) is unchanged.
- No other prose in the section was touched.
- No spec edits — the rule itself (B-026 + B-027 + B-028 gate + 5-step from WORKFLOW.md) is unchanged.
- No C4 region edits — this heading is not inside any anchored region.
- No new B blocks, no new D entries.

### Why this didn't get caught by the v1.29.1 Invariant C

Invariant C of the spec-consistency linter catches `verb-prefix gate` / `verb table (per|in|of) (the )?(active|current)` / `action verb (per|in|of) (the )?(active|current)`. The stale heading used `<feature-verb> gogogo!` — meta-syntax with angle brackets — which doesn't match those patterns.

**Follow-up consideration** for a future invariant addition (NOT in this commit): a pattern like `\<[a-z-]+-verb\>` or `<verb> gogogo!` would catch the meta-syntax form. Deferred since this is the only known instance; D-014's bar is "we've shipped this exact bug already" + Invariants B/C were the structural-prevention exception. Adding more speculative patterns now would inflate the false-positive surface. Better to wait until a second instance of meta-syntax verb references actually surfaces, then decide whether to add the pattern.

### Verified

- All 4 linters green: C4 (3 regions) + C2 doc-ref (76 link targets, **6 URL fragments** validated across 25 files) + C3 placeholders (12 files) + C5 spec-consistency (10 invariant patterns).
- Branch state: `improvements-3` now holds **10 commits** ahead of `main`. Ready for PR-open.

### Next

PR-open for `improvements-3` (10 commits). Would surface as a new `[change]` proposal next turn.

## v1.30.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.30.0. **Phase 4.3 of the Codex improvement plan — preset architecture design (B-030 + D-015).** Final commit (5 of 5) in the `improvements-3` sequence. Design only; no implementation work in this commit.

### What shipped

A new `presets/PRESET_ARCHITECTURE.md` at meta-repo root (~140 lines) documenting the layer model + composition rule for future multi-preset support:

**Layer model:**

- **`_common/`** — stack-agnostic content shared across all future presets. Owns: workflow docs (WORKFLOW.md + the per-project + AI-session template trio); spec-block format skeleton + the `spec-block` skill; reviewer-agnostic review rubric (B-010); changelog conventions + B-002 version-bump rule; env-bootstrap core (`_env-schema-parse.sh` / `bootstrap.sh` / `check-env.sh`); Karpathy standing rules; meta scaffolding (`.gitignore`, `.claude/settings.json`, `CHANGELOG.md` skeleton).
- **`presets/<preset-name>/`** — stack-specific content. Owns: runtime pin (`.python-version` / `.nvmrc` / etc.); project metadata file (`pyproject.toml` / `package.json` / `go.mod`); Makefile with stack-appropriate commands; CI workflow with stack-appropriate lint / typecheck / test gates; deploy script (varies dramatically per stack); sample source tree (`src/<package_name>/` Python / `src/index.ts` Node / `cmd/<binary>/main.go` Go); sample smoke test; setup-doc prereqs.

**Composition rule:** a bootstrapped project = `_common/` contents flattened with one chosen `presets/<chosen>/` contents at the project root.

**Four constraints frozen by B-030:**

1. Single preset per project — mixed-preset out of scope.
2. No file conflicts between layers — each file has exactly one owner.
3. Uniform placeholders per B-024's canonical set work the same way across all presets.
4. C4-anchored regions (gate-clause / proposal-format / bare-gogogo / env-metadata-contract) live in `_common/`; presets don't override them.

### Spec

- **B-030 added** (frozen) — layer model + composition rule + four constraints. References `presets/PRESET_ARCHITECTURE.md` as the canonical design source.
- **D-015 added** — chosen alternative + rejected alternatives (branched repos, Jinja-style single-tree, inverted naming) with full failure-mode analysis: `_common/` accumulation risk, preset-conflict edge cases (what if a future preset legitimately needs to vary something `_common/` owns?), C4 regions potentially needing preset-specific context, smoke-test coverage multiplication, export-starter.sh update needed when implementation lands.
- Refines D-009 (Python/uv/FastAPI/VPS-only scope + multi-preset roadmap) by specifying HOW multi-preset would work.

### What's NOT in this commit (deliberately deferred)

- **`_common/` and `presets/python-uv/` directories do NOT exist** as of v1.30.0. Only the design doc + spec blocks exist.
- **`templates/` is unchanged** — files stay in their current flat layout.
- **`scripts/export-starter.sh` is unchanged** — still exports flat `templates/`.
- **`scripts/smoke-test.sh` is unchanged** — tests one Python preset (the existing flat layout).
- **No second preset (Node / Go / no-runtime) implementation.**
- **No bootstrap mode decision** (`full-python-vps` vs `python-local-only` vs `docs-only`) — Phase 4.4 of the Codex plan; separate decision.

The design doc includes a suggested implementation order for when the multi-preset work begins: (1) create `_common/` + move stack-agnostic files; (2) create `presets/python-uv/` + move stack-specific files; (3) update `scripts/export-starter.sh` with `--preset` flag; (4) update `scripts/smoke-test.sh` for per-preset matrix; (5) add a second preset to exercise the architecture. Each step is a separate `gogogo!`-authorized proposal when its time comes.

### Verified

- All 4 linters green: C4 (3 regions byte-exact, 4 named) + C2 doc-ref (the new `presets/PRESET_ARCHITECTURE.md` is in scope; its Markdown links resolve including the `docs/spec.md` references) + C3 placeholders (the new doc adds canonical placeholder mentions inside backticks — code spans stripped per linter convention so no false-positives) + C5 spec-consistency (10 invariants, scope unchanged).
- Smoke test green: 4 C4 regions ≥ 100 non-blank chars; `.env.example` parses to 6 vars; full export → instantiate → uv-sync → pytest → ruff → mypy pipeline passes.

### `improvements-3` branch state after this commit

5 commits stacked on `main` (top of branch is this commit). The full sequence:

1. **v1.29.0** (`fd137d4`) — B-029 URL-fragment validation + spec-consistency linter (Phase 3.2).
2. **v1.29.1** (`10a49b2`) — Spec-consistency Invariants B + C structural prevention (Phase 2.1 reframed).
3. **v1.29.2** (`c38f785`) — Trim duplicated refuse-list from templates/CONTRIBUTING.md (Phase 2.2).
4. **v1.29.3** (`37507d1`) — B-031 smoke-test pre-flight integrity checks (Phase 3.3).
5. **v1.30.0** (this commit) — B-030 + D-015 preset architecture design doc (Phase 4.3).

Total: 5 commits, all linter-green, smoke-test-passing. Combined with the v1.27.x + v1.28.0 commits earlier on the branch, `improvements-3` carries 9 commits total ahead of `main`. Ready for a PR-open proposal when directed.

### What's left from the Codex plan after this branch

- **Phase 4.1** — machine-checkable template manifest (gates Phase 4.2's core/optional/preset-specific marking).
- **Phase 4.2** — mark assets explicitly (trivial once 4.1 ships).
- **Phase 4.4** — bootstrap modes decision (`full-python-vps` / `python-local-only` / `docs-only`).
- **Phase 5.1** — migration guidance for existing projects (toolkit-mode adoption).
- **Phase 5.2** — example completed generated project / snapshot.
- **Phase 5.3** — one-shot bootstrap helper (`scripts/new-project.sh` for placeholder substitution).

Plus the deferred-from-Commit-3 follow-up: fix `templates/CONTRIBUTING.md` line ~279 stale heading using `<feature-verb> gogogo!` meta-syntax (v1.23.1 sweep missed it; needs either a one-line edit OR extending Invariant C in spec-consistency to cover meta-syntax patterns).

## v1.29.3 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.29.3. **Phase 3.3 of the Codex improvement plan — two pre-flight smoke checks (B-031)** (commit 4 of 5 in the `improvements-3` sequence). Patch bump.

### What shipped

Two new pre-flight integrity checks added to `scripts/smoke-test.sh` as Phase 0 — runs BEFORE the existing 7-phase template-instantiation flow.

**Check 0a — `.env.example` parses cleanly via `_env-schema-parse.sh`.** Sources the parser with `EXAMPLE=templates/.env.example`, verifies the `VARS` array is populated. Currently parses 6 vars. Catches a near-miss class: a malformed `.env.example` would silently break `bootstrap.sh` + `check-env.sh` in consumer projects, with no automated check between the source file and the B-020 parser contract today. The B-020 spec describes the contract; this smoke check verifies the source actually conforms.

**Check 0b — C4 trio regions carry substantive content (≥ 100 non-blank chars per region per file).** For each of the 4 named regions (gate-clause / proposal-format / bare-gogogo / env-metadata-contract) × 3 trio files (WORKFLOW.md / templates/CONTRIBUTING.md / templates/CLAUDE.md), extracts content between anchors, strips whitespace, counts chars. Fails if any of the 12 (region, file) pairs has < 100 non-blank chars.

Catches the vandalism / accidental-emptying class: B-022's byte-exact-match linter checks regions match each other but matches between three empty regions would PASS — silent loss of rule content. The existing `[[ ! -s "$out" ]]` check in `check-rule-consistency.sh` only fires on zero-byte; whitespace-only or near-empty content passes that check.

### Why these two specifically (the Phase 3.3 bar)

Per Phase 3.3's acceptance from the Codex plan: "Added test coverage is driven by known failure modes, not by checklist completion." Both checks correspond to concrete near-miss / failure classes:

- **0a** — the v1.14.x parser-swap commits could have shipped a parsing regression in `_env-schema-parse.sh` interpreting `.env.example`; no test caught the parser-output↔source relationship until now. Live regression risk is low (the parser is stable) but the gap was real.
- **0b** — the v1.23.0 + v1.24.0 + v1.27.0 commits all edited C4 regions byte-exact across the trio. An accidental near-empty edit (just delete the prose, leave the anchors) would be caught by the byte-exact linter only if SOME files have content and others don't — but if all 3 are vandalized to whitespace simultaneously, the linter passes. Defense-in-depth: 0b adds a per-region minimum-content threshold the byte-exact check can't enforce.

The check-list won't grow speculatively. New checks added per shipped regression.

### Spec

- **B-031 added** (frozen) — both checks + per-check rationale + per-check failure modes + 100-char threshold reasoning.
- No new D entry — B-031 is execution under the B-014 / B-029 framework, not a new architectural decision.

### Verified

- All 4 linters green: C4 (3 regions) + C2 doc-ref (74 link targets, 5 fragments) + C3 placeholders (11 files) + C5 spec-consistency (10 invariant patterns).
- Smoke test passes end-to-end with the new pre-flight checks: `✓ parsed 6 vars from templates/.env.example` + `✓ all 4 C4 regions ≥ 100 non-blank chars across 3 trio files`.
- Planted-violation tests: Check 0a fails when `EXAMPLE=/tmp/nonexistent` (parser aborts with `not found`); Check 0b fails when a region is emptied (`✗ region 'gate-clause' in templates/CLAUDE.md has only 1 non-blank chars (< 100)`).

### Next in 5-commit sequence

Commit 5 of 5 (v1.30.0) — Phase 4.3: preset-architecture design doc (`presets/PRESET_ARCHITECTURE.md` + B-030 + D-015). Design only, no implementation.

## v1.29.2 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.29.2. **Phase 2.2 of the Codex improvement plan — conservative trim of duplication outside C4 regions** (commit 3 of 5 in the `improvements-3` sequence). Patch bump.

### Audit findings

| Section | `WORKFLOW.md` | `templates/CONTRIBUTING.md` | `templates/CLAUDE.md` |
|---|---|---|---|
| Refuse-list (rationalizations) | 15 content rows | 11 rows (**drifted by 4**) | 0 (none) |
| Self-check list | full | full (drifted) | none |
| "Phrases that LOOK like authorization" | present | present | none |
| "Allowed without `gogogo!`" | present | present | none |

The trio's non-C4 duplication is asymmetric — `WORKFLOW.md` and `templates/CONTRIBUTING.md` both carry the lists; `templates/CLAUDE.md` (the AI-session-loaded surface) stays minimal with just the C4 regions. The four-row refuse-list drift represented real maintenance debt: rows added to WORKFLOW.md in v1.24.0 + v1.28.0 (after introducing always-propose + per-option [change]/[info] markers + multi-select rejection rationalizations) never propagated to CONTRIBUTING.md.

### The trim

Per the mid-execution sub-proposal (user picked Option 1: conservative-trim refuse-list only):

- **`templates/CONTRIBUTING.md` "Rationalizations to refuse"** table replaced with a one-line pointer to `WORKFLOW.md` → "Rationalizations to refuse". Pointer text includes the rationale (list evolves per observed failure mode → too high-churn for byte-exact cross-file duplication → C4 regions cover the load-bearing rules → templates/CLAUDE.md was already pointer-style).
- The new B-029 URL-fragment validation verified `#rationalizations-to-refuse` resolves to a real heading in `WORKFLOW.md` (fragment count: 4 → 5).
- **Kept intact:** self-check list, "Phrases that LOOK like authorization", "Allowed without `gogogo!`" — those serve human contributors reading CONTRIBUTING.md without WORKFLOW.md and have less drift risk.

Net code change: ~13 lines removed from `templates/CONTRIBUTING.md`. No other files touched.

### Stale-heading finding (NOT fixed in this commit)

While auditing the area around the refuse-list, found that `templates/CONTRIBUTING.md` line 279 has a section heading:

> `## Mandatory 5-step sequence on \`<feature-verb> gogogo!\``

This uses pre-v1.23 verb-prefix language — the heading says `<feature-verb> gogogo!` which is the OLD verb-prefix gate model (B-001 + B-011, superseded v1.23.0 by B-026). The v1.23.1 sweep that swept verb references through active docs missed this heading because:

1. Its grep pattern was `\b(feat|commit|PR|ready|...) gogogo!` — looking for specific verb-names with `gogogo!`. Not the meta-syntax `<feature-verb> gogogo!`.
2. The new Invariant C in spec-consistency-checker (v1.29.1) catches `verb-prefix gate` / `verb table (per|in|of)` / `action verb (per|in|of)` but not section headings using the meta-syntax `<verb> gogogo!`.

**Surfaced but deliberately NOT fixed in this commit** — out of scope for the authorized refuse-list trim. Flagged here for a follow-up; could be addressed in:

- A "Phase 2.1 cleanup-residual" commit next (small targeted edit).
- An extension to Invariant C in `check-spec-consistency.sh` adding the `<feature-verb>` meta-syntax pattern (would catch the heading on next CI run; structural prevention).

### Spec

- No new B blocks. No new D entries. B-021's three-tier model already accommodates pointer-style non-anchored duplication (it specifies what's deliberately duplicated for AI safety — the C4 regions — but doesn't mandate that ALL safety-related content be duplicated; non-C4 lists are pointer-OK).

### Verified

- All 4 linters green: C4 (3 regions) + C2 doc-ref (75 link targets, 5 URL fragments validated, up from 4) + C3 placeholders (11 files) + C5 spec-consistency (10 invariant patterns).
- Anchor `#rationalizations-to-refuse` in `WORKFLOW.md` resolves correctly per B-029 URL-fragment check.

### Next in 5-commit sequence

Commit 4 of 5 (v1.29.3) — Phase 3.3: focused smoke-coverage additions. Two narrow checks (`.env.example` parses cleanly via `_env-schema-parse.sh`; C4 regions non-empty in each trio file).

## v1.29.1 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.29.1. **Phase 2.1 reframed as structural prevention** (commit 2 of 5 in the `improvements-3` sequence). Patch bump.

### Why "reframed"

Original Phase 2.1 was scoped as a doc-cleanup audit for stale canonical-source claims. The audit (greps for `PROJECT_STARTER.md is canonical for workflow`, pre-v1.23 verb-gogogo patterns, pre-v1.28 strict B-027 wording, stale reviewer-wiring) came up **clean** — prior sweeps (v1.23.1, v1.26.2) plus natural cleanup during v1.25.0/v1.26.0/v1.27.0/v1.28.0 commits had already covered the original scope. Per the proposal's mid-execution-deviation rule, stopped + re-proposed; user picked Option 2 (convert cleanup commit into structural-prevention).

### What shipped

Two new invariants in `scripts/check-spec-consistency.sh`:

**Invariant B — canonical-source for workflow lives in `WORKFLOW.md`, not `PROJECT_STARTER.md`.** Four forbidden POSIX-ERE patterns, case-sensitive:

- `PROJECT_STARTER\.md is the canonical`
- `PROJECT_STARTER\.md is canonical for`
- `PROJECT_STARTER\.md §2.{0,30}canonical`
- `canonical source.{0,30}PROJECT_STARTER\.md`

Catches any drift back toward the pre-v1.25.0 framing where PROJECT_STARTER.md §2 was the canonical workflow source. The audit-trail form (`was \`PROJECT_STARTER.md §2\` before v1.25.0`) doesn't match because "canonical" doesn't appear within 30 chars of `PROJECT_STARTER.md`.

**Invariant C — verb-prefix gate model is superseded.** Three patterns:

- `verb-prefix gate`
- `verb table (per|in|of) (the )?(active|current)`
- `action verb (per|in|of) (the )?(active|current)`

Locks in the v1.23.0 propose-and-confirm transition. Historical mentions in `docs/spec.md` decision-log + historical-superseded section remain valid (those files are intentionally out of the active-doc scope).

### How this differs from Invariant A's bar

D-014's original rationale for spec-consistency invariants: "bar for new invariants is we've shipped this exact bug already." Invariant A (env-metadata) followed that bar — it was added BECAUSE v1.26.1 shipped a regression in that class. Invariants B and C are **structural prevention** — no actual regression has been shipped in either class. The user explicitly authorized this exception during the mid-execution re-propose; the rationale is that a regression-class boundary settled by a B block / D entry (B-025 + D-012 for PROJECT_STARTER.md role; B-026 + D-010 for propose-and-confirm gate) is itself sufficient evidence to add structural prevention without waiting for a literal regression to ship. B-029 Rule field updated to reflect this nuance.

### Verified

- All 4 linters green: C4 (3 regions) + C2 doc-ref (74 link targets, 4 fragments) + C3 placeholders (11 files) + C5 spec consistency (10 invariant patterns, 5 docs).
- Planted-violation tests for both new invariants caught their patterns and restored clean.
- Zero false positives against current active doc set (pre-checked via raw greps before adding to linter).

### Spec

- **B-029 Rule field** extended to describe Invariants B + C with rationale ("structural prevention vs shipped-bug bar — minor exception when a regression-class boundary is settled by a B block/D entry").
- No new B blocks. No new D entries.

### What didn't change

- C4 regions (gate-clause / proposal-format / bare-gogogo / env-metadata-contract) — unchanged.
- Other linter scripts — unchanged.
- Active doc prose — unchanged. This is pure linter-extension; no doc edits.

### Next in 5-commit sequence

Commit 3 of 5 (v1.29.2) — Phase 2.2: trim low-value duplication outside C4 regions. Conservative audit; collapse explanatory repetition where safety doesn't require duplication.

## v1.29.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.29.0. **Phase 3.2 of the Codex improvement plan (B-029 + D-014): close v1.26.1 + v1.26.2 regression classes via two new automation surfaces — URL-fragment validation + narrow forbidden-phrase spec-consistency checker.** Minor bump (notable new automation).

### What shipped

**(a) `scripts/check-doc-references.sh` extended with URL-fragment validation.** Three new functions:

- `extract_headings()` — emits each heading line from a Markdown file (line starts with `#+` whitespace), skipping fenced code blocks (lines starting with `#` inside ``` fences aren't headings — e.g. shell comments).
- `github_slug()` — computes GitHub's auto-anchor slug: lowercase → drop characters outside `[a-z0-9 _-]` → whitespace runs to single hyphen → trim leading/trailing hyphens. Mirrors GitHub's behavior for typical headings. Doesn't handle duplicate-anchor disambiguation (`-1`/`-2` suffixes) — accepted limitation; no duplicates in this repo.
- `validate_fragment()` — given a file + fragment, returns 0 if the fragment matches a heading slug in the file. Used by the per-link processing loop.

Integration: after the existence check passes (real or virtual-fallback), if the original target had a `#anchor` portion, the linter validates the anchor against the resolved file's headings. Failure prints `<file>:<line> -> <target>  (broken URL fragment: #<frag> in <resolved>)`. 4 URL fragments currently validate across 24 Markdown files.

**(b) New `scripts/check-spec-consistency.sh` linter.** Narrow forbidden-phrase checker scoped to 5 active root docs (README, BOOTSTRAP, WORKFLOW, templates/CONTRIBUTING, templates/CLAUDE). Strips fenced code blocks + inline single-backtick code spans before scanning (matches the convention used by B-023 / B-024).

Invariant A (env-metadata `@directive` contract, per B-020) — forbidden POSIX-ERE patterns, case-sensitive:

- `Optional prose`
- `comment block.*Optional`
- `"Optional" if`

Hits print `<file>:<line> [Invariant A] forbidden phrase matched "<pattern>": <line content>`. Exit 0 on clean, 1 on hit. Invariant set is extensible — new entries added per shipped regression class, not speculatively.

**Wired into CI:** `.github/workflows/template-self-test.yml` gains a `check spec consistency (B-029)` step between the placeholder linter and the smoke test. The extended `check doc references` step runs the new fragment-validation in-place (no separate step needed).

### Closing the regression classes

- **v1.26.1** ("WORKFLOW.md's `.env.example` section described requiredness via `Optional` prose while B-020 said `@directive`"): the new spec-consistency linter's Invariant A catches this directly. Same forbidden phrasing → CI fails.
- **v1.26.2** ("WORKFLOW.md linked to `PROJECT_STARTER.md#16-branch-protection-on-main` after §1.6 moved to BOOTSTRAP.md"): the new fragment-validation in B-023 catches this. File-level link still resolved; anchor goes nowhere → linter fails with `(broken URL fragment: #16-... in PROJECT_STARTER.md)`.

Both regressions are now structurally prevented.

### One in-scope fix during Commit 1

The new fragment-validation immediately caught one live broken anchor on its first run:

- **PROJECT_STARTER.md line 40** (v1.25.0 row of Template changelog) contained the literal Markdown link `[PROJECT_STARTER.md §1.6](PROJECT_STARTER.md#16-branch-protection-on-main)` as part of describing what v1.25.0 changed in WORKFLOW.md's §2.9 prose. The link was VALID at v1.25.0 time (when §1.6 still lived in PROJECT_STARTER.md) but became DEAD in v1.26.0 (BOOTSTRAP.md absorbed §1.6).

Fixed by wrapping the historical link syntax in backticks so it reads as a literal code example (the linter strips inline code before parsing link targets, so the anchor is no longer checked). Added a parenthetical noting "the link was valid at v1.25.0 time; §1.6 later moved to BOOTSTRAP.md in v1.26.0, so the anchor is dead today — historical-syntax example only." Preserves audit-trail accuracy without leaving a live broken anchor.

### Spec

- **B-029 added** (frozen) — defines both surfaces (URL-fragment validation + spec-consistency linter), scope, acceptance, exit codes, CI integration.
- **D-014 added** — rationale, rejected alternatives (extend-only-B-023, broader semantic analysis, more C4 regions, defer-to-manual-audit), failure-mode analysis. Codifies "bar for new invariants is we've shipped this exact bug already."
- No changes to other linters / C4 regions.

### Linter trio → quartet

The active linter set as of v1.29.0:

- **C4 rule consistency** (B-022) — byte-exact match across the doc trio for 4 anchored regions (gate-clause / proposal-format / bare-gogogo / env-metadata-contract).
- **C2 doc references** (B-023, extended in v1.29.0) — Markdown link targets resolve as files/dirs AND `#anchor` fragments match real headings.
- **C3 placeholders** (B-024) — no canonical substitution placeholders leak into plain prose.
- **C5 spec consistency** (B-029, new) — narrow forbidden-phrase invariants in active docs.

### Verified

- All 4 linters green: `OK: canonical rule regions match across 3 files.` / `OK: 74 Markdown link targets resolved across 24 files (4 URL fragments validated).` / `OK: no canonical placeholders found in plain prose across 11 meta-repo files.` / `OK: no forbidden phrases found in 5 active docs (3 invariant patterns checked).`
- Planted-violation tests: both new check types fail loudly on synthetic bad inputs (broken anchor, forbidden phrase) and pass after restoration.

### Next in this 5-commit sequence

Commit 2 of 5 (v1.29.1) — Phase 2.1: canonical-vs-duplicated cleanup across active docs.

## v1.28.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.28.0. **Gate refinement (D-013): per-option `[change]`/`[info]` classification + scoped `gogogo!`.** User pushback that B-027's always-propose-with-`gogogo!` pattern was diluting the gate's deliberate-state-change signal — applied universally even to navigation and discussion options where nothing mutates state. Minor bump per WORKFLOW.md (notable behavior change in the gate).

### The user critique

> "lets discuss that point of our rules where you always come up with suggestions. Like `gogogo!` was needed to gate suggestions that at the end involves chnages to code documentation or database. you add it everywhere now."

And the proposed shape:

> "i suggest we add `gogogo!` to only items that do code docs database and other changes. if the list has items that are for discussion or like research etc its og to just enter option number."

The diagnosis was sharp: `gogogo!` was designed as a deliberate state-change authorization signal (per B-001/B-026), but v1.24.0's B-027 "every message ends with a proposal" + the trio of invitation forms ended up appending `gogogo!`-shaped invitations to messages where nothing was about to mutate state. Ceremony, not safety.

### The fix (B-028 + refined B-027)

Each numbered option in a "Choose one:" or "Choose any (in order):" proposal is now prefixed with one of two markers:

- **`[change]`** — state-mutating: tracked-file `Edit`/`Write`/`NotebookEdit`, `git commit`/`push`, `gh pr create|merge|comment`, deploy, external POST/PUT/DELETE. **Requires `gogogo!`.**
- **`[info]`** — read-only, research, discussion, navigation, planning text, memory writes, `.claude/settings.local.json` writes. **Bare `N` only; no `gogogo!` needed.**

Single-suggestion proposals get the same classification (whole-suggestion-level): state-mutating ones still end with `Type \`gogogo!\` to proceed.`; pure-info single suggestions end naturally with no invitation line.

Pure discussion / clarification turns where no list-of-paths fits naturally MAY end without a trailing proposal. B-027's original "every message must propose" is refined to "propose when there's a path to surface; pure discussion can end naturally" — the no-round-trip property is preserved by B-028, because `[info]` picks are single-keystroke regardless.

Example (preview of the new shape):

> **Choose one:**
> 1. **[change]** Open PR for `improvements-3` (3 commits) → runs `gh pr create ...`. Bumps state.
> 2. **[info]** Show me what option 1 would post as the PR body, without running it.
> 3. **[info]** Discuss whether to split the 3 commits across two PRs instead.
> 4. **[change]** Continue stacking Phase 2.1 work on `improvements-3` → new edits + commit.
>
> Type `1 gogogo!` or `4 gogogo!` for [change] options; just `2` or `3` for [info] options.

### Files touched

- **C4 `gate-clause` region** updated byte-exact across `WORKFLOW.md` / `templates/CONTRIBUTING.md` / `templates/CLAUDE.md` — condition (b) now explicitly handles `[change]` vs `[info]` selection. `gogogo!` is required when picking `[change]` options; bare `N` is fine for `[info]`. Mid-execution `[info]` → `[change]` re-classification triggers STOP and re-propose.
- **C4 `proposal-format` region** updated byte-exact across the trio — describes the `[change]`/`[info]` markers, the three invitation forms in their per-option variants, the no-trailing-proposal-on-pure-discussion-turn relaxation, and the mid-execution re-classification rule.
- **C4 `bare-gogogo` region** unchanged. The rule "bare `gogogo!` without prior proposal → re-prompt" still holds; the marker convention doesn't change that case.
- **C4 `env-metadata-contract` region** unchanged (shipped v1.27.0).
- **`scripts/check-rule-consistency.sh`** REGIONS array unchanged — same 4 named regions, just different content in 2 of them.
- **WORKFLOW.md supporting prose** — self-check list extended to 6 steps (was 5); decision-tree gains `[change]` and `[info]` branches; refuse-list table gains 3 new rows (force-proposal-in-discussion, bare-N-against-[change], info→change-re-classification).
- **templates/CONTRIBUTING.md supporting prose** — self-check list extended similarly.
- **templates/CLAUDE.md** — no supporting-prose changes beyond the C4 region content (the file is the AI session-facing summary; the new rule lives entirely inside the byte-exact regions).
- **docs/spec.md** — B-027 Rule field rewritten in place ("refined v1.28.0" status note; original D-011 framing preserved as history); B-028 added (frozen); D-013 added with full failure-mode analysis.

### What stays

- **B-026** (the propose-and-confirm gate proper) — unchanged. Conditions a/b/c still apply. The refinement is to WHAT triggers `gogogo!` requirement (per-option, not per-proposal).
- **B-001's carve-outs** — memory writes + `.claude/settings.local.json` still need no `gogogo!`. B-028 just extends the carve-out logic to `[info]` options of any kind.
- **C4 linter machinery** — same script, same 4 regions, just updated content in 2.
- **Multi-select semantics** — multi-digit `N1 N2 ... gogogo!` against "Choose any (in order):" still works. The new wrinkle: one `gogogo!` covers all `[change]` items in the typed sequence; `[info]` items proceed in the same message without separate authorization.

### Failure modes

- **User types bare `N` against a `[change]` option** → re-prompt: "Option N is `[change]` — type `N gogogo!` to authorize."
- **Claude mis-classifies an option** — `[info]` when reality reveals state mutation → STOP and re-propose with the option re-classified as `[change]`. Conservative-default-`[change]` rule for borderline cases.
- **Mixed multi-select** — `1 2 3 gogogo!` where 1, 3 are `[change]`, 2 is `[info]` → one `gogogo!` authorizes the `[change]` items; `[info]` item proceeds in the same message.
- **Discussion turn ends without proposal** → user can pick the moment to switch back to execution mode by saying so; bare `N` against the next proposal proceeds without authorization needed for `[info]`.

### Verified

- All three linters green: C4 (4 regions byte-exact across the trio), C2 (75 link targets, 24 files), C3 (11 files clean).
- Smoke test irrelevant (no shipped-file changes — `templates/.env.example` is already `@directive`).

### Branch state after this commit

`improvements-3` holds 4 commits stacked on `main` (v1.26.2 Phase 1.2 sweep + v1.27.0 Phase 3.1 env-metadata C4 + v1.27.1 Phase 2.3 D-012 + v1.28.0 this commit — gate refinement). Ready for a PR-open proposal whenever you direct.

### Next

- Open PR for `improvements-3` (4 commits) — would surface a new proposal next turn.
- Continue stacking remaining Codex plan items (Phase 2.1, 2.2, 3.2, 3.3, 4.x, 5.x).
- Pause.

User direction will guide. Per the new B-028 rule, those next-step options would surface as a Choose-one with `[change]`/`[info]` markers.

## v1.27.1 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.27.1. **Phase 2.3 of the Codex improvement plan — D-012 settling PROJECT_STARTER.md's long-term role.** Decision-doc only; no file restructure required. Patch bump (spec-only addition).

### The open question (per the Codex plan, Phase 2.3)

> Should PROJECT_STARTER.md remain a snapshot index that ships with every export? Or should it become even thinner, with more of the durable content living in the companion docs only?

After v1.26.0 the file is already a 75-line thin index — but spec didn't formally pin that as the end state. D-012 resolves the open question.

### The decision (D-012)

**Chose:** PROJECT_STARTER.md remains a **permanent** thin-index entry-point. The post-v1.26.0 structure (title + Template version + intro + docs table + Template changelog tail) is the target end state, not a transitional one. No further reductions or restructures planned.

**Considered + rejected:**

- **(b)** Merge into BOOTSTRAP.md, drop the file entirely — would require rewriting B-002 (which binds Template version + Template changelog to PROJECT_STARTER.md). The Template changelog is per-doc state; it belongs in the file it describes, not in BOOTSTRAP.md. Concern-mixing not worth the "one fewer root file" win.
- **(c)** Drop in favor of README.md — different purposes. README.md is GitHub-rendered for visitors at github.com/owner/repo; PROJECT_STARTER.md is the in-repo navigation hub for consumers who've cloned/exported the kit. Collapsing them loses the distinction.

### Why (a) wins

- PROJECT_STARTER.md has been the entry point throughout the project's history; name is established.
- The current content (title + Template version + intro + docs table + changelog tail) is genuinely the minimum viable index — no further reduction would add value.
- Template changelog has nowhere natural to live other than the file it describes.
- The thin-index serves a real navigation purpose without bloat.

### Spec updates

- **D-012 added** to the decision log (before "Open project-level decisions" section).
- **B-025 Rule field** updated in place: "As of v1.26.0 (long-term role settled per D-012), the meta-repo root ships `PROJECT_STARTER.md` (a permanent thin ~40-line index) plus five companion docs..." (was "As of v1.26.0 ... a thin ~40-line index").
- No new B blocks. No file restructure — v1.26.0's structure already matches the chosen permanent state.

### Verified

- All three linters green: C4 (4 regions byte-exact across the trio), C2 (75 link targets, 24 files), C3 (11 files clean).
- Smoke test irrelevant (no shipped-file changes).

### Branch state after this commit

`improvements-3` holds 3 commits stacked on top of `main` (v1.26.2 + v1.27.0 + v1.27.1). Ready for a PR-open proposal whenever you'd like to surface them. The three commits cover:

- Phase 1.2 (v1.26.2) — post-split active-doc consistency sweep; fixed broken §-anchor in WORKFLOW.md.
- Phase 3.1 (v1.27.0) — new C4 region `env-metadata-contract`; structural prevention of v1.26.1's regression class.
- Phase 2.3 (v1.27.1) — D-012 settling PROJECT_STARTER.md's long-term role.

### Next

- Remaining Codex plan items (Phase 2.1 canonical-vs-duplicated cleanup, Phase 2.2 duplication trim, Phase 3.2 active-doc-vs-spec checks + URL fragment validation, Phase 4 manifest + preset boundaries, Phase 5 adoption UX) — wait for user direction.

## v1.27.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.27.0. **Phase 3.1 of the Codex improvement plan — extend C4 rule-consistency coverage to env-metadata.** Closes the regression class v1.26.1 surfaced (WORKFLOW.md's `.env.example` description drifted from B-020). Minor bump per WORKFLOW.md version-bump rule (new C4 region is a notable feature).

### The mid-execution design decision

My original Phase 3.1 proposal flagged that env-metadata might not fit C4 cleanly: C4 was designed for AI-safety-critical rule statements deliberately duplicated across the doc trio (gate-clause / proposal-format / bare-gogogo — the trio that `templates/CLAUDE.md` auto-loads every session), while env-metadata is more like single-source documentation. I surfaced four sub-options:

1. Force-fit C4 — add env-metadata to all 3 trio files (over-duplication).
2. Refactor linter for per-region file scopes (over-engineering).
3. Re-scope Phase 3.1 to genuinely-duplicated content like the refuse-list.
4. Skip Phase 3.1 entirely.

User picked **Option 1** — accept the over-duplication trade-off. Env-metadata wording joins the trio.

### What shipped

- **New C4 region `env-metadata-contract`** added byte-exact across the trio. Region content:

  > **`.env.example` env-metadata contract (per B-020):** Each var's metadata is declared via `@directive` comments — `@description` · `@required` · `@optional` · `@default` · `@validator` · `@sensitive`. Both `bootstrap.sh` and `check-env.sh` read the same shared parser (`templates/scripts/_env-schema-parse.sh`); the directives are the contract, not the prose. Free-text comments without `@` are shown in bootstrap prompts but not parsed as metadata. Default-if-neither-given is `@required`. Full vocabulary + parsing rules in B-020.

- **`WORKFLOW.md`** — existing "Environment variables (`.env.example` format)" section restructured. The descriptive paragraph (one sentence) and the recognized-directives sentence (one sentence) consolidate into the canonical C4 region at the top of the section. The code-block example stays below the region under a new "Example:" intro line. Net effect: the rule statement is anchored; the example is illustrative supporting documentation that stays only in WORKFLOW.md.

- **`templates/CONTRIBUTING.md`** — new section `## Env-metadata contract` appended after `## After a violation`. Contains only the C4 region (no code-block example).

- **`templates/CLAUDE.md`** — new section `## Env-metadata contract` inserted before `## When the user asks a question that's already documented`. Contains only the C4 region.

- **`scripts/check-rule-consistency.sh`** — `REGIONS` array grows from 3 to 4 entries (adds `"env-metadata-contract"`). The script's logic is region-name-agnostic; no other changes needed.

### Spec updates

- **B-022 Rule field** — extended to name the new region (region (iv)) with rationale: "added v1.27.0 to close the regression class v1.26.1 surfaced: a doc-trio-canonical rule statement that drifted from frozen B-020 because no mechanical check existed; now duplicated byte-exact across the trio and enforced."
- **B-021 tier table** — the Session-facing row (templates/CLAUDE.md) gains "env-metadata contract (per B-020)" in its "What it carries" column, since templates/CLAUDE.md now carries that rule statement inline as part of the deliberate trio duplication.
- No new B blocks. No new D entries.

### The trade-off accepted

The new region adds env-metadata wording to two files where it's not strictly AI-session-relevant (templates/CONTRIBUTING.md = per-project operational doc; templates/CLAUDE.md = session-facing AI summary — env-metadata isn't a gate concern). The trade is: byte-exact mechanical prevention of the v1.26.1 regression class, at the cost of carrying ~80 words of duplicated rule text into those two files. User accepted explicitly. If this duplication proves burdensome in practice, Option 2 (linter refactor for per-region file scopes) remains a future path that would let env-metadata-contract be narrowed back to WORKFLOW.md-only.

### Verified

- All three linters green: C4 (now 4 regions byte-exact across 3 files), C2 (75 link targets across 24 files), C3 (11 files clean).
- Smoke test irrelevant (no shipped-file changes — `templates/.env.example` already uses `@directive` per v1.14.0).

### What this prevents structurally

A future regression where any single trio file's env-metadata description drifts (e.g., someone edits WORKFLOW.md's region to add a new directive without updating templates/CONTRIBUTING.md or templates/CLAUDE.md) → C4 linter fails the build immediately with a unified diff. The class of bug v1.26.1 caught (pre-`@directive` "Optional prose" wording surviving into an active surface) cannot recur without a CI failure now.

### Next

- Commit 3 of 3 in this `improvements-3` sequence: **Phase 2.3 — D-012 settling PROJECT_STARTER.md's long-term role** (v1.27.1).

## v1.26.2 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.26.2. **Phase 1.2 of the Codex improvement plan — post-split active-doc consistency sweep.** Patch bump; one Block finding identified and fixed in the same commit.

### Audit scope + method

Per the (working-tree) `codex improvement plan.md` Phase 1.2 acceptance criterion: "No active doc contradicts current frozen behavior in `docs/spec.md`."

The five active root docs (README.md, BOOTSTRAP.md, WORKFLOW.md, PROJECT_STARTER.md, CONTRIBUTING.md) were greped for known stale patterns and inspected for prose that might have been copied forward from older phases:

- §-anchored refs to PROJECT_STARTER.md sections that moved during the split (§0 + §1 + §5 → BOOTSTRAP.md, §2 + §9 + §10 + §11 → WORKFLOW.md, §3 + §4 / §6 + §7 + §13 / §12 + §14 → TEMPLATE_INVENTORY / DEPLOY_BASELINE / HARNESS_QUIRKS in v1.22.0).
- Stale `<verb> gogogo!` patterns from the pre-v1.23.0 gate model (already swept v1.23.1, re-confirmed clean).
- "Action verb" / "verb table" / "verb-table" prose.
- "`PROJECT_STARTER.md §2` canonical" claims (post-v1.25.0 canonical is WORKFLOW.md).
- "Optional" prose for env-metadata (post-v1.14.1 the contract is `@directive` per B-020; v1.26.1 fixed WORKFLOW.md; re-confirmed no occurrences elsewhere).
- Markdown URL fragments pointing at PROJECT_STARTER.md anchors that no longer exist.
- Review-flow stale claims (post-v1.7.0 review is out-of-band per B-010).
- 5-step references (all current).

### The Block finding

**WORKFLOW.md line 236**, in the `## Merge` section, linked to a now-dead anchor:

> With branch protection on (`[PROJECT_STARTER.md §1.6](PROJECT_STARTER.md#16-branch-protection-on-main)`), the canonical merge path is `gh pr merge --rebase --delete-branch`...

After v1.26.0's BOOTSTRAP.md extract, §1 (including §1.6 "Branch protection on `main`") moved into BOOTSTRAP.md. PROJECT_STARTER.md became a thin index without §1.6 content; the `#16-branch-protection-on-main` anchor goes nowhere. The file-level link still resolved (PROJECT_STARTER.md exists), which is why the v1.20.0 doc-reference linter (B-023) didn't catch it — that linter strips URL fragments before the existence check (it only validates file/dir existence, not anchor presence).

### The fix

WORKFLOW.md `## Merge` section's parenthetical updated to:

> With branch protection on (set up per [`BOOTSTRAP.md` → "Branch protection on `main`"](BOOTSTRAP.md#branch-protection-on-main)), ...

The new URL anchor matches BOOTSTRAP.md's actual heading (`### Branch protection on \`main\``, which GitHub slugs to `#branch-protection-on-main`).

### Gap surfaced for Phase 3.2

The B-023 doc-reference linter validates file existence but strips `#anchor` and `?query` before checking. URL fragment validity is currently a manual concern. This is exactly the kind of semantic-consistency gap Phase 3.2 of the Codex plan targets — extending automation to catch active-doc-vs-spec drift the current linters miss. Specifically: extend `scripts/check-doc-references.sh` to verify that `<file>.md#<anchor>` targets resolve to a real heading anchor in `<file>.md`. Will be addressed in a future commit (out of scope for this Phase 1.2 fix).

### What stayed (intentional historical context, not stale claims)

- **BOOTSTRAP.md preamble** ("Extracted from `PROJECT_STARTER.md` §0 + §1 + §5 in v1.26.0...") — historical attribution of where this file's content came from. Reads like a stale §-ref but isn't; it documents the extraction. OK to keep.
- **WORKFLOW.md preamble** ("Extracted from `PROJECT_STARTER.md` §2 + §9 + §10 + §11 in v1.25.0...") — same pattern. OK.
- **CONTRIBUTING.md line 21** ("`WORKFLOW.md` is canonical for the rule + rationale (was `PROJECT_STARTER.md §2` before v1.25.0)") — audit-trail in parens. OK.
- **Template changelog rows in PROJECT_STARTER.md** — historical version diary; references §-numbers and pre-v1.23.0 verb model intentionally. OK.
- **WORKFLOW.md example commit message** at line 458 (`drop legacy admin user from runbook §4`) — example commit subject inside a code block, not a real §-ref. OK.
- **WORKFLOW.md "Recommended auto-memory seed" table** row `gogogo_gate_workflow.md` (description: "The `gogogo!` passphrase gate + 5-step workflow rules") — suggested memory filename; description says "gate + 5-step workflow" which is current; the filename itself is just a slug. OK.

### Verified

- All three linters green: C4 (3 regions byte-exact), C2 (74 link targets, 24 files), C3 (11 files placeholder-clean).
- Smoke test irrelevant (no shipped-file changes).

### Next

- Commit 2 of 3 in this `improvements-3` branch sequence: **Phase 3.1 — extend C4 to env-metadata wording** (v1.27.0). Addresses the structural prevention of regressions like v1.26.1's WORKFLOW.md `.env.example` Block.
- Commit 3 of 3: **Phase 2.3 — D-012 settling PROJECT_STARTER.md's long-term role** (v1.27.1).

## v1.26.1 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.26.1. **Fix the Block finding from PR #2 review on commit `97dbe67`** (v1.25.0 WORKFLOW.md extraction). Pure doc fix — no spec changes; brings WORKFLOW.md into compliance with already-frozen B-020.

### The Block finding (verbatim from the PR review)

> Commit `97dbe67`: **Block.** `WORKFLOW.md` becomes an active canonical doc in this commit, but its `Environment variables (.env.example format)` section still says the comment block includes the word `"Optional"` and that `bootstrap.sh` uses that prose to decide requiredness. That directly contradicts frozen B-020 in `docs/spec.md`, where `.env.example` semantics are declared via `@directive` comments and both `bootstrap.sh` and `check-env.sh` read the shared parser. The split extracted stale pre-v1.14 wording back into an active surface.

### What happened (the staleness history)

The `Environment variables (.env.example format)` section was originally written in early-v1.x PROJECT_STARTER.md §9.1, describing the pre-@directive prose-grep behavior that was in force at the time. **B-020 froze in v1.14.1** (parser swap to `@directive` with shared `_env-schema-parse.sh`; both `bootstrap.sh` and `check-env.sh` use the new contract). That commit should have updated §9.1's wording in PROJECT_STARTER.md but didn't — the staleness lived hidden in the 1100-line monolith.

When **v1.25.0** (`97dbe67`) extracted §9.1 verbatim into WORKFLOW.md as part of the split, the staleness was elevated to an active canonical surface where it now actively contradicts frozen B-020. The PR #2 reviewer caught this cleanly.

This is one of the failure modes the PROJECT_STARTER.md split was supposed to expose, ironically by making each concern's doc small enough that drift becomes visible. Worked as intended — just took an external reviewer to surface it.

### Three edits to `WORKFLOW.md` → "Environment variables (`.env.example` format)"

- **Descriptive paragraph** rewritten:
  - Was: "Each var has a comment block above it explaining where to find or generate the value. The block includes 'Optional' if the var is not required (the bootstrap script uses this to decide whether to demand a non-empty answer)."
  - Now: "Each var has a comment block declaring its metadata via `@directive` comments (B-020 in `docs/spec.md`) and explaining where to find or generate the value. Both `bootstrap.sh` and `check-env.sh` read the same shared parser (`templates/scripts/_env-schema-parse.sh`) — the directives are the contract, not the prose."
- **Code-block example** replaced. Was a pre-@directive layout with prose `Optional:` line + `OPTIONAL_VAR=`. Now uses `@directive`-annotated vars: `VAR_NAME` shows `@description` + `@required`; `OPTIONAL_VAR` shows `@description` + `@optional` + `@validator`. Examples are vendor-neutral per B-019 — "BotFather → /newbot" Telegram example dropped, replaced with "service admin console → API keys" generic placeholder.
- **Closing sentence added** listing recognized directives (`@description` / `@required` / `@optional` / `@default` / `@validator` / `@sensitive`), noting that free-text comments without `@` are shown in prompts but not parsed, the default-if-neither-given convention (`@required`), and a pointer to B-020 for full vocabulary + parsing rules.

### What didn't change

- **No spec changes.** B-020 already names the `@directive` contract; this commit brings WORKFLOW.md into compliance with the already-frozen behavior.
- **No script changes.** `bootstrap.sh` + `check-env.sh` + `_env-schema-parse.sh` already work correctly (per v1.14.0–v1.14.1).
- **No `templates/.env.example` changes.** The ship file already uses `@directive` per v1.14.0 (B-020). The doc inconsistency was only in the WORKFLOW.md description — not in the actual artifact consumers `sed` and `bootstrap.sh` reads.

### Verified

- All three linters green: C4 rule-consistency, C2 doc-references (74 links across 24 files), C3 placeholders (11 files clean).
- Smoke test passes end-to-end.

### Reviewer credit

Caught by the external reviewer on PR #2 — the propose-and-confirm gate's review-out-of-band model worked as designed (independence beats deepening per B-010). All 12 other commits in `main..HEAD` reviewed cleanly with no Strong or Nit findings.

### Next

- PR #2 auto-updates with this commit. Reviewer can re-walk `97dbe67..HEAD` (or just the new fix commit) to confirm the Block clears. After the PR is clean, user `gogogo!`s a merge proposal.

## v1.26.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.26.0. **Final commit of the PROJECT_STARTER.md split sequence (3 of 3).** Extracts `BOOTSTRAP.md` and reduces PROJECT_STARTER.md to a thin index. The split sequence that started at v1.22.0 is complete: from a single 1121-line monolith to a thin 75-line index pointing at 5 focused companion files.

### What shipped

A new `BOOTSTRAP.md` (~250 lines) at meta-repo root containing:

- The "About this kit" scope statement (was `§0.1 Current scope`).
- A "Reading order" guide (was `§0.2`, now adapted to point at BOOTSTRAP.md itself as the starting point).
- The complete Bootstrap checklist (was `§1.1`–`§1.10`): pick names, init git, copy templates, initial VERSION, GitHub repo, branch protection, repo merge settings, auto-memory seed, first commit, verify.
- The "Decisions to answer before writing feature code" Q&A list (was `§5.1`–`§5.10`): stack, process model, database, hosting, backups, module layout, CI strategy, secrets store, observability, deploy frequency.

Section numbers inside BOOTSTRAP.md are dropped — top-level concepts get `##` headings, subsections get `###`. Section-anchored internal cross-references updated: `§2 Process` references retargeted to `WORKFLOW.md`; `§10 auto-memory seed` reference retargeted to "WORKFLOW.md → Recommended auto-memory seed"; `§1.6 branch protection` cross-reference within BOOTSTRAP.md changed to "Branch protection on `main`" by-name reference (same file).

### PROJECT_STARTER.md changes

Drops from 436 lines to 75 lines. All stub-pointer sections from earlier split commits (`## 2.` through `## 14.`) are gone — they were intermediate state. The new structure is purely:

- Title + Template version + Last updated metadata
- One-paragraph intro explaining what the kit is + thin-index purpose
- A 5-row Docs table linking the companion files (BOOTSTRAP / WORKFLOW / TEMPLATE_INVENTORY / DEPLOY_BASELINE / HARNESS_QUIRKS) with one-line "read when" guidance per row
- A short pointer paragraph naming `docs/spec.md`, `CHANGELOG.md`, and `templates/`
- A reference to the export script's `ROOT_DOCS` array (the coordination mechanism)
- The Template changelog table at the tail (the per-version diary of THIS doc per B-002; gains the v1.26.0 row)

§8 Audit trail is removed entirely. Its content was either redundant (Decision log already lives in `docs/spec.md`, CHANGELOG already documents version diary, auto-memory conventions already in WORKFLOW.md's "Recommended auto-memory seed" section) or recoverable from git history (specifically the `gh pr list --search <sha>` commit-to-PR mapping tip from pre-v1.26.0 §8.1, retained in this CHANGELOG entry for findability).

### Linter + tooling coordination

- **`scripts/export-starter.sh`** — `ROOT_DOCS` array grows from 5 entries to 6 (adds `"BOOTSTRAP.md"`). Archive now ships 6 root docs alongside flattened templates contents.
- **`scripts/check-doc-references.sh`** — `VIRTUAL_TEMPLATES_FILES` mirrors the addition (6 entries). Keeps the two arrays in sync per B-025's coordination requirement.
- **`scripts/check-rule-consistency.sh`** — unchanged (`FILES` array still targets `WORKFLOW.md` first; C4 regions don't move in this commit).

### Cross-reference updates

- **`README.md`** — three sites retargeted from `PROJECT_STARTER.md` section anchors to `BOOTSTRAP.md`:
  - Top of file: "Current shipped scope" link → `BOOTSTRAP.md` (was `PROJECT_STARTER.md §0.1`).
  - Quickstart paragraph: "Then follow [...]" → `BOOTSTRAP.md` (was `PROJECT_STARTER.md §1` "Bootstrap checklist").
  - Docs table: gains a `BOOTSTRAP.md` row between PROJECT_STARTER.md and WORKFLOW.md.
  - Known Limitations: the "PROJECT_STARTER.md split is in progress" bullet is removed entirely — split sequence complete, no longer a limitation.
- **All `PROJECT_STARTER.md §X` URL anchors in the docs are now non-functional** (the §-numbered sections don't exist anymore). The doc-reference linter doesn't flag this because it only checks file existence, not anchor presence — file targets all still resolve. Section-anchored deep links from outside the repo (if any) would 404 to that anchor but render the thin index page; the page's docs table provides the redirect.

### Spec updates

- **B-025 Rule** rewritten to "v1.26.0, the meta-repo root ships PROJECT_STARTER.md (now a thin ~40-line index) plus five companion docs" and adds BOOTSTRAP.md as the final entry. The "PROJECT_STARTER.md retains §0 / §1 / §5 / §8 / Template changelog" sentence updates to "PROJECT_STARTER.md retains only the entry-point index + Template changelog tail" with an audit-trail note explaining §8's removal.
- **B-025 rationale** stub-pointer convention prose updated to "earlier intermediate-state stubs ... served their purpose during the split but are gone as of v1.26.0 — PROJECT_STARTER.md is now a clean thin index with a docs table replacing the §-numbered navigation." Version-number renumber note retained.
- **B-025 Rationale's "Stage in three commits"** bullet updates v1.26.0 description to past tense and notes the split sequence is complete.
- **B-025 Test field** tar-grep extended from 5-file to 6-file match (adds `BOOTSTRAP`); `wc -l PROJECT_STARTER.md` expected value updates from ~435 to ~75.
- **B-025 Status** updates to "frozen (v1.26.0 — all five planned companion files shipped: TEMPLATE_INVENTORY, DEPLOY_BASELINE, HARNESS_QUIRKS, WORKFLOW, BOOTSTRAP). The PROJECT_STARTER.md split sequence is complete."
- No new B blocks. No new D entries.

### What stays unchanged

- C4 linter REGIONS array (`gate-clause`, `proposal-format`, `bare-gogogo`) and its first FILES entry (`WORKFLOW.md`). The gate-rule machinery is untouched.
- B-001 / B-002 / B-027 / etc. — all unchanged. PROJECT_STARTER.md still has the template version line per B-002.
- The 5-step workflow, gate carve-outs, refuse-list, every other invariant.

### Verified

- All three linters green: C4 rule-consistency (3 regions byte-exact), C2 doc-references (74 links across 24 files), C3 placeholders (11 files clean — BOOTSTRAP.md adds a new file to the scope).
- Archive `tar -tzf` confirms BOOTSTRAP.md at the staged top level alongside the 5 existing root docs.
- Smoke test (template instantiates end-to-end) passes.

### Result of the split sequence (v1.22.0 → v1.26.0)

| Pre-split (PROJECT_STARTER.md monolith) | Post-split (5 companions + thin index) |
|---|---|
| 1 file, 1121 lines | 6 files, ~75 + 250 + 530 + ~115 + ~155 + ~70 = ~1195 lines total |
| All concerns in one place — navigation by `Ctrl-F` on section number | One file per concern — navigation by docs table at PROJECT_STARTER.md |
| Section numbers binding (§2 / §10 / etc.) | Concept names binding (`WORKFLOW.md` / "Recommended auto-memory seed") |
| Single-file source of truth for AI rule regions (C4 linter) | First C4 tier = `WORKFLOW.md` (retargeted v1.25.0) |

Total lines went up slightly (≈74 net) due to per-file preambles + duplicated metadata; that's the cost of focused docs. The payoff is each file fits the concern; updates touch only the relevant doc; reviewers can hold the whole thing in their head.

### Next

- No imminent roadmap commit. Possible follow-ups: bootstrap.sh placeholder substitution (the "Placeholder substitution is manual" item from README's earlier Known Limitations — removed in this release but the underlying gap remains); multi-preset architecture (D-009 roadmap item: Node/Go/no-runtime); product boundary statement (`docs/spec.md` open items). Wait for user direction.

## v1.25.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.25.0. **Extract `WORKFLOW.md` from PROJECT_STARTER.md** — the 2-of-3 commit of the original split sequence (third one is the BOOTSTRAP.md extraction queued as v1.26.0). The risky one: this is the commit that moves the C4-anchored rule regions, so the linter retarget had to land in the same commit.

### What shipped

A new top-level `WORKFLOW.md` (~530 lines) containing:

- The gate clause + proposal format + bare-gogogo handling (the three C4 byte-exact regions — moved with `§2.1`).
- The full self-check / refuse-list / allowed-without-gogogo content from `§2.1`.
- The 5-step atomic sequence, version-bump rule, branching, commit mechanics + message quality + template, PR open / review / address feedback / merge / cleanup / deploy timing / after-violation / phase frequency (was `§2.2`–`§2.13`).
- Conventions (was `§9.1`–`§9.5`): `.env.example` format, sensitive value handling, naming, comments in code, document boundary.
- Recommended auto-memory seed table (was `§10`).
- PR review heuristics (was `§11`) — output contract, Block/Strong/Nit rubric, don't-flag list, cross-cutting concerns.

Section numbers inside `WORKFLOW.md` are dropped (everything was renumbered to bare top-level `##` or `###` headings since the file is its own top-level concern now). Internal `§N.X` cross-references updated to either inline names ("see 'PR review heuristics' below") or explicit `PROJECT_STARTER.md` URL links where the target stayed in the index file.

### PROJECT_STARTER.md changes

Drops from 821 to 435 lines. The four extracted sections (§2, §9, §10, §11) become stub pointers preserving their `## N. <title>` headings + a one-line `**Moved to [WORKFLOW.md](WORKFLOW.md) in v1.25.0.**` line. Same pattern as v1.22.0's three stubs.

`§0.2 Reading order` rewritten: step 2 now says "Read [`WORKFLOW.md`](WORKFLOW.md) once" instead of "Read §2 once"; step 6 simplified to "§8 (audit trail + decision log) lives in this file"; the closing paragraph names both v1.22.0 + v1.25.0 split rounds and notes v1.26.0 as the final reduction to a thin index.

### Linter + tooling coordination (all in this commit)

- **`scripts/check-rule-consistency.sh`** — `FILES[0]` changes from `"PROJECT_STARTER.md"` to `"WORKFLOW.md"`. The C4 regions move with the content; the linter's first target follows. Verified byte-exact match across WORKFLOW.md / templates/CONTRIBUTING.md / templates/CLAUDE.md after the move. Header comment updated to name `WORKFLOW.md` with an audit-trail note about the pre-v1.25.0 state.
- **`scripts/export-starter.sh`** — `ROOT_DOCS` array grows from 4 entries to 5 (adds `"WORKFLOW.md"`). Archive now ships 5 root docs alongside flattened templates contents.
- **`scripts/check-doc-references.sh`** — `VIRTUAL_TEMPLATES_FILES` mirrors `ROOT_DOCS` (same addition). Future templates/-side links to `WORKFLOW.md` resolve correctly under the export-layout fallback.

### Cross-reference updates (outside the doc trio)

- **`CONTRIBUTING.md` (meta root)** — workflow pointer "Read `PROJECT_STARTER.md §2`" → "Read `WORKFLOW.md`"; doc tier description updated to name WORKFLOW.md as canonical with audit-trail note.
- **`templates/CONTRIBUTING.md`** canonical-scope marker — "live canonically in `PROJECT_STARTER.md §2`" → "live canonically in `WORKFLOW.md`" (twice, for rules-live-here and rule-statements-also-in-here).
- **`templates/CLAUDE.md`** canonical-scope marker — same retarget; "Editing any rule here means editing it in `CONTRIBUTING.md` + `PROJECT_STARTER.md §2` too" → "...in `CONTRIBUTING.md` + `WORKFLOW.md` too".
- **`README.md`** Known Limitations — updated to "four of five companion files ship at repo root"; lists WORKFLOW.md as the v1.25.0 addition. Docs table gains a WORKFLOW.md row between the PROJECT_STARTER.md row and the TEMPLATE_INVENTORY.md row.

### Spec updates

- **B-021 tier table** drops the `(post-split: WORKFLOW.md)` parenthetical from the first row's File column — the post-split state is now reality. First-row file becomes `WORKFLOW.md (was \`PROJECT_STARTER.md\` §2 before v1.25.0)`.
- **B-022 Rule** updated to name `WORKFLOW.md` as the first canonical-doc tier with an audit-trail note: "the first tier was `PROJECT_STARTER.md` §2 before v1.25.0's extraction into `WORKFLOW.md`."
- **B-025 status note** updated to "four of five planned files shipped"; rule body extended to name WORKFLOW.md with `extracted v1.25.0`; rationale section's "v1.22.1 handles WORKFLOW.md and the coordinated B-022 linter retarget" updated to past tense ("v1.25.0 handled..."); test field's tar-grep regex extended from 4-file to 5-file match (adds `WORKFLOW`); status updated to "frozen (v1.25.0 — four of five planned files shipped)"; will reach final state in v1.26.0.
- **B-025 audit-trail note** explains the v1.22.1 → v1.25.0 renumber: VERSION is monotonically increasing, so the originally-planned label of "v1.22.1" wasn't usable once v1.23/v1.24 intervened.

No new B blocks (this is execution of D-009's roadmap continuation under B-025's split framework).

### What's NOT in this commit (deliberately)

- §1 (Bootstrap checklist) and §5 (Decisions to answer) — both stay in PROJECT_STARTER.md until v1.26.0's BOOTSTRAP.md extraction.
- §8 (Audit trail) + Decision log + Template changelog — stay in PROJECT_STARTER.md (these are about THIS template's audit trail; not consumer-project content).
- New linter machinery — same three C4 regions, new file target, otherwise unchanged.

### Verified

- All three linters green: C4 rule-consistency (3 regions byte-exact across `WORKFLOW.md` / templates/CONTRIBUTING.md / templates/CLAUDE.md), C2 doc-references (74 links across 23 files, up from 66/22), C3 placeholders (10 files clean, up from 9).
- Smoke test passes (template instantiates end-to-end; archive now ships WORKFLOW.md alongside the other 4 root docs).
- Archive `tar -tzf` confirms WORKFLOW.md at the staged top level.

### Next

- **v1.26.0 (a future `gogogo!`-authorized proposal):** Extract `BOOTSTRAP.md` (§0 + §1 + §5). Reduce PROJECT_STARTER.md to a thin ~50-line index pointing at all 5 companion files. Final commit of the split sequence.

## v1.24.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.24.0. **Gate refinements (D-011): keep `gogogo!`, always-propose, multi-select.** Three changes to the v1.23.0 propose-and-confirm model, driven by user feedback after living with it for a day.

### What changed

**1. `gogogo!` stays.** Renaming to `go!` (3 chars) was considered and rejected — D-001's original analysis (false-positive risk on natural English: "let's go!", "ready, set, go!", "don't go!") still applies, and is in some ways more important under propose-and-confirm because the false-positive window is exactly "after a proposal, when the user types a negation containing the substring". The 4-char `gogo!` compromise was rejected too; the ergonomics gain (3 chars) wasn't worth the safety margin.

**2. Every assistant message ends with a concrete proposal.** Formalized as new **B-027**. The asymmetry that v1.23.0 introduced — user `gogogo!`s a single token, Claude does the work of articulating what — was being undermined whenever Claude ended a turn with a question ("what would you like next?"). User had to re-elicit a proposal, then `gogogo!`. Extra round-trip every time. Now: clarification turns end with "continue with [next queued item], or describe a different direction"; design-discussion turns end with "discuss further, or summarize this into a spec change"; the trailing proposal is always there, even if the proposal is "decide what to do next." The user can always `gogogo!` forward motion in one keystroke-worth.

**3. Multi-select syntax: `N1 N2 ... gogogo!`.** Numbered proposals now come in two flavors, distinguished by header:

- **`**Choose one:**`** — mutually exclusive alternatives. Only `N gogogo!` works. Multi-digit `N M gogogo!` is invalid → re-prompt.
- **`**Choose any (in order):**`** — independent options that can batch. `N gogogo!` picks one; `N1 N2 ... gogogo!` authorizes multiple in the typed order. Skipping is fine (`1 2 4 5 gogogo!` runs 1/2/4/5, skips 3).

User's insight that drove this design: **each authorized item was a concrete proposal Claude already surfaced and the user inspected.** That's the key difference from `gogogo!N` / autopilot pre-auth shapes (which were considered and rejected) — pre-auth weakens the v1.23.0 safety property by authorizing UNKNOWN future proposals; multi-select-of-already-surfaced-items doesn't. Multi-select is a strict extension of single-pick.

### Doc trio changes (byte-exact across PROJECT_STARTER.md §2.1 + templates/CONTRIBUTING.md + templates/CLAUDE.md)

- **`gate-clause` region** updated: condition (b) now allows whitespace-separated multi-digit selection; condition (a) requires the proposal to end with one of the canonical invitation lines.
- **`proposal-format` region** rewritten: grew from two invitation forms to three (Single suggestion / Choose one / Choose any (in order)); added the explicit "every assistant message ends with a concrete proposal" requirement.
- **`bare-gogogo` region** unchanged.

C4 linter `REGIONS` array unchanged (same three names; content differs). The linter passed byte-exact across all three files immediately after the edits.

### Supporting prose changes (each file's own)

- Self-check list extended from 4 steps to 5 — new step 4 catches multi-select-against-Choose-one. Decision-tree gains two new branches (multi-select against valid vs invalid form).
- Refuse-list table gains 2 new rows: "user multi-selected against my Choose-one list — close enough" and "I should answer this clarifying question without proposing anything" (both are wrong).
- Supporting paragraph after gate-clause mentions the safety property: multi-select is a STRICT extension because each item was already surfaced; doesn't pre-auth unknown proposals.

### Spec

- **B-026** content updated in place — rule condition (b) updated for multi-digit; proposal-format described as three forms; rationale gains v1.24.0 refinement note; test field adds three new manual checks (multi-select against "Choose any" works, multi-select against "Choose one" re-prompts, every assistant message ends with one of three canonical invitation lines).
- **B-027** added (frozen) — the always-end-with-proposal requirement. References D-011.
- **D-011** added — three-refinement decision with full Considered / Why / Failure-mode analysis. Includes the explicit rejection rationale for `go!`, `gogo!`, `gogogo!N`, and autopilot-mode shapes that were considered.

### What didn't change

- C4 linter REGIONS array (`gate-clause`, `proposal-format`, `bare-gogogo`) — same three regions, just different content.
- B-001 + B-011 + D-004 stay in historical-superseded (still superseded by B-026, not by B-027/D-011).
- The 5-step workflow shape, all carve-outs (memory + local-only settings), the refuse-list framing, the Karpathy standing rules, and every other invariant that's not directly about how proposals are surfaced.

### Failure modes

- **User multi-selects against a "Choose one:" proposal.** Mitigation: my proposal explicitly labels the form; multi-select against "Choose one:" is invalid → re-prompt.
- **I forget to label the form** and the list is ambiguous. Caught at user-inspection time; user can reject. Future improvement noted in B-022 for the linter: extend C4 to verify "Choose..." headers use one of the two canonical forms.
- **I end a turn without a proposal.** Caught at session review. The C4 linter only enforces the canonical region text, not at-message-end usage. Automating the at-message-end check via transcript scanning is possible but not currently shipped.

### Verified

- All three linters green: C4 rule-consistency (3 regions byte-exact), C2 doc-references, C3 placeholders.
- No shipped-file changes; smoke test irrelevant for this commit.

### Next

- **v1.22.1 (a future `gogogo!`-authorized proposal):** Extract `WORKFLOW.md` from `PROJECT_STARTER.md` §2 + §9 + §10 + §11. Coordinates with the C4 linter's `FILES` array (target shifts from `PROJECT_STARTER.md` to `WORKFLOW.md`). Updates B-021's tier table to drop the `(post-split: WORKFLOW.md)` parenthetical. Adds `WORKFLOW.md` to `ROOT_DOCS` + `VIRTUAL_TEMPLATES_FILES`. This is the queued 2 of 3 from the PROJECT_STARTER.md split sequence.

## v1.23.1 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.23.1. **Sweep stale verb references left over from v1.23.0.** Pure doc cleanup — no rule changes, no spec changes. The v1.23.0 CHANGELOG entry explicitly announced this as the v1.23.1 follow-up.

### What was swept (6 files)

- **`templates/CONTRIBUTING.md`**:
  - Cheat-sheet table rows 14-15: `User says \`PR gogogo!\` / \`ready gogogo!\`` → `User \`gogogo!\`s a PR-open proposal`; `User says \`merge gogogo!\`` → `User \`gogogo!\`s a merge proposal`.
  - TL;DR sequence (lines 44-51): each item references verbs (`<verb> gogogo!`, `code gogogo!` + `feat/fix/chore/...`, `PR gogogo!`, `merge gogogo!`, `deploy gogogo!`); rewritten to propose-and-confirm phrasing. Item 2 now reads "No state-mutating action unless Claude's immediately preceding message contained a concrete proposal AND the user's current message contains `gogogo!` (or `N gogogo!` for a numbered choice). The proposal IS the contract — specific files, specific commands, specific commits. Bare `gogogo!` without a preceding proposal is invalid — Claude must ask for clarification."
  - Review section (lines 129, 131, 136): "Claude opens the PR on `PR gogogo!`" → "Claude opens the PR after a `gogogo!`-authorized PR-open proposal"; "Workflow after `PR gogogo!`" → "Workflow after the PR is opened"; "no `review gogogo!` verb" → "no review proposal flow"; "more `<verb> gogogo!`s" → "more `gogogo!`-authorized commits".
  - Canonical-scope marker (line 5): "the *why* behind the gate, the verbs, the 5-step structure" → "the *why* behind the gate, the propose-and-confirm semantics, the 5-step structure"; rule-statement list "(verb table, gate clause, bare-gogogo prompt, allowed-without-gate list, refuse-list)" → "(gate clause, proposal format, bare-gogogo prompt, allowed-without-gate list, refuse-list)"; C4 linter note "Codex plan Phase 3 #3, pending" → "`scripts/check-rule-consistency.sh`" (the linter has shipped since v1.19.0).
- **`templates/docs/pr_review_instructions.md`** line 5: "Claude opens the PR (`PR gogogo!`)" → "Claude opens the PR after a `gogogo!`-authorized PR-open proposal".
- **`PROJECT_STARTER.md`** §2 canonical-scope marker (line 193, the line just BEFORE the rewritten §2.1 — the gate region itself was rewritten in v1.23.0, but the preceding scope marker still carried verb-era prose): "gate semantics, action verbs, 5-step structure" → "gate semantics, propose-and-confirm contract, 5-step structure"; "(verb table, gate clause, ...)" → "(gate clause, proposal format, ...)"; "C4 consistency linter (Codex Phase 3 #3, pending)" → "C4 consistency linter (`scripts/check-rule-consistency.sh`)".
- **`CONTRIBUTING.md`** (meta root): line 7 "(gate, action verbs, 5-step, ...)" → "(the propose-and-confirm `gogogo!` gate, 5-step, ...)"; line 25 "C4 consistency linter (Codex plan Phase 3 #3, pending)" → "C4 consistency linter (`scripts/check-rule-consistency.sh`)".
- **`README.md`** two-layer table (line 13): "`gogogo!` passphrase gate + action-verb workflow, 5-step atomic..." → "`gogogo!` passphrase gate with propose-and-confirm semantics (Claude proposes concretely, user `gogogo!`s the proposal), 5-step atomic...".
- **`docs/spec.md`** B-010 Rule field (line 57): "no skill, no Makefile target, no verb, no reminder" → "no skill, no Makefile target, no review-specific proposal flow, no reminder"; "After `PR gogogo!`, the user opens whichever reviewer..." → "After Claude opens the PR (per a `gogogo!`-authorized PR-open proposal), the user opens whichever reviewer...". B-010's rule itself (PR review is out-of-band and reviewer-agnostic) is unchanged — only the prose mentions of a now-defunct verb concept.

### What stays untouched (intentional audit trail)

- **`CHANGELOG.md`** rows for v1.0 through v1.22.0 — all historical changelog entries describing how the project evolved through the verb era. Past-tense by construction.
- **Template-changelog rows in `PROJECT_STARTER.md`** for past versions — same.
- **`docs/spec.md` historical-superseded section** (B-001, B-006, B-007, B-008, B-009, B-011, B-013, B-018) — each block is preserved as the rule that WAS in force at some prior version, with a supersession status note. Modifying their content would corrupt the audit trail.
- **`docs/spec.md` decision-log Chose/Considered/Why fields** for D-001 through D-009 — past decisions are preserved verbatim (per the decision-log convention at the top of the section: "Decisions live forever in the repo"). D-004's status note at the top points at D-010; the original Chose/Considered/Why stays as the historical record.
- **Active block content in B-021 / B-022 / B-026 / D-010** that legitimately describes the v1.23.0 transition (e.g. "The `verb-table` region was retired in v1.23.0 when B-026 replaced the verb-prefix gate model") — this is current-state context, not stale prose. The references to "verbs" / "verb table" / "action verb" in these blocks are about the model being SUPERSEDED, not the current one.

### What's NOT in this commit (deliberately)

- No spec changes — no new B blocks, no decision-log entries. The rules from v1.23.0 are unchanged; only prose that hadn't caught up gets the update.
- No changes to the linter scripts or CI wiring.
- No structural reorganization (the `PROJECT_STARTER.md` split sequence continues separately at v1.22.1 / v1.22.2 for WORKFLOW.md and BOOTSTRAP.md).

### Verified locally

- All three linters green: C4 rule-consistency (3 regions byte-exact across the doc trio — unchanged from v1.23.0), C2 doc-references (links still resolve), C3 placeholders (no canonical placeholders leaked into prose).

### Next

- **v1.22.1 (`refactor gogogo!`):** Extract `WORKFLOW.md` from `PROJECT_STARTER.md` §2 + §9 + §10 + §11. Coordinates with the C4 linter's `FILES` array (target shifts from `PROJECT_STARTER.md` to `WORKFLOW.md`). Updates B-021's tier table to drop the `(post-split: WORKFLOW.md)` parenthetical. Adds `WORKFLOW.md` to `ROOT_DOCS` + `VIRTUAL_TEMPLATES_FILES`. This is the queued 2 of 3 from the PROJECT_STARTER.md split sequence.

## v1.23.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.23.0. **Gate model rewrite — most invasive change in this project's history.** The verb-prefix gate (`feat gogogo!`, `commit gogogo!`, `merge gogogo!`, etc.) is replaced by propose-and-confirm. Triggered by user feedback that the verb system put cognitive burden on the user (remember nine verbs, remember mapping) while only encoding action TYPE, not action SCOPE — a `commit gogogo!` could commit anything Claude had staged. The new model inverts that.

### The new gate (B-026)

> No state-mutating action proceeds unless ALL of: (a) Claude's immediately preceding assistant message contained a concrete proposal — single suggestion or numbered list of choices, with specific files / commands / commits named, not vague phrasing; (b) the user's CURRENT message contains the literal substring `gogogo!`, optionally preceded by a digit selecting one option from a numbered list (e.g. `2 gogogo!`); (c) the action Claude takes is exactly what the proposal described — mid-execution deviation requires a new proposal.

What changes in practice:

- **No more verbs.** The action description lives in Claude's proposal in plain English. `feat gogogo!`, `commit gogogo!`, `PR gogogo!`, etc. all collapse into "Claude proposes the concrete plan, user `gogogo!`s." The workflows themselves (full 5-step, commit-only, PR open, merge, deploy, revert) still exist as action shapes — they're just named in the proposal text.
- **Multi-step ergonomics preserved.** A 5-step feature workflow is still authorized by one `gogogo!`. Claude enumerates the full plan in the proposal upfront (Step 1: spec; Step 2: bump+CHANGELOG; etc.) and one `gogogo!` confirms the whole plan. Same total typing as before; the verb is just gone.
- **Numbered choice for ambiguity.** When there are two-plus plausible paths, Claude presents a numbered list ending with `Type 1 gogogo! or 2 gogogo!`. The user selects with `N gogogo!` (or just `gogogo!` if only one path is offered).
- **Bare `gogogo!` without prior proposal** → reply *"I haven't proposed anything concrete yet. Describe what you'd like and I'll surface options."* This replaces today's "Which action? code / commit / PR / merge / deploy / revert?" prompt.
- **Conversation drift catches.** If Claude's last message was clarification rather than a fresh proposal, the next `gogogo!` does NOT authorize — Claude must re-propose. The "immediately preceding message" constraint in condition (a) is load-bearing for this.

### Canonical proposal format (B-026 + B-022)

The proposal format is byte-exact-matched across the doc trio by C4 linter region `proposal-format`:

- **Single suggestion** — a bold "Proposed: <action>" header, a concrete plan (specific files / commands / commits), and a final line inviting `gogogo!` to proceed.
- **Numbered choice** — a bold "Choose:" header, numbered options (each one concrete), and a final line inviting `N gogogo!` to pick option N.

Concrete means specific files, specific commands, specific commits — not "commit the changes." For multi-step actions, every step is enumerated.

### Failure-mode analysis (why this is safer, not just different)

- **D-004's original failure** ("agent picks wrong workflow on bare authorization") is preserved. Bare `gogogo!` is still invalid — the corrective surface just moves from a user-typed verb to a Claude-surfaced concrete proposal.
- **New failure mode the propose model PREVENTS:** "agent picks wrong file/scope under a correctly-formed verb." Verbs only encoded action TYPE; the proposal encodes everything down to the commit message.
- **New failure mode it could INTRODUCE:** "agent proposes vaguely (`commit the changes`), user `gogogo!`s, agent picks wrong scope." Mitigated by B-026 condition (a)'s explicit "concrete" requirement — vague proposals don't satisfy the gate, and the canonical `proposal-format` region makes "concrete" mechanically inspectable.
- **Another new failure mode it could INTRODUCE:** "user `gogogo!`s after long Q&A drift, expecting old proposal still valid." Mitigated by the IMMEDIATELY-PRECEDING-MESSAGE constraint — drift triggers re-propose, not action on stale plan.

### Files touched

- **`scripts/check-rule-consistency.sh`** REGIONS array: `verb-table` removed, `proposal-format` added. The three regions are now `gate-clause` + `proposal-format` + `bare-gogogo`.
- **`PROJECT_STARTER.md` §2** fully rewritten: new gate clause + new proposal-format section + new bare-gogogo handling + new self-check (4 steps instead of 3) + sweep of verb references in §2.2/§2.6/§2.7/§2.9. Refuse-list table gains two new rows ("Reality deviated mid-action" and "Proposal was several messages ago"). Allowed-without-gogogo list gains "proposing (the propose-then-wait pattern itself never requires `gogogo!`)."
- **`templates/CONTRIBUTING.md`** gate section fully rewritten to match — same three regions byte-exact, same self-check, same refuse-list updates. Surrounding prose framed as per-project operational.
- **`templates/CLAUDE.md`** gate section fully rewritten to match — same three regions byte-exact. The "Canonical scope" header marker updated to name proposal-format instead of verb-table in the duplicated-rule list. Surrounding prose framed as session-facing summary.
- **`docs/spec.md`** surgery: **B-001** and **B-011** moved to the historical-superseded section with `**Status:** superseded by B-026 (v1.23.0)` notes that preserve the original Rule/Rationale/Test for audit. **B-026** added as the new frozen gate rule. **D-004** marked superseded by D-010 with a status note at the top (original Chose/Considered/Why preserved). **D-010** added at the end of the decision log with the full failure-mode analysis. **B-021** content updated in place: the duplicated-rule-statement list now names `gate-clause` / `proposal-format` / `bare-gogogo`; the Test field switched from "manual until C4 linter ships" to "automated via B-022" (this should have happened in v1.19.0 but caught up here). **B-022** content updated in place: the three named regions and the addition/removal rules reflect the new set.

### What stays the same

- `gogogo!` is still the gate token. The literal-substring check (B-001 condition) survives as B-026 condition (b).
- Memory writes (`~/.claude/projects/.../memory/`) and `.claude/settings.local.json` remain carved out — no `gogogo!` needed.
- The refuse-list (rationalizations to refuse) still applies — `yes`, `do it`, "user is rushing", "auto mode says minimize interruptions" — all still NOT authorization.
- The 5-step workflow shape (spec → bump+CHANGELOG → code → commit+push → deploy) is unchanged. So are PR / merge / deploy / revert workflows. Only the triggering changed.
- Auto mode still does NOT override the gate.

### Spec

- **B-001** → moved to Historical blocks; superseded by B-026.
- **B-011** → moved to Historical blocks; superseded by B-026.
- **D-004** → status note added (superseded by D-010); original Chose/Considered/Why preserved for audit.
- **B-026** added (frozen) — the new gate rule + full rationale + failure-mode analysis.
- **D-010** added — the gate-model decision, including the failure-mode analysis at decision level (not just block level).
- **B-021** content updated in place — three-tier model's duplicated-rule list now names the new regions.
- **B-022** content updated in place — REGIONS array contents and the region-add/remove procedure.

### Next

- **v1.23.1 (`refactor gogogo!`):** Sweep remaining repo references to action verbs — CHANGELOG history is naturally preserved as audit trail (historical mentions stay), but any active doc that still describes the verb model gets updated. Likely candidates: README.md (if it mentions verbs), templates/README.md, templates/docs/*, this CHANGELOG entry's "Next" section becomes whatever's next on the roadmap (v1.22.1 WORKFLOW.md extraction, queued from the prior split sequence).

## v1.22.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.22.0. **First of three commits splitting `PROJECT_STARTER.md` (Codex Phase 4 #2).** Three companion docs shipped at meta-repo root; the remaining two (`WORKFLOW.md`, `BOOTSTRAP.md`) ship in v1.22.1 and v1.22.2.

### Why staged across three commits

The linter trio (B-022 / B-023 / B-024) shipped in v1.19.0–v1.21.0 was the gating prerequisite for this refactor. Splitting an 1100-line file five ways in a single commit is hard to review and easy to silently drop content from. Staging across three commits lets each commit be independently green:

- **v1.22.0 (this release):** extract three docs that don't touch any C4-linter anchored region (those live in §2). Lower coordination cost.
- **v1.22.1:** extract WORKFLOW.md (§2 + §9 + §10 + §11). Same commit retargets `scripts/check-rule-consistency.sh` `FILES` array from `PROJECT_STARTER.md` to `WORKFLOW.md` so the C4 linter's three rule regions follow the canonical content.
- **v1.22.2:** extract BOOTSTRAP.md (§0 + §1 + §5). Reduces PROJECT_STARTER.md to a thin ~50-line index.

### What shipped

- **`TEMPLATE_INVENTORY.md`** — extracted §3 (file/folder layout tree + folder ownership notes) and §4 (the `templates/` copy-paste reference table with placeholders per file). The table picked up a v1.14.1-era entry for `templates/scripts/_env-schema-parse.sh` (the shared `@directive` parser) that was missing pre-split, and the `.env.example` row gained a reference to B-020. Otherwise content is verbatim.
- **`DEPLOY_BASELINE.md`** — extracted §6 (VPS deploy: DNS / TLS / reverse proxy / service user / systemd / firewall), §7 (CI/CD baseline YAML template + auto-deploy deferred), and §13 (credential handling: never paste in chat / leak-handling protocol / Read+Edit tool-path / masking pattern / no-asking-in-chat). Subsections renumbered to bare headings (no §6.1 → §6.6 ladder) since they're top-level inside the new file. The reverse-proxy section's "§6.2" internal cross-reference rewrote to "TLS section above."
- **`HARNESS_QUIRKS.md`** — extracted §12 (harness quirks: permission gating / SSH gating / TTY-bound commands / `gh` CLI quirks / memory carve-out / branch protection vs. local merge / auto-mode-vs-gate) and §14 (`bootstrap.sh` design: five modes / migration via export+import / comment-block-per-var / optional-vs-required via `@directive` schema / sensitive-value masking / per-var `@validator` regex / input normalization / atomic save / no GUI). §14's "Optional vs required" and "Format validators" subsections were lightly updated in-line to reference B-020's `@directive` schema rather than the legacy prose-grep / hardcoded-regex behavior they superseded — the rest is verbatim.

### What stays in `PROJECT_STARTER.md`

§0 (How to use + scope), §1 (Bootstrap checklist), §2 (the workflow + gate — staying for v1.22.1), §5 (Decisions to answer — staying for v1.22.2), §8 (Audit trail + Decision log), §9 (Conventions — staying for v1.22.1), §10 (Memory seed — staying for v1.22.1), §11 (PR review heuristics — staying for v1.22.1), and the Template changelog tail. §0.2 Reading order rewritten to reference the three new files. Extracted sections retain their heading + a one-line `**Moved to [X.md](X.md) in v1.22.0.**` pointer so readers find the new location and section numbering stays stable across intermediate states.

### Export script + linter coordination

- **`scripts/export-starter.sh`** gained a `ROOT_DOCS` array (`PROJECT_STARTER.md`, `TEMPLATE_INVENTORY.md`, `DEPLOY_BASELINE.md`, `HARNESS_QUIRKS.md`). All four are copied into the archive stage alongside the flattened `templates/` contents, so PROJECT_STARTER.md's cross-links to its companion docs resolve in the consumer's extracted layout. Missing any of them is now a hard failure at export time.
- **`scripts/check-doc-references.sh`** `VIRTUAL_TEMPLATES_FILES` was extended from `[PROJECT_STARTER.md]` to all four root docs, keeping it in sync with `ROOT_DOCS`. The two arrays must always match; both files name each other in their comments. (No template-side links to the new docs exist today, but future ones will resolve correctly.)
- **`scripts/check-rule-consistency.sh`** unchanged in v1.22.0 — its `FILES` array still points at `PROJECT_STARTER.md` because §2 (the source of the three anchored rule regions) hasn't moved yet. v1.22.1 will retarget it to `WORKFLOW.md` in the same commit that moves the anchors.

### Spec

- **B-025** added (frozen) — captures the three-commit split rationale, stub-with-pointer convention, and the `ROOT_DOCS` / `VIRTUAL_TEMPLATES_FILES` coordination requirement.
- **B-015** archive-layout rule updated in place: described archive contents change from "PROJECT_STARTER.md + templates contents" to "`ROOT_DOCS` array + templates contents", with a note that adding a new root doc requires appending to both `ROOT_DOCS` AND `VIRTUAL_TEMPLATES_FILES` in the same commit. Pre-v1.22.0 archive shape (PROJECT_STARTER.md only at root) noted for audit trail.
- **B-023** doc-reference linter description updated to name all four entries currently in `VIRTUAL_TEMPLATES_FILES`.

### README

"Known limitations" section updated: the `PROJECT_STARTER.md` monolith bullet rewrites to describe split progress + remaining work; the drift-detection bullet rewrites to credit the now-shipped linter trio. Docs table gains rows for the three new files.

### Next

- **v1.22.1 (`refactor gogogo!`):** Extract `WORKFLOW.md` (from §2 + §9 + §10 + §11). Retarget B-022 C4 linter's `FILES` array. Update B-021's `(post-split: WORKFLOW.md)` parenthetical to past tense. Spec: update B-021 + B-022 in place.

## v1.21.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.21.0. **Codex Phase 8 #3 — placeholder linter.** Closes the third and final linter in the trio that gates the upcoming safe `PROJECT_STARTER.md` split.

### Ship `scripts/check-placeholders.sh` + CI wiring

The template's bootstrap surface defines a canonical set of placeholders that consumers `sed` away on first commit: `<package_name>` (lowercase, package import name); plus `<PACKAGE_NAME>` / `<PROJECT_NAME>` / `<PROJECT_SLUG>` / `<GITHUB_USER>` / `<HOST>` / `<DOMAIN>` / `<PROJECT_DESCRIPTION>` / `<COPYRIGHT_HOLDER>` / `<YEAR>` (the broader set). These belong in `templates/` files (where they're load-bearing) and in meta-repo `*.md` files only inside backticks (where they're documentation of the placeholder concept). What they must never be: out in plain prose of a meta-repo doc — that reads as "the docs shipped with TODO markers."

Until now, that invariant was held only by review attention. The new linter enforces it mechanically:

- **Scope.** Walks meta-repo `*.md` files only — `README.md`, `CONTRIBUTING.md`, `PROJECT_STARTER.md`, `CHANGELOG.md`, and `docs/*.md`. Excludes `templates/` (placeholders expected there) and the external Codex improvement plan (frozen content). Six files in total today.
- **Code-span / fenced-block stripping.** Reuses the same approach as the doc-reference linter (B-023): lines starting with three backticks toggle the fence state and fenced-block lines are emitted as blank lines (line numbers stay in sync with the source file); inline single-backtick spans are stripped before scanning. So a sentence that mentions `<package_name>` inside backticks stays fine — the writer is referencing the placeholder concept, not waiting for substitution.
- **Canonical-set only.** The linter checks the 10-item canonical set explicitly. Generic angle-bracket meta-syntax used elsewhere in prose (`<verb>`, `<file>`, `<region>`, `<X.Y.Z>`, etc.) is not in the set and is not flagged — the repo uses `<X>` as a general placeholder convention for many documentation purposes, only a subset of which are substitution placeholders.
- **Non-.md files NOT scanned.** Meta-repo `*.sh` / `*.py` / `*.toml` files do contain canonical placeholder strings in comments or docstrings (e.g. `scripts/check-doc-references.sh` mentions `<package_name>` in a comment describing what it parses), but those don't render to users and won't surprise a consumer. Markdown is the user-facing surface; that's where the invariant matters.
- **Output.** Clean: `OK: no canonical placeholders found in plain prose across 6 meta-repo files.` (exit 0). Failure: `<file>:<line> -> <placeholder>` per occurrence on stderr, followed by `FAIL: <N> canonical placeholder occurrence(s) leaked into plain prose across 6 meta-repo files.` (exit 1).
- **CI wiring.** `.github/workflows/template-self-test.yml` gains a `check-placeholders` step between `check-doc-references` (B-023) and the smoke test (B-014). Push or PR drift fails the build.

### The C-linter trio is now complete

This closes the trio of mechanical checks for canonical-doc invariants:

- **C4 — rule-consistency** (B-022, v1.19.0): the three deliberately-duplicated rule regions (gate clause, verb table, bare-gogogo prompt) stay byte-exact across `PROJECT_STARTER.md` / `templates/CONTRIBUTING.md` / `templates/CLAUDE.md`.
- **C2 — doc references** (B-023, v1.20.0): every `[label](target)` Markdown link target resolves to a shipped file or directory.
- **C3 — placeholders** (B-024, this release): no canonical substitution placeholder leaks into user-facing prose.

Together they make the upcoming `PROJECT_STARTER.md` split (Codex Phase 4 #2 — break the 1000-line monolith into `BOOTSTRAP.md` / `WORKFLOW.md` / `TEMPLATE_INVENTORY.md` / `DEPLOY_BASELINE.md` / `HARNESS_QUIRKS.md`) safe to do mechanically: file moves and reference rewrites can't silently break rule duplication, link resolution, or placeholder presentation without CI failing.

### Spec

- **B-024** added (frozen) — C3 placeholder linter contract: scope, canonical placeholder set, code-span handling, CI integration, error format.

### Next

- **v1.22.0 (`refactor gogogo!`):** Split `PROJECT_STARTER.md` (Codex Phase 4 #2). Five focused docs; PROJECT_STARTER.md becomes a thin index + canonical authoring source. The linter trio guards the move.

## v1.20.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.20.0. **Codex Phase 8 #2 — doc-reference linter.** Resolves B-016's "manual until C2 linter ships" caveat.

### Ship `scripts/check-doc-references.sh` + CI wiring

B-016 (v1.11.1) established the invariant that every live doc reference resolves to a shipped file or is an explicit example. Until now enforcement was a manual audit on each release-prep — fast to forget, easy to regress. Every prior rename or removal of a file (e.g. `request-codex-review` skill, `validators.sh` sidecar, `WEBHOOK_BASE_URL` env var) was one missed `grep` away from leaving a dangling `[..](..)` link somewhere in the docs.

The new linter resolves that:

- **Scope.** Walks every `*.md` file in the repo (excluding `.git/`). Extracts only Markdown link targets of the form `[label](target)` via an awk pattern that handles multiple links per line. Skips fenced code blocks entirely (lines starting with three backticks toggle the fence state) and strips inline single-backtick code spans before scanning, so docs that show the literal Markdown link syntax inside backticks (like this very entry) don't false-trigger. Skips `http://` / `https://` / `mailto:` / `tel:` / `data:` / `ftp://` URLs, anchor-only links (`#section`), autolinks (`<url>`), and empty targets. Strips a trailing `#anchor` or `?query` from the target before the existence check, so `PROJECT_STARTER.md#01-current-scope` is checked as `PROJECT_STARTER.md`. Strips optional Markdown link titles (`[label](path "Title")`). Existence is checked with `[ -e ]` so directory targets like `[templates/](templates/)` pass.
- **Resolution.** Relative targets resolve from the linking file's directory; absolute targets (starting `/`) from the repo root. Paths are normalized via `realpath -m --relative-to="$REPO_ROOT"` (no existence requirement during normalization).
- **Export-layout awareness.** Links inside `templates/` are authored against the consumer's project layout, where the export script flattens templates contents next to `PROJECT_STARTER.md`. To match that, the linter accepts targets that resolve to `templates/<f>` for any `<f>` in `VIRTUAL_TEMPLATES_FILES` (currently just `PROJECT_STARTER.md`) as long as `<f>` exists at meta-repo root. Without this rule, two existing valid links would false-positive: `templates/README.md:19 → PROJECT_STARTER.md` and `templates/docs/spec.md:13 → ../PROJECT_STARTER.md`. Updating the export script to promote additional files requires appending to this list.
- **Backtick paths are NOT linted.** A deliberate scope choice — the false-positive rate on backtick paths is high because much of the prose in `README.md` and `PROJECT_STARTER.md` describes the consumer's layout (`src/<package_name>/...`) or shows illustrative examples rather than this repo's actual files. Markdown link syntax has explicit semantic intent ("this is a navigable reference"), which gives a high signal-to-noise ratio.
- **Output.** On clean run: `OK: 50 Markdown link targets resolved across 19 files.` (exit 0). On any failure: one line per broken link as `<file>:<line> -> <target>  (resolved: <normalized>)` to stderr, followed by `FAIL: <N> broken doc reference(s) across 19 files (<scanned> links scanned).` (exit 1).
- **CI wiring.** `.github/workflows/template-self-test.yml` gains a `check-doc-references` step between the existing `check-rule-consistency` step and the smoke test. Push or PR drift fails the build.

### Spec

- **B-023** added (frozen) — C2 doc-reference linter contract: scope, resolution rules, export-layout awareness, CI integration, error format.
- **B-016** test method updated from manual `find` + grep to automated via B-023. Manual audit remains as backup for the "explicit example" / "placeholder" / "prescriptive recommendation" sub-categories that no machine check covers cleanly.

### Next

- **v1.21.0 (`feat gogogo!`):** Placeholder linter (Codex Phase 8 #3). Enumerates allowed placeholders (`<package_name>`, `<PROJECT_NAME>`, `<GITHUB_USER>`, `<HOST>`, `<DOMAIN>`, `<PROJECT_DESCRIPTION>`, `<COPYRIGHT_HOLDER>`, `<YEAR>`); fails CI on unresolved placeholders in meta-repo files (excluding `templates/`). Closes the linter trio that gates the safe `PROJECT_STARTER.md` split coming after.

## v1.19.0 — 2026-05-19

Mirrors `PROJECT_STARTER.md` template v1.19.0. **Codex Phase 8 #4 — consistency linter for canonical workflow phrases.** Resolves B-021's "manual until C4 linter ships" caveat.

### Ship `scripts/check-rule-consistency.sh` + CI wiring

B-021 (v1.18.0) made the three-tier doc redundancy load-bearing — rule statements (verb table, gate clause, bare-`gogogo!` prompt) are deliberately duplicated across `PROJECT_STARTER.md` §2 / `templates/CONTRIBUTING.md` / `templates/CLAUDE.md` as defensive AI-safety equipment. Without a mechanical check, one careless edit could silently drift the copies and reopen the failure mode B-021 was designed to prevent.

The new linter resolves that:

- **Anchors.** Each of the three canonical rule regions in each of the three files is bracketed by HTML-comment markers `<!-- C4:<region>:start --> ... <!-- C4:<region>:end -->`. HTML comments are invisible in rendered markdown so the source layout stays clean, but bash + awk can locate them trivially. Regions in v1.19.0: `gate-clause`, `verb-table`, `bare-gogogo`.
- **Linter.** `scripts/check-rule-consistency.sh` walks all three files for each region, extracts the content between matching anchors, and diffs every pair (against the first file as reference). Missing region in any file → fail with `ERROR: region '<name>' missing or empty in <file>`. Mismatched region → fail with a unified diff naming the two files and the drifted lines. Clean run prints `OK: canonical rule regions match across 3 files.` and exits 0.
- **CI wiring.** `.github/workflows/template-self-test.yml` gains a `check-rule-consistency` step that runs before the existing smoke test. Push or PR drift fails the build.

### Pre-linter alignment (same commit)

Byte-exact match required normalizing existing-but-divergent wording in the three files first:

- `templates/CLAUDE.md` gate clause: `**Never take any state-mutating action...**` → `**Do NOT take any state-mutating action...**` (matches the canonical wording already present in `PROJECT_STARTER.md` §2.1 and `templates/CONTRIBUTING.md`).
- `PROJECT_STARTER.md` §2.1 verb table: collapsed from 3 columns (Phrase / Action / Workflow) to the 2-column shared form (Phrase / Action) used by the other two tiers. The dropped Workflow column carried §-references (e.g. `5-step (§2.2)`, `§2.5 only`); those moved to a prose sentence immediately below the table so the operational detail isn't lost. Action wording also unified — `Full feature change` → `Full 5-step workflow (spec → bump+CHANGELOG → code → commit+push → deploy)`, etc.
- Bare-`gogogo!` prompt: unified across all three files to a standalone bold paragraph `**Bare `gogogo!` (no verb) is ambiguous** → reply *"Which action? code / commit / PR / merge / deploy / revert?"* and STOP. Review is out-of-band — no verb for it.` In `templates/CONTRIBUTING.md` and `PROJECT_STARTER.md` §2.1, the conflicting bullet in the existing self-check list (which had slightly different phrasing in each file) now reads `Bare `gogogo!` (no verb) → see the canonical prompt above.` — the self-check still walks the four outcomes but no longer duplicates the canonical wording.

### Adding regions in future versions

Append a `C4:<new-region>:start/end` pair (same canonical text in all three files) and add the region name to the linter's `REGIONS` array. No parser changes; the linter is region-name-agnostic.

### Spec

- **B-022** added (frozen) — C4 rule-consistency linter contract: anchor format, three regions, CI integration, drift behavior.

### Next

- **v1.20.0 (`feat gogogo!`):** Doc-reference linter (Codex Phase 8 #2). Parses `*.md` for local file references and verifies existence; closes the P1 #4 audit loop mechanically.

## v1.18.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.18.0. **Codex Phase 1 #1 — three-tier doc-canonical model with deliberate AI-safety redundancy.**

### Mark canonical scope across PROJECT_STARTER / CONTRIBUTING / CLAUDE; preserve protective rule duplication

The original Codex Phase 1 #1 framing was "choose one canonical source for workflow policy" (per the design proposal). User pushback caught a critical historical context I'd missed: *"we had 3 places to hold the rules, just because you were constantly missing them."* The triple-source layout wasn't accidental architecture debt — it was defensive redundancy added empirically after each observed AI failure (missed gate, wrong verb mapping, ignored bare-gogogo handling).

The refined framing: **one canonical source per concern, but rule statements stay deliberately duplicated for AI safety.** Three tiers:

- **`PROJECT_STARTER.md` §2** (or post-split `WORKFLOW.md`) — canonical for **core workflow rules + rationale + alternatives + design philosophy**. The "why" lives here exclusively.
- **`templates/CONTRIBUTING.md`** — canonical for **per-project operational concretization** (commands, sequences, per-stack version markers, deploy specifics). References PROJECT_STARTER for *why*. Carries rule statements inline as defensive redundancy.
- **`templates/CLAUDE.md`** — **session-facing summary** the AI loads every session. Carries gate clause, verb table, bare-gogogo prompt, allowed-without-gate list, refuse-list inline — **not as pointers** — because the AI needs them in working context to apply them. Stripping these to pointers was observed historically to cause failures.

Each of the three files now starts with an explicit `**Canonical scope:**` header marker declaring what it owns and naming the other tiers' canonical sources. Sections carrying duplicated rule statements are annotated as deliberate-redundancy with a "keep in sync" note.

**What's deduplicated (safe to remove):** rationale, "why we chose this," alternative-considered narrative, design philosophy. These live canonically in PROJECT_STARTER and are NOT repeated in CONTRIBUTING/CLAUDE.

**What stays duplicated (deliberate AI-safety equipment):** verb table; gate clause; bare-gogogo clarification prompt; allowed-without-`gogogo!` list; refuse-list (rationalizations to refuse); "phrases that look like authorization but aren't." All three files carry these verbatim.

### Sync mechanism

Manual until the C4 consistency linter ships (Codex Phase 3 #3 in current plan). The linter is now higher priority than the original ordering suggested — without it, the deliberate redundancy is one careless edit away from silently drifting. **Next planned commit: build the C4 linter (`feat gogogo!`).** Order reversed from my original "linter first" recommendation per user direction on this commit.

### Plus: thin root CONTRIBUTING.md for the meta repo

Until now we worked on `phoenixtemplate` (the meta repo) by reading `templates/CONTRIBUTING.md` mentally. Added a minimal root `CONTRIBUTING.md` (~30 lines) that points at `PROJECT_STARTER.md §2` for the canonical workflow + names meta-specific overrides (deploy is no-op per B-005; version markers are just `VERSION`; meta repo's CI is `.github/workflows/template-self-test.yml`, not `templates/.github/workflows/ci.yml`). The meta repo now follows its own published workflow honestly.

### Spec

- **B-021** added: three-tier doc-canonical model with deliberate AI-safety redundancy. Names the three tiers, the canonical scope of each, what's deduplicated vs what's deliberately duplicated, and the rationale (including the historical context that drove the original triple-source layout). Frozen. Test is manual until C4 linter ships.

### Next

- **v1.18.1 or v1.19.0 (`feat gogogo!`):** Build the C4 consistency linter (`scripts/check-rule-consistency.sh`). Checks verb table + gate clause + bare-gogogo prompt match across the three files. Wired into `.github/workflows/template-self-test.yml` as a second job.

## v1.17.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.17.0. **Codex Phase 1 #3 — first item of the doc-architecture refactor.**

### Split `docs/spec.md` into active + historical-superseded sections

`docs/spec.md` had grown to 295 lines mixing 14 active blocks with 6 superseded blocks in arbitrary file order (mostly chronological reverse). A reader trying to understand "what are the current rules?" had to filter superseded blocks out by eye on every visit. Codex Phase 1 #3 (renumbered from prior plan Phase 2 #3 in the most recent Codex plan refactor): "Keep active blocks in the main section. Move superseded blocks to a historical appendix or dedicated section. Keep the decision log as the durable audit trail."

New structure:

- **`## Frozen behavior`** — 14 active blocks in numerical order: B-001, B-002, B-003, B-004, B-005, B-010, B-011, B-012, B-014, B-015, B-016, B-017, B-019, B-020.
- **`## Decision log`** — 9 decisions in numerical order: D-001 through D-009. Decisions remain in this section regardless of supersession status (each superseded decision retains its full Chose/Considered/Why content plus a `Status:` line explaining what replaced it — same convention as before; no decision content moved).
- **`## Open project-level decisions`** — unchanged.
- **`## Historical blocks (superseded)`** — new appendix at end of file. 6 superseded blocks in numerical order: B-006, B-007, B-008, B-009, B-013, B-018. Block content is preserved verbatim; cross-references from active blocks ("Supersedes B-NNN") still resolve.

Zero content removed. Pure reorganization. Reader who wants current rules reads top of file and stops at "Open project-level decisions"; reader who wants audit trail or context for a supersession trail continues to the appendix.

### Templates skeleton updated

`templates/docs/spec.md` skeleton gains a third editing rule: "Once a Block is marked superseded, move it to a `## Historical blocks (superseded)` appendix at the bottom of this file in the same commit that supersedes it." Consumer projects starting from this skeleton follow the same convention.

### Spec

No new B block (organization change, not behavior). The convention itself is documented in `templates/docs/spec.md`'s editing rules.

### Next on Phase 1

- **Phase 1 #1** — canonical source for workflow policy choice. Architectural decision (PROJECT_STARTER.md vs templates/CONTRIBUTING.md as the canonical source). Needs a **design discussion turn** before code, same flow as Phase 3.
- **Phase 1 #2** — split PROJECT_STARTER.md into BOOTSTRAP / WORKFLOW / TEMPLATE_INVENTORY / DEPLOY_BASELINE / HARNESS_QUIRKS. Depends on Phase 1 #1's decision.
- **Phase 1 #4** — reduce duplication between PROJECT_STARTER / CONTRIBUTING / CLAUDE. Depends on Phase 1 #1's decision.

## v1.16.1 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.16.1. Patch — Codex Phase 5 #2 (Known Limitations), small README addition.

### Add Known Limitations section to README

Pairs with v1.16.0's quickstart README. Without an explicit limitations section, new visitors might assume the template is more polished than it is and hit surprises when first using it. Codex Phase 5 #2: "State explicitly what is still manual. State what is not yet generic or multi-preset. Users are not surprised by remaining edges."

Five concrete limitations, each with a one-paragraph explanation + link to the roadmap item where applicable:

1. **Placeholder substitution is manual** — `bootstrap.sh` only does `.env` credential prompting; placeholder substitution (`<package_name>` mv + sed across `.py`/`.toml`/`Makefile`/`.yml`/`.sh`/`.example`; plus `<PROJECT_NAME>`/`<GITHUB_USER>`/`<HOST>`/`<DOMAIN>` edits) is manual. Open item #3 (`scripts/new-project.sh`) addresses this.
2. **Single language preset** — Python/uv/FastAPI/VPS only. Multi-preset is roadmap per D-009.
3. **`PROJECT_STARTER.md` is a 1000+ line monolith** — split into focused docs is roadmap (open item #7 + Codex plan Phase 1).
4. **No automated drift detection** — doc references, placeholders, workflow-wording consistency manually audited today. Linters are roadmap (Codex plan Phase 3).
5. **Windows requires WSL** — `src/<package_name>/` directory has angle-bracket characters that aren't valid Windows filenames; bash scripts assume POSIX shell. Per D-009 target is Linux/VPS — Windows isn't a first-class target.

Section sits in README between Quickstart and Docs, with a pointer to `docs/spec.md` "Open project-level decisions" for the full roadmap so the README doesn't duplicate.

## v1.16.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.16.0. **First commit on new branch `improvements-2` after merging `improvements-1` (PR #1, v1.2.0–v1.15.0).**

### Add a repo-root README — first-contact quickstart (Codex Phase 5 #1)

Until now the repo had no `README.md` at root — GitHub's landing page showed an empty README slot and visitors had to open `PROJECT_STARTER.md` (~1000 lines) to figure out what the project even was. Per the refactored Codex improvement plan's Phase 5 #1: "New users do not need to reverse-engineer the repo from long docs."

Ships a ~250-word README covering:

- **What it is** (reusable bootstrap kit for Claude Code projects) + **who it's for**.
- **Current shipped scope** — explicitly Python/uv/FastAPI/VPS today per D-009; multi-preset is roadmap, not shipped.
- **What you get** — two-layer table separating the stack-agnostic process layer (gate, workflow, spec format, Karpathy rules, review rubric) from the Python preset (FastAPI app, tests, Makefile, CI, deploy script, env-bootstrap with `@directive` schema).
- **Quickstart commands** — `./scripts/export-starter.sh` + `tar -xzf --strip-components=1` + `chmod +x scripts/*.sh`, pointing at `PROJECT_STARTER.md §1` for the rest (placeholder substitution, `uv lock`, GitHub repo creation, etc.).
- **Docs table** linking PROJECT_STARTER, `docs/spec.md`, CHANGELOG, `docs/pr_review_instructions.md`.

Does NOT prominently feature `codex improvement plan.md` — the committed version in git is the v1.8.0 snapshot, which is now stale (Codex has refactored it twice locally; the latest 9.7KB / 300-line version lives in stash@{0} per the user's "no snapshot" decision). The plan file is internal working state, not a consumer-facing artifact.

### Next on Phase 5

- **v1.16.1 (`docs gogogo!`):** Phase 5 #2 — Known Limitations (section in README, or separate `LIMITATIONS.md` — small decision).

## v1.15.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.15.0. **Third and final commit implementing Codex Phase 3 (env metadata explicit). Phase 3 complete.**

### Kill `templates/scripts/validators.sh` — superseded by `@directive` system

`validators.sh` shipped in v1.12.0 as the deliberate extension point for project-specific validators (B-018). The `@directive` system shipped in v1.14.0–v1.14.1 (B-020) provides the same per-var validator extension point inline in `.env.example` via `@validator:` directives. Two mechanisms for the same job — exactly the kind of duplication the Codex plan kept warning against.

Removing the sidecar:

- **`templates/scripts/validators.sh`** deleted (`git rm`).
- **`templates/scripts/bootstrap.sh`** — the 9-line "Project-specific validators sidecar (deprecated)" block that sourced it is removed.

The v1.12.0 work isn't wasted — it was the right step at the time and shipped a working extension point. Just superseded by a cleaner unified mechanism three versions later. Spec churn matches the B-008 → B-009 → B-010 lineage from the review-flow saga.

### Breaking change

Consumers using `templates/scripts/validators.sh` to add project-specific validators must migrate those entries to `@validator:` directives in their `.env.example`. For example:

```sh
# in old validators.sh:
VALIDATORS[STRIPE_API_KEY]='^sk_(live|test)_[A-Za-z0-9]{24,}$'

# becomes, in .env.example:
# @description: Stripe API key
# @required
# @sensitive
# @validator: ^sk_(live|test)_[A-Za-z0-9]{24,}$
STRIPE_API_KEY=
```

Per the user's hard-cut decision in the Phase 3 design discussion.

### Spec

- **B-018** (validators.sh sidecar) flipped to **superseded by B-020**. Rationale: same job covered inline by `@validator:` directives; one mechanism is better than two.

### Phase 3 complete

- ✓ v1.14.0 — `.env.example` migrated to `@directive` format; B-020 draft.
- ✓ v1.14.1 — parser swap to directive-only via shared helper; B-020 frozen.
- ✓ v1.15.0 — kill `validators.sh`; B-018 superseded by B-020.

Per the updated codex plan execution order, next is Phase 2 (documentation architecture).

## v1.14.1 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.14.1. **Second of three commits implementing Codex Phase 3 (env metadata explicit).** Parser swap — hard cut from legacy prose-grep to `@directive`-only.

### Parser rewrite + shared helper

- **`templates/scripts/_env-schema-parse.sh`** (new — sourced helper, not invoked directly). Parses `.env.example`; populates global associative arrays `VARS`, `DESCRIPTIONS`, `DEFAULTS`, `VALIDATORS`, `IS_OPTIONAL`, `IS_SENSITIVE`, `COMMENTS`. Recognizes the six `@directive` types from B-020 (case-insensitive directive name to forgive typos like `@Optional`). Unknown `@`-prefixed directives emit a stderr warning and are ignored. Last-wins semantics on duplicate directives in the same var's block. Default-if-neither-`@required`-nor-`@optional`-given is `required`.
- **`templates/scripts/bootstrap.sh`** — sources the helper; the old SENSITIVE_RE constant, the hardcoded `VALIDATORS` array, and the ~30-line inline parser loop are all removed. `mask()` now uses `IS_SENSITIVE[var]` (populated by parser) instead of regex auto-detection. `prompt_var()` now shows the `@description` value prominently plus `(optional)` / `(sensitive)` flag annotations. The validators.sh sidecar source line is retained for this release (v1.15.0 removes it).
- **`templates/scripts/check-env.sh`** — sources the helper; the duplicated ~25-line parser loop is replaced with a 5-line iteration over `VARS` partitioning into `required`/`optional` based on `IS_OPTIONAL`. Rest of the script (compares against actual `.env`, reports missing required vars) is unchanged.

### Hard cut — breaking change for un-migrated consumers

A consumer whose `.env.example` still uses legacy prose ("Optional:" comments instead of `@optional` directives) will now have ALL vars marked required (no @optional → required by default). check-env.sh would refuse to pass. Migration is a one-time edit of `.env.example` to add `@required` / `@optional` / `@default` / `@validator` / `@sensitive` / `@description` directives per B-020. Per the user's hard-cut decision in the design discussion — accepted breaking change at this v1 development stage.

### Spec

- **B-020 promoted from `draft` to `frozen`** (per spec format rule: status promotion rides in the commit that adds the proving test). Test pointer updated to reflect new parser behavior; rule text gains the case-insensitivity + unknown-directive-warning + shared-helper detail.

### What v1.15.0 will do

Kill `templates/scripts/validators.sh` + remove the source-if-present block from bootstrap.sh; supersede B-018. Validator metadata now lives inline in `.env.example` via `@validator:` directives — the sidecar is redundant after v1.14.1.

## v1.14.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.14.0. **First of three commits implementing Codex Phase 3 (env metadata explicit).**

### Declare `.env.example` schema via `@directive` comments

Codex Phase 3.1/3.2/3.3: `bootstrap.sh` and `check-env.sh` previously inferred required vs. optional from English prose (case-insensitive grep for "Optional" in any preceding comment line). Fragile by construction — rewording broke the gate silently. Validators lived in a separate sidecar (`templates/scripts/validators.sh` from v1.12.0). The schema was split across two surfaces with two different mechanisms.

This release introduces `@directive` comments as the single explicit-metadata format for env vars. `.env.example` stays the source of truth (Phase 3.3 answered by format choice — no separate schema, no rendering layer):

```bash
# @description: Sentry DSN for error reporting
# @optional
# @sensitive
SENTRY_DSN=
```

Six directives cover everything `bootstrap.sh` + `check-env.sh` need: `@description`, `@required` / `@optional`, `@default`, `@validator`, `@sensitive`. Free-text comments still allowed for human context — bootstrap.sh shows them in prompts but doesn't parse them as metadata. See B-020 in `docs/spec.md` for the full vocabulary.

### Reorder vs. the design proposal

The design proposal sequenced this as commit-1 (parser learns directives) → commit-2 (migrate `.env.example`) → commit-3 (kill validators.sh). With "hard cut" decided, that creates a broken intermediate at commit-1 (parser only understands directives, but template still ships legacy `.env.example`). Reorder: **migrate data first, swap parser second.** Old parser still works on the migrated file because case-insensitive grep for "Optional" matches "@optional" in SENTRY_DSN's block — and no other vars or section headers contain the word "Optional" anywhere. Zero broken intermediate states.

### What this commit ships

- **`templates/.env.example`** rewritten in directive format. File header rewritten to NOT contain the word "optional" anywhere (would otherwise false-match the legacy parser's grep on subsequent vars). Each shipped placeholder var (`VAR_NAME`, `ANOTHER_VAR`, `DB_PATH`, `SENTRY_DSN`, `LOG_LEVEL`, `DEV_MODE`) carries explicit directives.
- **`docs/spec.md` B-020 added in `draft` status** — format defined + data migrated; parser doesn't yet enforce. Will promote to `frozen` in v1.14.1 when parser is rewritten directive-only.

### What the next two commits will do

- **v1.14.1 (`refactor`):** rewrite `bootstrap.sh` + `check-env.sh` to directive-only parsing. Hard cut — consumers with un-migrated legacy `.env.example` will need to migrate. B-020 promoted to `frozen`.
- **v1.15.0 (`refactor`):** kill `templates/scripts/validators.sh`. Supersede B-018. Validator metadata now lives inline in `.env.example` via `@validator:` directives — no second mechanism.

## v1.13.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.13.0.

### Audit source-project residue in active docs + scripts (Codex Phase 1.3)

Third and final item of Package B / Codex Phase 1 (de-personalize). The systematic sweep across PROJECT_STARTER.md, templates/README.md, templates/CONTRIBUTING.md, templates/CLAUDE.md, templates/docs/*, and templates/scripts/*.sh surfaced two categories of residue:

**Hardcoded source-project usernames** (`denisbalon/$PROJECT_SLUG` in 3 places in PROJECT_STARTER.md §1.5 + §1.6) — flagged in v1.11.1's A5 audit, deferred to Package B, now fixed. Parametrized to `<GITHUB_USER>/$PROJECT_SLUG` using the existing placeholder convention.

**Vendor-specific examples in supposedly-generic prose** (6 instances in PROJECT_STARTER.md):
- §2.4 branch-naming examples (`feat/click-receiver`, `fix/capi-retry-401`) → generic (`feat/api-handler`, `fix/auth-retry-401`)
- §2.5 commit-message examples (CAPI/Subscribe/phoenixbot) → generic equivalents
- §5.1 stack rationale: "excellent CAPI/Telegram tooling" → "mature async ecosystem and excellent webhook/API tooling"
- §6.1 DNS guidance: "DNS-only for Telegram webhooks" → reframed for "webhook receivers in general where the upstream is sensitive to TLS termination details"
- §8.2 sample CHANGELOG entry: "Add Telegram webhook receiver" → generic "Add webhook receiver"
- §11 cross-cutting concerns: Telegram `chat_join_request` example → explicitly labeled `**Example (Telegram bots):**`
- §13 credential-leak revoke example: "Meta Events Manager" → explicitly labeled `**Example:**`

**Webhook-shaped env var name** (`WEBHOOK_BASE_URL` in `templates/scripts/deploy.sh`) renamed to `SERVICE_URL`. The old name presumed the service was a webhook receiver — a Telegram-bot leftover from the source project. Service URL is generic.

### Breaking change

`WEBHOOK_BASE_URL` → `SERVICE_URL` in `templates/scripts/deploy.sh`. Any consumer with `WEBHOOK_BASE_URL` in their `.env` should rename it (the deploy will silently fall back to the `<DOMAIN>` placeholder otherwise). Acceptable per v1 development phase.

### Spec

- **B-019** added: active docs are vendor-neutral by default; vendor-specific guidance is explicitly labeled. Names the principle for `PROJECT_STARTER.md` + all `templates/**/*.md` + script env var names. Frozen. The future C4 consistency linter (Codex Phase 5.3) tests it automatically.
- **Open project-level decisions** — De-personalize item now **fully resolved** (menu header v1.11.2 + validators v1.12.0 + docs/scripts audit v1.13.0).

### Package B status

- ✓ 1.1 Menu-header (v1.11.2 / B-017)
- ✓ 1.2 Validators (v1.12.0 / B-018)
- ✓ 1.3 Doc + script audit (v1.13.0 / B-019)

Codex Phase 1 (de-personalize) is complete. Per the updated codex plan, next phase in execution order is Phase 3 (env metadata).

## v1.12.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.12.0.

### Strip vendor validators from `bootstrap.sh` core; ship `validators.sh` sidecar

Codex improvement-plan Phase 1.2 — second item of Package B / Phase 1 (de-personalize). `templates/scripts/bootstrap.sh` previously hardcoded eight validators in its `VALIDATORS` associative array, six of which were vendor-specific bake-ins from the source project: `TELEGRAM_BOT_TOKEN`, `TELEGRAM_WEBHOOK_SECRET`, `TELEGRAM_CHANNEL_ID`, `META_DEFAULT_PIXEL_ID`, `META_CAPI_TOKEN`, `KEITARO_POSTBACK_BASE`, `KEITARO_POSTBACK_KEY`, plus an application-shaped `WEBHOOK_BASE_URL`. A generic template that knows about Telegram tokens by default isn't actually generic — Codex Phase 1.2's acceptance criterion: "Project-specific validators live in a deliberate, documented layer."

**Approach (Option A from the design menu, plus the required extension point):** strip all vendor-specific entries from the core; ship a sourced sidecar at `templates/scripts/validators.sh` as the deliberate extension point.

- **`templates/scripts/bootstrap.sh` `VALIDATORS` array** now contains only `LOG_LEVEL` (log-level enum) and `DEV_MODE` (boolean) — both truly generic across any project.
- **`templates/scripts/validators.sh`** (new, ships as skeleton): consumers add their own project-specific validators here. The file is sourced from inside `bootstrap.sh`'s scope, so `VALIDATORS[FOO]='regex'` Just Works without modifying core. Ships with an explanatory header + commented-out example entries (`TELEGRAM_BOT_TOKEN`, `STRIPE_API_KEY`, `DATABASE_URL`) for guidance, plus an intentionally-empty active section. Consumers uncomment what applies to their project or add their own.
- **`templates/scripts/bootstrap.sh`** now `source`s `$ROOT/scripts/validators.sh` if it exists, immediately after declaring the generic `VALIDATORS` array. Sidecar mutations take effect for the rest of the script run.

**Breaking change.** Any consumer who relied on the hardcoded TELEGRAM/META/KEITARO validators will see them disappear; their `validators.sh` skeleton has the same patterns commented out — uncomment to restore. Compliant with the v1.8.0 product-identity decision (D-009): we're a Python/uv/FastAPI/VPS starter; vendor-specific validators were the wrong default.

### Spec

- **B-018** added: bootstrap.sh validators — generic core + project-specific sidecar. Frozen. Names the file, the sourcing mechanism, the contents of each layer.
- **Open project-level decisions** — de-personalize item updated: validators sub-item resolved; doc-residue audit (Codex Phase 1.3) still pending.

## v1.11.2 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.11.2. Patch — first item of Package B / Codex Phase 1 (de-personalize). Removes the most visible source-project leftover in the generic template.

### Fix

- **`templates/scripts/bootstrap.sh:200` menu header hardcoded `phoenixtgstat_bot`.** A consumer running the script saw the source-project's name in the credential-setup banner. Replaced with a derived value: `PROJECT_NAME=$(basename "$ROOT")` near the top of the script; menu header now reads `"  $PROJECT_NAME — credential setup"`. The header now correctly shows the consumer's actual project directory name.

### Spec

- **B-017** added: generic `templates/scripts/*` derive project context from `basename "$ROOT"` / env / placeholder; never hardcode source-project names. Frozen. Future C4 consistency linter (Codex Phase 5.3) makes this testable automatically. Audit-trail mentions of the source project's name in `CHANGELOG.md` / `PROJECT_STARTER.md` template-changelog are intentional provenance — excluded from the rule.
- **Open project-level decisions** — de-personalize item split into two sub-items: menu-header (resolved in this commit) + service-specific validators (Telegram/Meta/Keitaro regexes, still hardcoded — needs a design call before Phase 1.2 work begins).

## v1.11.1 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.11.1. Patch — A5 audit (Codex Phase 1.4) of every command / file path / filename mentioned across `PROJECT_STARTER.md`, `templates/README.md`, `templates/CONTRIBUTING.md`, `templates/CLAUDE.md`, `templates/docs/*.md` against the shipped tree.

### Audit findings

Surprisingly thin — most drift had already been caught by v1.7.1 (rubric-path fix), v1.9.0–v1.11.0 (shipping the missing preset + export-starter + smoke test which catches runtime breakage automatically). The systematic sweep surfaced **one real gap**, plus two items that belong to other packages.

### Real gap fixed

- **Missing `uv lock` step in PROJECT_STARTER §1 bootstrap.** CI (`templates/.github/workflows/ci.yml`, three jobs) and deploy (`templates/scripts/deploy.sh`) both use `uv sync --frozen`, which requires `uv.lock` to exist in the consumer's repo. But §1 never told the consumer to generate one. First push to a fresh repo → CI failure with "no lockfile" error. Fix: added a final sub-step to PROJECT_STARTER §1.3 (immediately after the placeholder-substitution paragraph): `uv lock && git add uv.lock` so the first commit includes a real lockfile. Placement matters — must happen AFTER substitution (otherwise the lockfile bakes in `<package_name>`) and BEFORE the first commit (so CI's `--frozen` succeeds on the very first push).

### Not gaps (verified intentional)

- All `request-codex-review` mentions are in the PROJECT_STARTER template-changelog table for v1.5.0/v1.5.1/v1.6.0 — historical audit trail per the supersede pattern, intentional.
- `docs/SPEC` in two rationalization tables (`templates/CONTRIBUTING.md`, `PROJECT_STARTER.md`) is informal English ("It's just a docs/SPEC tweak"), not a path.
- Memory-seed filenames (`architecture_decisions.md`, `gogogo_gate_workflow.md`, etc.) are prescriptive recommendations for the user's local `.claude/memory/` dir, not paths to shipped files.
- `findings.txt`, `review.md`, `Cargo.toml`, `package.json` are explicit illustrative examples (negative-example list / non-Python stack pointers).
- All `templates/scripts/*`, `templates/docs/*`, `templates/.claude/skills/spec-block/SKILL.md` paths resolve to shipped files.

### Deferred to other packages

- **`denisbalon/$PROJECT_SLUG` hardcoded** in PROJECT_STARTER §1.5 + §1.6 (3 places). Real personalization gap; belongs to Package B (Codex Phase 3 / open item #1 de-personalize).
- **`<package_name>` requires manual `mv` + `sed` substitution** until `scripts/bootstrap.sh` automates it. Belongs to Package B (bootstrap-substitution piece that pairs with B1/B2).

### Spec

- **B-016** added: invariant — every live doc reference resolves to a shipped file or is an explicit example. Frozen. Test is manual today; the future C2 doc-reference linter (Codex Phase 8.2) automates it. Smoke test (B-014) already catches the runtime subset of this invariant.

## v1.11.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.11.0.

### Template self-tests on CI (Codex Phase 8 — highest leverage after Phase 1)

The repo now proves end-to-end that the template instantiates and runs. Every push and PR against `main` exercises the full consumer flow: export-starter → tar extract → placeholder substitution → `uv sync` → `pytest` + `ruff check` + `mypy src`. Any breakage in template files, scripts, CI assumptions, or doc claims now fails CI and blocks the PR. Codex's improvement plan called this out as the single biggest leverage point: "Everything else gets easier once the template can prove it works."

- **`scripts/smoke-test.sh`** (new, repo root, executable): instantiates the template end-to-end into a tempdir. Substitutes the `<package_name>` placeholder via one `mv` + one `sed`. Runs the four tool checks (`uv sync`, `pytest`, `ruff check .`, `mypy src`) from the synthesized project. Fails loud on any step. Tempdir cleanup via `trap`. `PKG` env var overrides the default package name (`smoketest`).
- **`.github/workflows/template-self-test.yml`** (new — meta-repo's first CI workflow; consumer projects already have their own `templates/.github/workflows/ci.yml`): ubuntu-latest, `astral-sh/setup-uv@v3`, runs `./scripts/smoke-test.sh` on push + PR.

### Fix: `scripts/export-starter.sh` archive layout

The smoke test caught a real bug on its very first run: v1.10.0's `export-starter.sh` kept `templates/` nested as a subdirectory inside the archive. After `tar -xzf --strip-components=1`, the consumer ended up with `<root>/templates/scripts/` instead of `<root>/scripts/`, so PROJECT_STARTER.md §1.3's `chmod +x scripts/*.sh` immediately following the extract would fail. Fixed by changing `cp -R templates` to `cp -R templates/.` (trailing `/.` promotes contents instead of preserving the parent directory name). Same-day fix surfaced by the same-commit smoke test — exactly the drift-catching loop Codex's Phase 8 promises.

### Spec

- **B-014** added: template self-tests on every push + PR via meta-repo CI. Names `scripts/smoke-test.sh` + `.github/workflows/template-self-test.yml` + the four tool checks. Frozen.
- **B-015** added: corrected archive layout — `templates/` contents promoted to the archive root level (not kept nested). Supersedes B-013 with full rationale ("the full templates/ tree" wording was ambiguous; smoke test caught the gap). Frozen.
- **B-013** flipped to superseded by B-015.

## v1.10.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.10.0.

### Ship `scripts/export-starter.sh`

Codex's improvement-plan Phase 1.1 (and existing open item #4 / inventory item B4) — `PROJECT_STARTER.md §1.3` has recommended `./scripts/export-starter.sh` as "the quick path" since v1.1.1 (May 4), but the script never shipped. Running the recommended command produced "No such file or directory." The doc lied for two weeks.

This commit ships the script:

- **`scripts/export-starter.sh`** (new, repo root — meta-script, not a consumer template). Reads `VERSION`. Writes `~/Downloads/project-starter-v<VERSION>-<YYYY-MM-DD>.tar.gz` (always) and `~/Downloads/project-starter-v<VERSION>-<YYYY-MM-DD>.zip` (only when `zip` is installed — graceful skip with a message otherwise, matching the v1.1.3 caveat already documented in the template-changelog table). Archive contains a top-level `project-starter-v<VERSION>-<YYYY-MM-DD>/` directory with `PROJECT_STARTER.md` + the full `templates/` tree, so consumers can `tar -xzf ... --strip-components=1` directly into a new project per §1.3. Output dir overridable via `OUT_DIR` env var (default `~/Downloads`, auto-created). Fails loud if source artifacts are missing; cleans up tempdir on exit via `trap`.

Verified by running the script during this commit cycle: produced a 25KB tar.gz containing the expected file tree.

### Spec

- **B-013** added: names the script's contract (output path, archive layout, optional zip, OUT_DIR override, failure semantics). Frozen. No D entry — the script's existence was always planned; this just makes the doc honest.
- **Open project-level decisions** — item #4 (the missing export script) **resolved** by this commit.

## v1.9.1 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.9.1. Patch — fixes the deploy cleanliness check Codex flagged at improvement-plan Phase 1.3.

### Fix

- **`templates/scripts/deploy.sh` cleanliness check was incomplete.** The previous `git diff --quiet --exit-code` only detected unstaged changes against the working tree. It missed: (a) staged-but-uncommitted edits (`git diff --cached`), and (b) untracked files (`git ls-files --others --exclude-standard`). Either could ship a surprise — a half-staged refactor not yet committed, or a brand-new module the dev forgot to `git add`. Replaced the single check with three checks (unstaged, staged, untracked), each reported separately when the tree is dirty. The `--dirty` override still works. Untracked is intentionally part of the gate (catches forgotten-to-add files in `src/`) but respects `.gitignore` via `--exclude-standard` so locally ignored paths like `.env` don't block. Script header comment now documents the policy explicitly.

## v1.9.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.9.0.

### Ship the minimal runnable Python/uv/FastAPI preset

Codex's improvement-plan Phase 1.2 (and existing open item #6) flagged that `templates/Makefile` references `<package_name>.app:app`, CI runs `mypy src`, and `scripts/deploy.sh` rsyncs `src/` + curls `/healthz` — but none of those files ship in `templates/`. The template claimed to be runnable; in practice the consumer had to invent the scaffolding themselves. This release closes that gap.

Files added under `templates/`:

- **`pyproject.toml`** — FastAPI + uvicorn runtime; pytest + httpx + ruff + mypy dev via PEP 735 `[dependency-groups]` so default `uv sync --frozen` picks them up (matches the existing CI workflow as-is); hatchling build-backend; tool config for ruff (`E,F,W,I,B,UP,RUF`, line 100, py312), mypy (`strict`, `files = ["src"]`), pytest (`testpaths = ["tests"]`).
- **`src/<package_name>/__init__.py`** — package init with `__version__ = "0.1.0"`.
- **`src/<package_name>/app.py`** — minimal FastAPI app exposing `/healthz` (the endpoint `scripts/deploy.sh` already curls for its post-deploy healthcheck).
- **`tests/__init__.py`** — empty package marker.
- **`tests/test_smoke.py`** — FastAPI `TestClient` smoke test asserting `/healthz` returns 200 / `{"status": "ok"}`.
- **`LICENSE`** — MIT with `<COPYRIGHT_HOLDER>` + `<YEAR>` placeholders.

### Placeholder convention

Single `<package_name>` literal everywhere — including the `src/<package_name>/` directory name itself. Bootstrap substitution is one mv + one sed:

```sh
mv templates/src/<package_name> templates/src/<actual_name>
find templates -type f \( -name '*.py' -o -name '*.toml' -o -name 'Makefile' -o -name '*.yml' -o -name '*.sh' -o -name '*.example' \) -exec sed -i 's/<package_name>/<actual_name>/g' {} +
```

(Today this is manual; automating it in `scripts/bootstrap.sh` is a follow-up open item that pairs with B1/B2 of the Codex plan.)

### Spec

- **B-012** added: `templates/` ships a minimal runnable Python/uv/FastAPI preset. Names the shipped files + the substitution convention + the healthcheck/import-path alignment with Makefile/CI/deploy.sh. Frozen. Decision: D-009.
- **Open project-level decisions** — item 6 ("Add language-preset skeletons. Missing pyproject.toml, src/<package>/, tests/, LICENSE. CI assumes they exist.") is now **resolved** by this commit; removing from the open list and noting in CHANGELOG.

## v1.8.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.8.0.

### Declare product identity: Python/uv/FastAPI/VPS starter (now) + multi-preset (roadmap)

Codex's `codex improvement plan.md` flagged the gap at Phase 2/12: top-level docs claim "project-agnostic" but `templates/Makefile` invokes `uv run uvicorn`, CI assumes `pyproject.toml` + `src/<package>/`, `scripts/deploy.sh` is VPS-shaped. Claiming agnostic without shipping presets is dishonest by construction.

This release picks the honest near-term framing (Codex's Phase 12 Option A): **this repo is a Python/uv/FastAPI/VPS starter today.** The stack-agnostic parts (bootstrap process, `gogogo!` gate, 5-step workflow, spec-block format, Karpathy rules, reviewer-agnostic PR rubric) apply to any project. The Python-shaped parts (language preset, Makefile, CI, deploy) are honestly named. Multi-preset support is on the roadmap (D-009) — when it lands, the agnostic claim becomes true and gets re-asserted.

No templates change. No shipped code changes. Only framing.

- **`PROJECT_STARTER.md`** top section reframed: drop the "This document is project-agnostic" line; replace with an honest paragraph naming the current shipped scope (Python/uv/FastAPI/VPS) and what's stack-agnostic vs. Python-specific. New `### 0.1 Current scope` subsection makes the boundary explicit.
- **`docs/spec.md`** — new D-009 captures the decision and the considered alternatives (ship Python-only honest; build multi-preset before next release; keep claiming agnostic).
- **"Open project-level decisions"** — stack-agnostic-restructure item tagged "roadmap per D-009" so it stays on radar but is no longer treated as a near-term gap.

## v1.7.1 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.7.1. Patch — three doc-consistency fixes surfaced by Codex's review of PR #1 (the first real exercise of the v1.7.0 reviewer-agnostic flow, dogfooded on this very branch).

### Fixes

- **`templates/docs/pr_review_instructions.md` hardcoded `gh api` as the only transport.** The output-contract section said "posted via `gh api`" and gave `gh api -X POST` as the only examples, but `PROJECT_STARTER.md §11`, `templates/CONTRIBUTING.md §4`, and the canonical rule in B-010 all describe two paths (gh + native PR integration). Updated the rubric file to match: posted via `gh api` (or the reviewer's native PR-comment integration), with the `gh api` commands re-framed as concrete examples for that path rather than the only valid mechanism. (Codex Block on commit `0e4bcf3` — finding still surviving in the v1.7.0 final state.)
- **`templates/CONTRIBUTING.md §4` allowed a third transport path B-010 doesn't sanction.** v1.7.0 added "or by the user copy-pasting" to the contract phrasing — but B-010 freezes the path as "the reviewer posts comments via `gh` (or its native PR integration) directly." Copy-paste isn't on the sanctioned list; removed. Three doc sources now describe the transport identically. (Codex Block on commit `bbe9013`.)
- **Self-review rubric path was ambiguous on this meta-repo.** `PROJECT_STARTER.md §2.7` tells reviewers to "point it at `docs/pr_review_instructions.md`" — works for consuming projects (where the template gets copied into `docs/`), but this repo ships the rubric only at `templates/docs/pr_review_instructions.md`. Added a one-line pointer file at `docs/pr_review_instructions.md` (repo root) so the self-review path resolves correctly without duplicating content. (Codex Strong on commit `bbe9013`.)

### Process win

Second end-to-end test of the local Codex CLI review path — this time against the v1.7.0 branch with the reviewer-agnostic flow live. Codex posted 7 per-commit comments (clean commits explicitly tagged "No findings on `<sha>`") + 1 overall summary, exactly per the contract `docs/pr_review_instructions.md` mandates. Found three real inconsistencies on the first run — same pattern as the v1.5.0 → v1.5.1 cycle. The flow works.

## v1.7.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.7.0.

### Pivot: PR review is out-of-band and reviewer-agnostic

The v1.6.0 local-CLI skill resolved the GitHub-App-doesn't-exist problem but kept Claude in the reviewer-dispatch business — and Codex's own review of that branch flagged the contradiction at [P1]: the skill ran stdout-only, so it couldn't satisfy the per-commit PR-comment contract `templates/docs/pr_review_instructions.md` requires. Plan to switch to an interactive-TUI launcher was rejected by user feedback as more overcomplication of a user-side action ("no make, no nothing. I go to different terminal, start codex …", then "instructions should be agnostic to reviewer").

This release removes all Claude-side reviewer wiring. Claude opens the PR on `PR gogogo!`; everything after that is the user's job in a separate session with any reviewer they prefer.

- **`templates/.claude/skills/request-codex-review/SKILL.md`** deleted (skill removed entirely; parent directory removed).
- **`templates/Makefile`** — `request-codex-review` target, its `.PHONY` entry, and its help comment all removed.
- **`review gogogo!` verb removed everywhere** — `templates/CLAUDE.md` verb table, `templates/CONTRIBUTING.md` verb table + cheat-sheet + TL;DR, `PROJECT_STARTER.md` §2.1 verb table, `docs/spec.md` verb table (inside the now-superseded B-006). Bare-`gogogo!` clarification prompt no longer offers `review` as a choice.
- **`templates/docs/pr_review_instructions.md` preamble rewritten** — no default reviewer named; rubric is presented as the file any reviewer reads (Codex, `/ultrareview`, another LLM, manual). Output contract preserved verbatim — it's reviewer-agnostic, and whichever reviewer the user runs interactively can now satisfy it directly.
- **`templates/CONTRIBUTING.md` §4** rewritten as a short paragraph: review is out-of-band; user runs any reviewer in a separate session against `docs/pr_review_instructions.md` and the open PR. Reviewer matrix, Codex install/invocation steps, GitHub-App fallback all removed.
- **`PROJECT_STARTER.md` §2.7 + §11** rewritten the same way. §11 retains the rubric and output contract (reviewer-agnostic) but drops the `/ultrareview`-vs-Codex framing.

### Spec changes

- **B-007** (Codex-as-default) flipped to `superseded` by B-010. Reviewer-agnostic principle survives in B-010; Codex-as-default and the GitHub-App invocation are removed.
- **B-009** (`codex review --base main` skill) flipped to `superseded` by B-010. Skill + Makefile target + verb all removed.
- **B-006** (verb table with `review gogogo!`) flipped to `superseded` by B-011.
- **B-010** added: PR review is out-of-band and reviewer-agnostic. Project provides no Claude-side reviewer trigger.
- **B-011** added: verb table without `review`. The verb gated nothing Claude does after B-010.
- **D-005** (Codex-as-default) flipped to `superseded` by D-008. Reviewer-agnostic survives in B-010; default-reviewer specification is removed.
- **D-007** (local-CLI skill pivot) flipped to `superseded` by D-008. The whole skill was removed; the "local CLI works" finding still stands but is no longer relevant to what the project ships.
- **D-008** added: captures the rationale for removing all Claude-side reviewer wiring.

## v1.6.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.6.0.

### Pivot: `request-codex-review` uses local CLI, not GitHub App

The v1.5.0 skill posted `@codex review` PR comments expecting a Codex GitHub App to pick them up. A read-only probe confirmed the user has **no Apps installed** on their GitHub account — so the skill targeted nothing. The local `codex` CLI is installed (v0.130.0) and has a purpose-built `codex review --base <branch>` subcommand. A dry run against the v1.5.0 branch found three real bugs (fixed in v1.5.1).

This release pivots the skill + Makefile target to use the CLI path that actually works on the user's setup.

- **`templates/.claude/skills/request-codex-review/SKILL.md`** rewritten: verifies prereqs (CLI installed, branch ahead of main), runs `codex review --base main`, surfaces findings, stops. Synchronous. No GitHub interaction.
- **`templates/Makefile` `request-codex-review` target** rewritten: same prereq checks + CLI invocation. Dropped `gh pr comment` / `jq` / PR-state machinery.
- **`PROJECT_STARTER.md` §2.7** and **`templates/CONTRIBUTING.md` §4** updated: Codex invocation procedure now describes the CLI flow. Output-format note: Codex CLI uses `[P1] / [P2] / [P3]`, not `Block / Strong / Nit` — the `--base` flag is mutually exclusive with custom prompts. P1≈Block, P2≈Strong, P3≈Nit when triaging. `codex exec` remains the escape hatch for strict rubric compliance.
- **GitHub App path** is documented as a fallback that only applies if the user ever installs a Codex App. Not the default.

### Spec changes

- **B-008** flipped to `superseded` by B-009 (the rule survives — Codex is the default reviewer — only the mechanism changed).
- **B-009** added: `codex review --base main` is the canonical invocation.
- **D-006** flipped to `superseded` by D-007 with an honest "why it was wrong" note (the original framing called local-CLI "duplicates the GitHub App" without checking whether the App existed or what the CLI could do — both were knowable in 30 seconds).
- **D-007** added: captures the pivot rationale.

## v1.5.1 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.5.1. Patch — three bug fixes surfaced by a Codex CLI review of the v1.5.0 branch (`codex review --base main`).

### Fixes

- **`docs/spec.md:15` version drift.** The prose hardcoded `Current version: 1.2.0` even after VERSION bumps to 1.3/1.4/1.5. Replaced with a pure reference: *"Current version lives in `VERSION` — single source of truth, never duplicated in prose."* Eliminates drift by construction. (Codex P2)
- **`templates/Makefile` `request-codex-review` posted to closed/merged PRs.** The target only queried `.number` from `gh pr view`, so a stale PR resolved cleanly and the command claimed success. Now queries `.number,.state`, requires `state == OPEN`, errors with the actual state otherwise. Matches the guardrail the SKILL.md already documented. (Codex P2)
- **`docs/spec.md` B-001 test pointer wrong.** Said `grep -r 'code!' .` should return 0 — but `CHANGELOG.md` and the Decision log contain historical `code!` references. Updated to grep only the active gate-documentation files (`PROJECT_STARTER.md`, `templates/CLAUDE.md`, `templates/CONTRIBUTING.md`, `templates/docs/spec.md`, `templates/README.md`) and note that audit-trail mentions are intentional. (Codex P3)

### Process win

First end-to-end test of the local Codex CLI review path (the actual one, after v1.5.0's GitHub-App path turned out to target nothing because no App is installed on this account). Found three real bugs on the first run. v1.6.0 will pivot the skill + Makefile target to use `codex review --base main` directly.

## v1.5.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.5.0.

### Codex review automation

- Add `templates/.claude/skills/request-codex-review/SKILL.md` — one-command path to trigger Codex review of the current branch's PR. Detects PR number via `gh pr view`, composes a canonical invocation comment that names `docs/pr_review_instructions.md` explicitly (so Codex reads the rubric), posts via `gh pr comment`, confirms, stops. Does NOT poll for results — Codex posts back to the PR async.
- Add `make request-codex-review` Makefile target — wraps the same canonical comment for one-shot terminal invocation outside Claude sessions.
- Documents the re-review pattern (post a second comment naming "addressed prior findings, N new commits") and the no-mid-branch / no-state-mutation-beyond-comment guardrails.

Implements D-006. Adds B-008.

## v1.4.0 — 2026-05-18

Mirrors `PROJECT_STARTER.md` template v1.4.0.

### PR review (reviewer-agnostic + Codex default)

- Reframe `templates/docs/pr_review_instructions.md` with a reviewer-agnostic preamble: rubric + output contract apply to any reviewer (Codex, `/ultrareview`, other LLMs, manual). Independence beats deepening — a different model with fresh context catches what the original missed.
- Rewrite `PROJECT_STARTER.md` §2.7 and `templates/CONTRIBUTING.md` §4: introduce a reviewer matrix (Codex / `/ultrareview` / other LLM / manual) with cost/independence trade-offs. **Default: Codex** via its GitHub App.
- Codex invocation subsection: install GitHub App (one-time); PR comment names the rubric explicitly (`@codex review — follow docs/pr_review_instructions.md ...`); reviewers run serially, not in parallel.
- Output contract preserved verbatim and made universal: per-commit comments via `gh api` (or reviewer's native PR-comment integration), explicit "no findings on `<sha>`" on clean commits, severity-grouped summary at end.
- The `review gogogo!` verb mapping intentionally unchanged — user does PR review separately when the branch is finished; no in-session reviewer dispatch needed.

Implements D-005. Adds B-007.

## v1.3.0 — 2026-05-17

Mirrors `PROJECT_STARTER.md` template v1.3.0.

### Gate convention

- `gogogo!` is now the **execute trigger**; it must be preceded by an **action verb** in the same message specifying *what* to execute. Bare `gogogo!` (no verb) is ambiguous — Claude asks "Which action?" and stops. (`PROJECT_STARTER.md` §2.1, `templates/CLAUDE.md`, `templates/CONTRIBUTING.md`)
- New verb → workflow table covers: `code/feat/fix/... gogogo!` (full 5-step), `commit gogogo!`, `PR gogogo!`, `review gogogo!`, `merge gogogo!`, `deploy gogogo!`, `revert gogogo!`.
- §2.6 (PR) and §2.9 (merge) updated to reference the new explicit phrases (`PR gogogo!`, `merge gogogo!`) instead of bare imperatives.
- Cheat-sheet and TL;DR in `templates/CONTRIBUTING.md` updated to match.
- Two new rationalizations added to the refuse-list: "bare `gogogo!` → default to 5-step" and "verb-A `gogogo!` is close enough to authorize action B".

Implements D-004 (`docs/spec.md`). Adds B-006.

## v1.2.0 — 2026-05-17

Mirrors `PROJECT_STARTER.md` template v1.2.0. First release of this repo as a standalone template kit; previously imported as `project-starter-v1.1.8-2026-05-07.tar.gz`.

### Gate

- Rename the work-authorization passphrase `code!` → `gogogo!` across all template files. Universal across stacks and action types, not just code edits. (PROJECT_STARTER.md §2.1, templates/CLAUDE.md, templates/CONTRIBUTING.md, templates/docs/spec.md, templates/CHANGELOG.md, templates/README.md, ~50 sites)
- Memory-seed file rename: `code_gate_workflow.md` → `gogogo_gate_workflow.md` (PROJECT_STARTER.md §10)

### Karpathy's four pitfalls

- Add `templates/docs/karpathy-claude-rules.md` — full write-up of the four LLM-coding failure modes (unexamined assumptions, overengineering, collateral changes, no verification) with counter-rules, attribution, and how they fit the 5-step workflow.
- Add a condensed `## Coding pitfalls to avoid (Karpathy's four)` section in `templates/CLAUDE.md` so the rules load every session, not just when someone reads `docs/`.
- Link the new doc from `templates/README.md`'s doc table.

### Spec-blocks

- Add `templates/.claude/skills/spec-block/SKILL.md` — interactive skill that walks through writing one Block at a time (Title / Rule / Rationale / Test / Status / Decision), finds the next free `B-NNN`, and inserts in `docs/spec.md` without committing.
- Replace the placeholder bullet-list `## Frozen behavior` in `templates/docs/spec.md` with the fixed Block format + editing rules + a seed `B-001` placeholder.

### This repo

- Adopt the workflow on this repo: add `VERSION`, `CHANGELOG.md`, and `docs/spec.md` (written in the new Block format — eating our own dog food).

## v0.1.0 — 2026-05-17 (implicit)

Initial import of `project-starter-v1.1.8-2026-05-07.tar.gz` to `main` as a single commit (no VERSION file at the time). v1.2.0 is the first release with the workflow fully applied to this repo.
