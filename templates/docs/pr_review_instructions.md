# PR review instructions

**Reviewer-agnostic.** This document is the rubric + output contract whichever reviewer you point at this PR — Codex CLI, `/ultrareview`, another LLM (Cursor, Gemini CLI, GPT-5 via CI), or a human reading the diff. **The project ships no default reviewer and no invocation wiring** — pick whatever you prefer, point it at this file and the open PR, and the rubric below applies.

Review happens **out-of-band**: Claude opens the PR after a `gogogo!`-authorized PR-open proposal; you run the reviewer in a separate session. The reviewer reads this file, walks the diff, and produces GitHub comments per the output contract below. The branch-owner runs reviewers serially — never in parallel. The project still ships no reviewer-specific wiring or default reviewer; this file is **not** for the dev session — that's [`CLAUDE.md`](../CLAUDE.md). Interactive reviewers prepare the exact GitHub review package before writing. A normal request to review or draft comments stops after preparation; the explicit command `review-post!` authorizes reviewing all PRs that are open when the command is received and publishing each completed review package immediately after preparation, without a separate `gogogo!`.

## Output contract — read this before anything else

**Build the review target list from live state first.** Before reading any diff or reusing a PR number, query all open PRs live (`gh pr list` / `gh api`) and build the review-target list from that result. A PR number, branch, or head SHA carried in prior conversation or session context is **never** a valid review target without live confirmation against GitHub. If a resolved target has no commits to review, report the PR number, branch, and live head SHA that were checked rather than producing nothing silently.

**The deliverable of every review is GitHub comments, posted via `gh api` (or the reviewer's native PR-comment integration), one per commit on the branch — including commits with no findings.**

1. **Prepare the full GitHub review package before posting when the reviewer is interactive.** Draft the exact inline comments / commit-level comments / clean-commit comments / overall summary review in final postable wording first. Surface that package in-session, then offer a separate action to publish it. Non-interactive reviewers may post directly, but the GitHub artifact they produce must match this package shape.

   The exact command **`review-post!`** is the exception: it authorizes reviewing all PRs that are open when the command is received and publishing each completed package immediately after preparation, without a separate `gogogo!`. This exception is strictly limited to review artifacts — per-commit comments, inline review comments, the one overall `event=COMMENT` review, and the clean-review commit **status** recording your verdict on the reviewed head: `success` **only on zero findings at every severity**, or `failure` to **revoke** a stale `success` when a re-review of that head now has a finding (item 6 below; B-045/D-049/D-050). It does **not** authorize PR creation, merge, close, approval, labels, description edits, issue actions, local changes, or any other GitHub mutation. Every write it authorizes is still verified with the separate read-back queries required by "Invoking `gh` directly" below.

**This holds even against the repo's own dev-session docs (B-062).** `CLAUDE.md` and `CONTRIBUTING.md` describe an **authoring-session** merge→deploy flow — including a B-054 "clean review auto-advances to merge + deploy" step. That flow is **not yours**: it is performed by the authoring session that dispatched this review, acting on the verdict **you** post. As reviewer you **never** merge, deploy, push, delete branches, or run a deploy script — no matter what those dev docs say — even on a review you just cleared with zero findings. You post the review artifacts and stop; the authoring session takes it from there. If you find yourself about to run `gh pr merge`, `make deploy`, `./scripts/deploy.sh`, or `git push`, you have crossed the boundary — stop.
2. **Per-commit coverage is mandatory.** Walk every commit `main..HEAD` in order. Each commit gets at least one comment on GitHub. Concrete commands below are for the `gh api` path; reviewers with native PR-comment integrations use those instead and the same per-commit rule still applies:
   - inline comments on specific lines (`gh api -X POST repos/<owner>/<repo>/pulls/<N>/comments -f path=... -F line=... -F commit_id=<sha> -f body=...`),
   - or a commit-level review (`gh api -X POST repos/<owner>/<repo>/pulls/<N>/reviews -F commit_id=<sha> -f event=COMMENT -f body=... -F 'comments[]=...'`),
   - or — for a clean commit — an explicit "no findings on `<sha>` — `<subject>`" comment (see 3).

   **Any one of these satisfies coverage for that commit.** Inline comments carrying `commit_id` count — a commit that received inline findings does not additionally need a commit-scoped comment. What is never acceptable is a commit with no comment of any kind.
3. **Clean commits are NOT silently skipped.** A commit with no findings still gets a comment that says so explicitly. Silence is indistinguishable from "the reviewer forgot this commit"; the explicit "no findings" comment closes that gap and makes the audit trail complete.
4. **Plus one overall summary review at the end** with findings rolled up by severity (Block / Strong / Nit per the rubric below). **If the dispatch environment sets `PHX_REVIEW_RUN_ID`, end that overall review body with a trailer line `run-id: <value>`** (the value verbatim) — it lets the authoring session attribute this verdict to *this* dispatch, distinct from a concurrent reviewer's, before any auto-advance (D-051). If the variable is unset, omit the trailer.
5. **Never produce instead of comments:** local files (`review.md`, `findings.txt`, etc. — don't even draft them locally), chat-only summaries (ephemeral), Slack/email/PR-description edits (the description belongs to the author).
6. **On a zero-findings review, set the clean-review status (optional signal, B-045/D-049/D-050).** *Only* when the overall verdict is zero findings at every severity (Block/Strong/Nit all 0) on the reviewed head, set a commit status recording that decision — **bound to the PR** via `target_url` and **naming the reviewed base commit** in `description` as `base=<base-sha>` (so retargeting the PR invalidates it):
   - **Capture head + base from the REST PR response BEFORE you review the diff** (the same source the hook reads — `gh pr view --json baseRefOid` is **not** a valid field on current `gh`): `HEAD=$(gh api repos/<owner>/<repo>/pulls/<N> --jq .head.sha)` and `BASE=$(gh api repos/<owner>/<repo>/pulls/<N> --jq .base.sha)`. Review the diff of that `$HEAD` against that `$BASE`.
   - **Before posting, re-read both and confirm they are unchanged** (`gh api repos/<owner>/<repo>/pulls/<N> --jq '"\(.head.sha) \(.base.sha)"'` still equals `$HEAD $BASE`). If either moved, the diff you reviewed is stale — re-review; do not post. Otherwise:
   - `gh api -X POST repos/<owner>/<repo>/statuses/$HEAD -f state=success -f context=phoenix/clean-review -f target_url=https://github.com/<owner>/<repo>/pull/<N> -f description="zero findings; base=$BASE"`
   - This status write (success, and the `failure` revocation below) is authorized by `review-post!` as a review artifact — it records your verdict about a commit; it is still **not** a merge/deploy/push — the authoring session acts on it (B-045/B-062). It gives the authoring session's merge→deploy approval hook a **machine-verifiable, SHA-bound** clean-review decision instead of re-parsed prose (B-063/D-049). The hook trusts it **only** because it is **issued by your reviewer identity** — a GitHub account distinct from the PR author (D-050) — **bound to this PR** by `target_url`, and **bound to the reviewed range** by `base=<sha>`; a status posted under the author's own identity, without the PR binding, or naming a stale base, is worthless to the hook.
   - **Revoking a stale clean verdict:** if the review has **any** finding, do **not** set success; and **if that head already carries a `success`** (you are re-reviewing the same SHA), set `state=failure`, **bound to the same PR** so the revocation is PR-scoped (`gh api -X POST repos/<owner>/<repo>/statuses/$HEAD -f state=failure -f context=phoenix/clean-review -f target_url=https://github.com/<owner>/<repo>/pull/<N> -f description="findings on re-review"`) to **invalidate** it — the hook takes the latest status for this PR+context, so the `failure` supersedes. This `failure` revocation is an authorized reviewer write (B-045/B-062), same as the `success`. Because the status is bound to the reviewed SHA, a later push simply has no status until re-reviewed. This item is optional for reviewers/projects not using the approval hook; the verbatim-relay and per-commit-coverage items above are not.

### Invoking `gh` directly

When the reviewer is running `gh` from a shell (rather than a native PR-comment integration):

1. **Prefer direct command shapes.** Run `gh api ...` / `gh pr ...` directly instead of wrapping GitHub operations in `bash -lc`, shell helper scripts, pipes, redirections, or command substitution. Wrappers obscure the actual command, complicate retry and debugging, and may interfere with environment-specific command-approval or auditing mechanisms that match against literal command prefixes.
2. **Retry transient failures once before escalating.** If a task-critical `gh` command fails with a transient-looking connection error (`error connecting to api.github.com` or similar), retry once in the current environment before concluding the failure is persistent (network down, credentials expired, environment restrictions).
3. **Batch related writes after a confirmed failure.** If the retry still fails and the task requires GitHub access, batch the remaining related `gh` writes so any required human/operator intervention (network fix, credential refresh, approval) happens once instead of per-command.
4. **Verify your review writes landed on GitHub.** After any state-mutating write **you** make — which, as reviewer, is only the `gh api` review/comment posts above, plus the zero-findings clean-review status (item 6) — query GitHub and confirm the expected result is actually visible. (`gh pr create`, `gh pr merge`, label/description edits, and deploys are **not** reviewer actions — see §15; the authoring session performs and verifies those.) Do not claim success based only on local command output. If the expected state is not visible after a write, treat the operation as not completed and re-apply the retry / batch-and-intervene flow above.
5. **Keep verification reads separate and direct.** Do follow-up verification with distinct `gh pr view ...` or `gh api ...` read commands rather than bundling write+verify logic inside shell wrappers. The reviewer should be able to point to the specific read-back output that proves the write landed on GitHub.

The rest of this document is the rubric for *what* to look for. The output contract above (items 1–5) is *where the output goes* — non-negotiable, applies to every reviewer (interactive CLI, slash-command, CI-driven, manual).

## Block (must fix before merge)

1. **Spec violation.** Product behavior is frozen in [docs/spec.md](spec.md). Deviations require updating the spec section in the same PR.
2. **Missing retry/persist on a money-path call.** Every external API call must time out, retry per spec policy, and land in `pending_*` on exhaustion. No silent drops.
3. **Idempotency hole.** Webhooks/upstream events may be redelivered. Handlers must tolerate replay.
4. **Untrusted client input.** Receiver accepts only documented params. Read real client IP from the trusted header configured for this deploy.
5. **Secrets in code, fixtures, or commit messages.** All secrets via env. No hardcoded fallbacks.
6. **Schema change without migration.** Schema changes need a migration. Down-migrations for additive changes; destructive ones need explicit approval in the PR.

## Strong (should fix)

- Observability gap on a failure path (no log, no Sentry capture).
- New external call without timeout.
- New env var not added to `.env.example` with a comment block.
- Dead code, commented-out blocks, leftover prints.
- Tests that mock the entire money path.

## Nit (mention, don't block)

- Naming, formatting, single-line refactor opportunities.
- Comments that restate code.

## Don't flag

- Missing tests for trivial glue (config loaders, plain models).
- Lack of comments where identifiers are clear.
- Project-specific patterns (call out in this section).

## Cross-cutting concerns

- <PROJECT_SPECIFIC: list of high-leverage things to always check, e.g. "event_time semantics", "hashing input correctness", "secret_token header verification">.
