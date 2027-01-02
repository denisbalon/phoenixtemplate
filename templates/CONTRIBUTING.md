# Contributing to <PROJECT_NAME>

Binding process document. Read once; revisit when conventions feel off.

**Canonical scope (per B-021 in `docs/spec.md`):** this file is the canonical source for the **per-project operational workflow** — exact commands, sequences, project-specific paths, deploy specifics, version markers per stack. The **core workflow rules + rationale** (the *why* behind the gate, the propose-and-confirm semantics, the on-branch per-node `gogogo!` cadence) live canonically in `WORKFLOW.md` — this file references them rather than re-deriving them. The **session-facing AI summary** is `CLAUDE.md`. Rule statements (gate clause, proposal format, bare-gogogo prompt, allowed-without-gate list, refuse-list) are deliberately duplicated here, in `CLAUDE.md`, and in `WORKFLOW.md` — that's defensive AI-safety redundancy, not debt. Editing any duplicated rule means editing it in all three places; the C4 consistency linter (`scripts/check-rule-consistency.sh`) catches drift automatically.

## Quick rules cheat-sheet

| Situation | Action |
|---|---|
| Need to start fresh work | Stake-branch `gogogo!` — new branch `<type>/<slug>` (no version suffix) off `main` |
| Each atomic commit on the branch | Its own concrete proposal + `gogogo!` — spec? → bump → CHANGELOG → code → commit + push to feature branch |
| Made a commit | Push to origin same turn — no exceptions; never to `main` (pre-push hook blocks it) |
| Touched any tracked `.md` | Commit it AND push (machine-swap survival) |
| Ready to open the PR | Separate `gogogo!` (after N≥1 commits on the branch); title `<type>: <desc> v<X.Y.A>..v<X.Y.B>` (collapses to `v<X.Y.A>` for single-commit branches) |
| Address-review fixes | More atomic commits on the existing branch, each its own `gogogo!` |
| User `gogogo!`s a merge proposal | Atomic over `gh pr merge <PR#> --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy |
| `--rebase` refuses | Rebase the feature branch with `--force-with-lease`, retry merge |
| Anything ambiguous | Ask. Never `--force` without explicit OK. |

## Principles

- **Never commit to `main`.** Every change lives on a feature branch. `main` only receives explicit fast-forward merges via PR. Direct pushes to `main` are blocked server-side by the `protect-main` ruleset (B-055) and, as a belt-and-suspenders local backstop, by the `.githooks/pre-push` hook.
- **Push after every commit.** Local-only commits are not allowed. Spec, docs, and version bumps must always be on origin.
- **One PR per branch, opened after N≥1 commits.** PR-open is its own `gogogo!`, separate from the per-commit `gogogo!`s on the branch. A branch may accumulate multiple atomic commits before its PR opens; subsequent commits (pre-PR or address-review) push to the existing branch and the PR updates automatically.
- **Branch name has no version suffix.** Versions live in commit subjects. A branch's commits may span a version range `v<X.Y.A>..v<X.Y.B>` — captured in the PR title at PR-open time.
- **No WIP commits.** Every commit on a branch is deliberate and gated. "Trying X, didn't work" is not a valid commit shape — abandon it and re-propose.
- **Merge is user-triggered.** Review happens out-of-band; merge fires only on a separate merge `gogogo!`. The merge `gogogo!` is atomic over `gh pr merge --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy.
- **Merge with rebase to preserve linear history.** `gh pr merge --rebase --delete-branch` is the canonical merge under branch protection.
- **Delete branches after successful merge** (bundled with `--delete-branch`).
- **Never `git checkout` / `git switch` without explicit instruction.** "Check the latest stuff" ≠ checkout.
- **Memory stays user-local.** The auto-memory dir at `~/.claude/projects/<sanitized>/memory/` is the single source.

## Phase frequency

| Phase | Frequency |
|---|---|
| §1 Set up branch | Once per branch — its own `gogogo!` |
| §2 Commits + push | N≥1 atomic commits on the branch, each its own `gogogo!`; address-review iterations stay on the same branch |
| §3 Open PR | Once per branch — its own `gogogo!`, after N≥1 commits on the branch |
| §4 Review | Out-of-band, between PR open and merge |
| §5 Address feedback | As needed, more `gogogo!`-authorized atomic commits on the same branch (branch and PR already exist) |
| §6 Merge + deploy | One merge `gogogo!` — atomic over `gh pr merge` + `git pull` + deploy |
| §7 Cleanup | Bundled with §6 (`--delete-branch`) |

## TL;DR

1. Feature branch from `main` named `<type>/<slug>` (no version suffix). Created as the stake-branch `gogogo!` — not in advance, not bundled with later commits.
2. **No state-mutating action unless Claude's immediately preceding message contained a concrete proposal AND the user's current message contains `gogogo!` (or `N gogogo!` for a numbered choice).** The proposal IS the contract — specific files, specific commands, specific commits. Bare `gogogo!` without a preceding proposal is invalid — Claude must ask for clarification.
3. When the user `gogogo!`s on-branch feature work, the per-node cadence is: **stake-branch (`gogogo!`) → N≥1 atomic commits on the branch (each its own `gogogo!`; per-commit shape: spec? → bump → CHANGELOG → code → commit + push to feature branch) → open PR (`gogogo!`) → 0+ address-review commits (each its own `gogogo!`) → merge (`gogogo!`, or auto-advanced on a clean review — B-054)**. Push after every commit, to the feature branch — never to `main`.
4. Every commit on the branch bumps `VERSION` (and language-specific markers — they move together). ANY change. The branch's commits may span a version range `v<X.Y.A>..v<X.Y.B>`.
5. PR opens **ready** (not draft) as its own `gogogo!`, after N≥1 commits on the branch. Title carries the version range `v<X.Y.A>..v<X.Y.B>` (collapses to `v<X.Y.A>` for single-commit branches). Body uses `## Summary` + `## Test plan`.
6. Review happens **out-of-band** in a separate session — user runs any reviewer (Codex, `/ultrareview`, another LLM, manual) against `docs/pr_review_instructions.md` and the open PR. Claude does not dispatch reviewers from the authoring session; if Claude is the reviewer in the separate review session, it prepares the exact GitHub comments/review and offers to post them as a separate gated action — except under the literal command `review-post!` (B-045), which authorizes reviewing every PR open at that moment and publishing each package immediately, limited to review artifacts and nothing else. Address feedback with more `gogogo!`-authorized atomic commits on the same branch (branch and PR already exist).
7. When the user `gogogo!`s a merge proposal, the merge `gogogo!` is **atomic over three sub-steps**: `gh pr merge --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy. The deploy step must NOT be surfaced as a separate `gogogo!` after the merge. A review returning zero findings at every severity auto-advances these same three sub-steps with no separate `gogogo!` (B-054); any finding at any severity keeps the gated merge.
8. **Deploy is bundled with merge** — fires once per merged PR as the third sub-step of the merge `gogogo!`. Topic-branch commits do not deploy. For meta-repos that ship docs only, the deploy sub-step is documented-as-no-op (still named in the merge proposal).

---

## 1. Set up the feature branch

```sh
git fetch origin
git checkout main
git pull --ff-only origin main
git checkout -b <type>/<slug>
```

Branch naming: kebab-case `<type>/<slug>` where `<type>` is one of `feat`/`fix`/`chore`/`docs`/`refactor`/`test`/`perf`. **No version suffix on the branch name** — versions live in commit subjects, and a branch's commits may span a version range captured at PR-open time. The branch is created locally as the stake-branch `gogogo!` and first push happens bundled with the first commit's push (no need for an upfront empty `git push -u`); the PR opens as its own later `gogogo!` after N≥1 atomic commits land. Direct pushes to `main` are blocked by `.githooks/pre-push` (activated via `make install-hooks`).

## 2. Commits

### Mechanics

- Subject: `<type>: <imperative summary> v<X.Y.Z>` — types: `feat`, `fix`, `chore`, `docs`, `refactor`, `test`, `perf`. ≤72 chars.
- Stage **specific files**, not `git add -A` / `.`
- HEREDOC for messages.
- Trailers: `Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>` when Claude assisted.
- No `--no-verify`. No `--amend` unless explicit.
- One concern per commit.

### Test cadence per commit (targeted, not the full suite — B-056)

- **Run the targeted set:** `uv run pytest <edited-module tests> <grep'd caller tests> -q` + `ruff`/`mypy` on the diff.
- **Find the callers mechanically (mandatory):** grep the changed symbols (functions, constants, classes, schema columns, env vars, migration ids) across `src/` + `tests/` and run the tests of everything that references them. A "test file for a module" is `test_<module>.py` **plus** any test that imports the module.
- A **leaf** change (comment, doc, version bump, a new private helper) runs only its own module's tests.
- A **migration/schema change** always pulls in the schema/model consumer tests — its blast radius is wide.
- DB-gated targeted tests run with `TEST_DATABASE_URL`.
- The **full** suite is **not** run per commit — it runs once, before merge (see §6).

### Commit message quality (be super clear)

A reviewer reading the commit log six months from now should understand **what changed and why without opening the diff**.

- **Subject line** is the *result* in active voice with a concrete object.
  - ❌ Bad: `fix bug`, `update docs`, `various changes`, `WIP`, `tweaks`, `address feedback`, `bump version`.
  - ✅ Good: `fix <module> <bug> v<X.Y.Z>`, `update spec <section> with <change> v<X.Y.Z>`.
- **Body** explains the *why* — not what (diff shows that), but the constraint or decision. 1–3 sentences. Skip only when the subject is fully self-explanatory.
- **Name the files/sections** when a commit touches multiple.
- **Reference issue / PR / Decision-log entry** when applicable: `Refs #N`, `Closes #N`, `Implements D-NNN`.
- **No fillers.** If review feedback prompted the commit, name it specifically.
- **Version suffix is required** on the subject: ends with `v<X.Y.Z>`.

**The check:** read subject + body aloud without the diff. Can you describe what changed and why? If no, it isn't clear enough.

### Template

```sh
git add path/to/file.ext docs/spec.md CHANGELOG.md VERSION
git commit -m "$(cat <<'MSG'
<type>: <concrete result> v<X.Y.Z>

<1–3 sentences on the WHY. Name affected files/sections when multiple.
Reference Refs #N / Closes #N / Implements D-NNN if applicable.>

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>
MSG
)"
git push origin <branch>
```

## 3. Open the pull request

**A separate `gogogo!`, after N≥1 commits on the branch.** PR opens **ready** (no `--draft` flag), so the out-of-band reviewer (§4) can pick it up immediately. Generate title + body from the actual commit log. Title carries the version range `v<X.Y.A>..v<X.Y.B>` covered by the branch's commits (collapses to `v<X.Y.A>` when the branch had a single commit).

```sh
gh pr create --base main --head <branch> --title "<concise title under 70 chars>" --body "$(cat <<'BODY'
## Summary
<2–4 bullets — what landed and why.>

### <Area 1>
- <Commit description> (vX.Y.Z)

## Test plan
- [ ] <concrete check 1>
BODY
)"
```

## 4. Review

**PR review is out-of-band.** Claude opens the PR after a `gogogo!`-authorized PR-open proposal; everything after that happens in a separate reviewer session with whatever reviewer the user picks. The project ships no reviewer-specific wiring — no skill, no Makefile target, no default reviewer, no auto-dispatch. The rubric and output contract in [`docs/pr_review_instructions.md`](docs/pr_review_instructions.md) are **reviewer-agnostic**: same rubric whether the reviewer is Codex CLI, `/ultrareview`, another LLM, or a human reading the diff.

Workflow after the PR is opened:

1. Open whichever reviewer you prefer in a separate terminal/session.
2. Point it at `docs/pr_review_instructions.md` and the open PR.
3. Reviewer prepares the per-commit comments + overall summary review per the output contract and posts them via `gh` (or its native PR-comment integration). If the reviewer is interactive, it should first show the exact prepared GitHub review package in-session and then offer a separate posting action — unless the user opened the pass with the literal command `review-post!` (B-045), which authorizes reviewing every PR open at that moment and publishing each package immediately, scoped strictly to per-commit comments, inline review comments, and the one `event=COMMENT` overall review. You approve each shell call if the reviewer asks (interactive reviewers like Codex CLI do; CI-driven ones don't).
4. Return to Claude. Address feedback with more `gogogo!`-authorized commits on the same branch.

**Independence beats deepening.** A reviewer with fresh context and ideally a different model family catches what the original missed. Pick reviewers accordingly; run them serially, not in parallel.

### Output contract (reviewer-agnostic)

Whichever reviewer runs, the deliverable is GitHub comments — posted via `gh api` (or the reviewer's native PR-comment integration) — **one per commit on the branch, including commits with no findings**:

- **In interactive reviewer sessions, first prepare the exact GitHub review package** in final postable wording, then offer a separate posting action. The literal command `review-post!` (B-045) is the one exception: it publishes each package immediately across every PR open when the command lands, and authorizes review artifacts only — never a merge, approval, label, description edit, or local change.
- **Walk every commit** `main..HEAD` in order. Each gets at least one comment on the PR (inline on specific lines, or a commit-level review).
- **Clean commits get an explicit "no findings on `<sha>` — `<subject>`" comment.** Silence is indistinguishable from "the reviewer forgot this commit." The explicit comment closes that gap and makes the audit trail complete.
- **Plus one overall summary review** at the end with findings rolled up by severity (Block / Strong / Nit per `docs/pr_review_instructions.md`).
- **Never** a local file (`review.md`, `findings.txt`, etc.), a chat-only summary, or PR-description edits in place of comments. The PR is the audit trail; comments are the unit.

## 5. Address review feedback

Each round of fixes follows the full `gogogo!` workflow. New commits go on the same branch.

## 6. Merge + deploy

Only after the user `gogogo!`s a merge proposal, or — per B-054 — automatically when a review returns zero findings at every severity (any finding at any severity keeps it gated and explicit). **This whole merge→deploy is performed by the authoring session that dispatched the review — NEVER by the reviewer session (B-062).** The auto-advance is the *authoring* session acting on the reviewer's clean verdict; the reviewer posts its review artifacts and stops. A reviewer that reads this section (or any dev doc) must not merge or deploy — this describes the authoring session's job, not the reviewer's (`docs/pr_review_instructions.md` §15). **The merge (gated or auto-advanced) is atomic over three sub-steps** — `gh pr merge --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy. The deploy step must NOT be surfaced as a separate `gogogo!` after the merge; one merge `gogogo!` covers all three.

**Before the merge, run the full suite (B-056).** This is the single full-suite net — per-commit runs are targeted (§2), so the full `TEST_DATABASE_URL=… uv run pytest -q` run happens here, gating **both** the gated merge and the B-054 auto-advance. It must be green; a red full suite **blocks the merge** and is **reported with concrete fixes proposed** (not merely surfaced) so you decide on a real plan, not on whether to see one (B-058). For a docs-only meta-repo the "full suite" is all linters + the smoke-test.

**The merge→deploy node is executable — `scripts/merge-deploy.sh <PR#> <reviewed-head-sha>` (B-060).** The suite-then-merge-then-deploy sequence is a runnable script whose **mandatory first step is the full suite** (against the clean-reviewed head). It takes the caller-verified clean-reviewed SHA as a required argument and merges that SHA and no other — refusing if the PR's live head differs (so an unreviewed head is never tested-then-merged). A red suite exits non-zero and **nothing merges**; green merges bound to the verified SHA (`--match-head-commit`) then `git pull` + `deploy.sh`. **Deploy is the node's optional tail:** pass `--no-deploy` to merge + sync `main` but hold `deploy.sh` (a docs change, or a deploy you want to batch/time) — the suite + merge are unchanged, only the deploy is deferred (D-044); the clean-review auto-advance stays deploy-on. **An inert (docs/spec-only) net diff is scoped automatically (B-061):** `classify_diff()` checks the branch's net diff against an editable `INERT_PATHS` set — if every changed file is inert prose, the node runs `doc_suite()` instead of the code suite **and** skips deploy (nothing deployable changed); anything else, or any error, runs the full suite + deploys (**fail-closed**). Edit `INERT_PATHS`/`doc_suite()` for your stack, and **narrow `INERT_PATHS` for a docs-site** (there docs are the product). It is a **local executable** gate, not a server-side required check — a human merging via the GitHub UI bypasses it, the accepted cost of keeping merge→deploy synchronous (`protect-main`'s require-PR is the companion guard). An earlier merge-queue workflow (A-018) was withdrawn because enabling GitHub's merge queue makes merges asynchronous and breaks this inline flow (D-043).

**The full suite runs here, in the merge node — never on every PR iteration in CI (B-058).** CI on a PR push runs only the fast checks (`ruff` + `mypy`); the full suite is deliberately kept out of per-iteration CI, because a PR with many address-review rounds would re-run the whole suite on every push for near-zero marginal value. The reviewed head gets its one full-suite run here, before the merge.

```sh
gh pr merge <PR#> --rebase --delete-branch
git fetch origin
git checkout main
git pull --ff-only origin main
git fetch --prune
make deploy   # project's deploy command; no-op for pre-MVP or docs-only meta-repos
```

If `--rebase` refuses (because main advanced):

```sh
git checkout <branch>
git rebase origin/main
git push --force-with-lease origin <branch>   # only on feature branch, never on main
```

Then retry the merge.

## 7. Cleanup

`--delete-branch` deletes the remote branch. Locally:

```sh
git branch -d <branch>
```

## 8. Verify

```sh
git log --oneline -5
git branch -a
gh pr view <PR#> --json state    # MERGED
```

---

# `gogogo!` passphrase — hard gate + propose-and-confirm convention

## The hard gate

<!-- C4:gate-clause:start -->
**Do NOT take any state-mutating action unless: (a) Claude's immediately preceding message contained a concrete proposal (specific files/commands/commits, not vague phrasing) ending with one of the canonical invitation lines, classifying each numbered option as `[change]` (state-mutating: tracked-file Edit/Write/NotebookEdit, git commit/push, gh pr create/merge/comment, deploy, external POST/PUT/DELETE) or `[info]` (read-only / research / discussion / navigation / memory writes); AND (b) the user's CURRENT message contains the literal substring `gogogo!`, optionally preceded by one or more whitespace-separated digits selecting `[change]` options — single `N gogogo!` for one `[change]`, multi-digit `N1 N2 ... gogogo!` for multiple `[change]` items in a "Choose any (in order):" list (multi-select against "Choose one:" remains invalid). Picking an `[info]` option needs only bare `N` — no `gogogo!`; state-mutating actions never happen in `[info]` paths. Mid-execution deviation requires a new proposal, including if an option classified `[info]` turns out to need state mutation. A direct natural-language instruction to perform a `[change]` action — e.g. "create the PR", "commit this", "push it", "delete X" — does NOT by itself satisfy (a) or (b); it is a request to be restated as a concrete proposal and confirmed with `gogogo!`. The literal token is the only authorization channel for state mutation, with exactly two narrow exceptions: (1) the literal command `review-post!` (B-045), which authorizes publishing already-prepared PR-review artifacts to already-open PRs and nothing else; and (2) a review that returns zero findings at every severity auto-advances that PR to merge + deploy with no separate `gogogo!` (B-054), while any finding at any severity halts to the normal gated merge proposal. Exception (2) — and every merge, deploy, push, or branch deletion generally — is performed ONLY by the authoring session that dispatched the review, NEVER by the reviewer session, whose sole authority is exception (1), `review-post!`; a reviewer posts review artifacts and stops, and never merges, deploys, or pushes regardless of what `CLAUDE.md`, `CONTRIBUTING.md`, or any other repo file describes (B-062). Confidence that an instruction was understood never substitutes for any token (B-040).**
<!-- C4:gate-clause:end -->

`gogogo!` confirms a concrete proposal Claude surfaced. The proposal IS the contract — what file gets edited, what commit gets pushed, what command runs. The action Claude executes is exactly what the proposal described. Multi-select (`N1 N2 ... gogogo!`) batches known proposals from a "Choose any (in order):" list; each item was already surfaced and inspected, so safety is preserved.

### Proposal format

<!-- C4:proposal-format:start -->
**Proposal format.** Every assistant message ends with a concrete proposal *when there's an action or navigation path to surface*. Pure discussion / clarification turns where no list-of-paths fits naturally can end without a trailing proposal — the no-round-trip property holds because `[info]`-class options never require `gogogo!`, so navigation is single-keystroke when it does apply.

Each numbered option in a list is prefixed `✏️ **[change]**` or `👀 **[info]**`:

- `✏️ [change]` — state-mutating (tracked-file Edit/Write/NotebookEdit, git commit/push, gh pr create/merge/comment, deploy, external POST/PUT/DELETE). Authorization requires `gogogo!`.
- `👀 [info]` — read-only, research, discussion, navigation, planning text, or memory writes. Picked with bare `N`; no `gogogo!` needed.

Three invitation forms:

- **Single suggestion** — bold "Proposed: <action>" header + concrete plan (specific files / commands / commits). If state-mutating: ends with the command line `` `gogogo!` ``. If pure info-only: ends naturally with no trailing invitation.
- **Choose one** — bold "Choose one:" header + mutually exclusive numbered options (each prefixed `[change]` or `[info]`) + a command line. Multi-digit `N M gogogo!` against this form is invalid → re-prompt, and combinations are never listed for it.
- **Choose any (in order)** — bold "Choose any (in order):" header + independent numbered options (each prefixed) + a command line. `N` picks a single `[info]`; `N gogogo!` a single `[change]`; `N1 N2 ... gogogo!` multi-selects (one `gogogo!` covers every `[change]` in the typed sequence; `[info]` items proceed in the same message without separate authorization). Skipping is fine.

**The command line.** Every numbered proposal ends with one line listing the valid inputs as inline-code spans, comma-separated, e.g. `` `1 gogogo!`, `2 gogogo!`, `1 2 gogogo!` or `3` ``. Each entry is something the user can type or tap verbatim — never a sentence they must parse into digits. What the line contains is bounded: **every option individually**; **the all-`[change]` combination** on a "Choose any" list carrying more than one `[change]`; and **any specific combination the proposal recommends** (e.g. where option 3 depends on option 1). Nothing else — never the power set, which for five options is thirty-one entries. A "Choose one" list shows only individual options; a single suggestion shows only `gogogo!`.

Concrete means specific files, specific commands, specific commits — not "commit the changes." **Every option must represent a real action** — code change, information lookup, navigation, or continued discussion. Null-action options ("stop here," "wait," "pick up later," "wrap up," "do nothing") are forbidden; the user can simply not respond. Null options dilute the gate signal and add visual clutter without surfacing real choice. An option to continue discussion or surface more information IS a real action and stays. For multi-step actions, enumerate every step in the proposal — but **numbers belong to options, never to plan steps**. A plan's steps use bullets or letters; only the selectable options carry `1.`, `2.`, `3.`, always starting at `1`, and the command line names those same numbers. Numbering steps in the option sequence pushes the options to `4.`–`6.` while the command line still offers `1 gogogo!` — so the token selects a plan step that was never an option, and the proposal is unfollowable exactly where it must be unambiguous. **The three invitation forms never mix**: the moment a proposal offers numbered options it is a `Choose one:` or `Choose any (in order):` and carries that header — the single-suggestion `Proposed: <action>` header belongs only to a proposal with no options at all. A `Proposed:` header above a numbered list is what lets a plan and its options share one sequence in the first place. **The on-branch feature workflow has per-node `gogogo!` cadence with N≥1 commits per branch:** stake the feature branch (one `gogogo!`) → land N atomic commits on that branch (each its own concrete proposal + `gogogo!`) → open the PR (one `gogogo!`) → 0+ address-review commits (each its own atomic commit + `gogogo!`) → merge (one `gogogo!`). **Where the project has a reviewer that can be invoked non-interactively, the PR-open node and each address-review node are additionally atomic over requesting review and relaying its findings verbatim** — PR-open over `gh pr create` → request review → relay; each address-review node over fix commit → push → `gh pr edit` → re-request review → relay. The proposal must name the exact reviewer target so the `gogogo!` authorizes that dispatch rather than delegating the choice — a target the user **previously recorded** satisfies this, because recalling a choice is not making one; where no target is recorded, the node is proposed unbundled and the user is asked once, so the next one can bundle. The proposal must state the blast radius if the invocation covers more than the current PR; and must check any exclusivity constraint (a session lock, a busy reviewer) **before** proposing, not during execution — using the authoritative signal for that specific reviewer, never a process-table guess that cannot tell which one is held. Bundled address-review fixes are limited to **mechanical** findings (a broken link, a missing required entry, an absent flag); any finding needing interpretation stops and is surfaced to the user unfixed. Where review is manual or fully out-of-band, both nodes are unchanged. **Each commit on the branch keeps the atomic-commit shape**: spec? → bump VERSION/pyproject/__init__ → own `## v<X.Y.Z> — YYYY-MM-DD` CHANGELOG section → code → commit with subject `<type>: <desc> v<X.Y.Z>` → push to the feature branch immediately. **No WIP commits** — every commit is deliberate; "trying X, didn't work" is not a valid commit shape. **Direct pushes to `main` are forbidden** (rule + the server-side `protect-main` ruleset (B-055) + local `.githooks/pre-push` hook block them); every change goes via a `<type>/<slug>` branch (no version suffix on the branch name — versions live in commit subjects, and a branch's commits may span a range `v<X.Y.A>..v<X.Y.B>`). The PR title carries that range: `<type>: <bundle description> v<X.Y.A>..v<X.Y.B>` (collapses to `v<X.Y.A>` when the branch had a single commit; **each address-review commit that extends the range obligates a `gh pr edit <PR#> --title "..." --body "..."` in the same turn as the commit's push**, so PR metadata stays in sync with the branch's commits). CHANGELOG.md conflicts on concurrent branches are an accepted wart — rebase-on-pull handles them. PR review is **out-of-band** — after the PR is open, the user points their chosen reviewer at it via `docs/pr_review_instructions.md` in a separate session. When Claude itself is that reviewer, it first prepares the exact GitHub comments/review it would post, shows that package in chat, and offers a separate gated `[change]` action to publish it; it does not post review comments automatically. **The one exception is the literal command `review-post!`** (B-045): it authorizes reviewing every PR open at the moment the command is received and publishing each completed package immediately after preparation, without a separate `gogogo!`. That exception is scoped strictly to review artifacts — per-commit comments, inline review comments, the one `event=COMMENT` overall review, and the clean-review commit status (`phoenix/clean-review=success` on a zero-findings verdict, or `failure` to revoke a stale success; B-045/D-049/D-050) — and authorizes no PR creation, merge, close, approval, label, description edit, issue action, local change, or any other GitHub mutation. **Merge is a separate proposal + `gogogo!`**, authorized only after review has cleared — **except that a review returning zero findings at every severity auto-advances to merge + deploy with no separate `gogogo!`** (B-054); any finding at any severity (including a single Nit) instead surfaces the normal gated merge proposal, and a clean verdict is judged against the live-queried head (B-053). This composes with B-048: a fix commit's own `gogogo!` carries push → `gh pr edit` → re-request review → relay, so a clean re-review auto-advances the same way. The merge (gated or auto-advanced) is atomic over three sub-steps: `gh pr merge --rebase --delete-branch <PR#>` → `git checkout main && git pull --ff-only origin main` → deploy; the deploy step must NOT be surfaced as a separate `gogogo!` after the merge. The user's authorization signal applies exactly to the proposed plan; mid-execution deviation requires a new proposal. If an option classified `[info]` turns out to need state mutation, STOP and re-propose with the option re-classified as `[change]`. The `✏️`/`👀` markers appear ONLY at the start of numbered options — never on status lines, section headers, the invitation line, single-suggestion proposals, or running prose that references a type. Classifying each option is Claude's job; when in doubt, default to `✏️ [change]` (the conservative, gated side). If the user picks a bare `N` for a `✏️ [change]` option, re-prompt ("Option N is [change] — type `N gogogo!` to authorize") — never let a bare digit execute a state change.
<!-- C4:proposal-format:end -->

<!-- C4:bare-gogogo:start -->
**Bare `gogogo!` with no preceding proposal** → reply *"I haven't proposed anything concrete yet. Describe what you'd like and I'll surface options."* and STOP.
<!-- C4:bare-gogogo:end -->

Self-check before any state-mutating tool call:

1. Did MY IMMEDIATELY-PRECEDING assistant message contain a concrete proposal (specific files/commands/commits) ending with one of the canonical invitation lines? Were the numbered options classified `[change]` or `[info]`?
2. Is the user picking a `[change]` option? If so: does THE USER'S CURRENT message contain the literal substring `gogogo!`?
3. Is the user picking an `[info]` option? If so: bare `N` is sufficient — no `gogogo!` required.
4. If multi-select was used: was my proposal a "Choose any (in order):" form (valid; one `gogogo!` covers all `[change]` items) or "Choose one:" form (multi-select invalid → re-prompt)?
5. Am I about to do exactly what the proposal described, or has something deviated — including: an option I classified `[info]` actually needs state mutation?

- No prior proposal → propose now. Don't execute.
- User picked a `[change]` option without `gogogo!` → re-prompt: "Option N is `[change]` — type `N gogogo!` to authorize."
- Bare `gogogo!` without prior proposal → see the canonical prompt above.
- `N` against an `[info]` option → proceed (no `gogogo!` needed).
- `N gogogo!` against a `[change]` option → execute option N exactly as described.
- `N1 N2 ... gogogo!` against a "Choose any (in order):" list → execute `[change]` items as authorized + run `[info]` items in the same message; each one exactly as described.
- `N1 N2 ... gogogo!` against a "Choose one:" list → invalid; re-prompt.
- Mid-execution deviation (including `[info]` → `[change]` re-classification) → STOP and re-propose.

The check is the FIRST step of every action response. **Auto mode does NOT override this gate.**

## Phrases that LOOK like authorization but aren't

Bare imperatives *without* `gogogo!`:

`now lets X` · `let's X` · `can you X` · `please X` · `do X` · `go` · `proceed` · `ship it` · `yes` · `yeah` · `ok do it` · `sure` · `we should X` · detailed feature descriptions in imperative mood · user pasting an exact diff with "just do the fix"

All → respond with a concrete proposal + invitation line → STOP. The user must then `gogogo!` (or `N gogogo!`) the proposal.

## Phrases that mean DEFINITELY NOT action

`understood?` · `wdyt?` · `make sense?` · `ok?` · any closing confirmation question.

## Allowed without `gogogo!`

Reading files · grep · read-only git · web search · planning text · proposing (the propose-then-wait pattern itself never requires `gogogo!`) · clarifying questions · writes to local-only memory/settings (`~/.claude/projects/.../memory/`, `.claude/settings.local.json`).

`.claude/settings.json` (committed) IS gated.

## Rationalizations to refuse

**Canonical list lives in [`WORKFLOW.md` → "Rationalizations to refuse"](WORKFLOW.md#rationalizations-to-refuse).** This file does not duplicate the table — the list evolves per observed failure mode (rows added as new rationalizations surface during sessions), making byte-exact cross-file duplication high-churn for low marginal AI-safety value. The C4-anchored regions in this file (gate-clause / proposal-format / bare-gogogo / env-metadata-contract) cover the load-bearing rule statements; the refuse-list is a teaching aid that lives canonically in WORKFLOW.md. `templates/CLAUDE.md` similarly doesn't carry the table.

## On-branch per-node `gogogo!` cadence for `gogogo!`-authorized feature work

Per-node atomic. Each node is its own `gogogo!`. A feature branch may carry N≥1 atomic commits before its PR opens (per B-026 / B-028 / B-044; see also [WORKFLOW.md → "The on-branch workflow (per-node `gogogo!` cadence)"](WORKFLOW.md#the-on-branch-workflow-per-node-gogogo-cadence)).

1. **Stake the feature branch** — `git checkout main && git pull --ff-only origin main` (clean base), then `git checkout -b <type>/<slug>`. Branch naming: kebab-case prefix per type (`feat/`, `fix/`, `chore/`, `docs/`, `refactor/`, `test/`, `perf/`). **No version suffix on the branch name** — versions live in commit subjects. First push of the branch is bundled with the first commit's push. Direct pushes to `main` are blocked by `.githooks/pre-push` (activated via `make install-hooks`).
2. **N≥1 atomic commits on the branch** — each its own concrete proposal + `gogogo!`. Per-commit shape: (a) update spec if behavior-relevant + add Decision log entry if architectural (`D-NNN (YYYY-MM-DD) <title>` with Chose / Considered / Why / Implemented in); (b) bump version markers (they move together — for this project: <LIST_PROJECT_VERSION_MARKERS — e.g. `VERSION` at root, `pyproject.toml` `version`, `__version__` in `src/.../__init__.py`>); (c) add a `## v<X.Y.Z> — YYYY-MM-DD` CHANGELOG entry; (d) write the code; (e) commit (subject ends `v<X.Y.Z>`) + push to feature branch. **No WIP commits** — every commit deliberate. The branch's commits may span a range `v<X.Y.A>..v<X.Y.B>`.
3. **Open the PR (ready, not draft)** — separate `gogogo!`. `gh pr create --base main --head <branch> --title "<type>: <bundle description> v<X.Y.A>..v<X.Y.B>" --body "..."` (no `--draft`). Title carries the version range (collapses to `v<X.Y.A>` for single-commit branches). After this Claude stops; PR review is out-of-band.
4. **Address-review iterations** — 0+ atomic commits, each its own `gogogo!`. Same per-commit shape as step 2. No branch creation, no second PR open. **Each address-review commit that extends the version range obligates a `gh pr edit <PR#> --title "..." --body "..."` in the same turn as the commit's push**, so PR metadata stays in sync with the branch's commits.
5. **Merge** — separate `gogogo!`, atomic over `gh pr merge <PR#> --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy. Deploy is NOT a separate `gogogo!` after merge.

**The on-branch sequence ENDS at PR open.** Do not auto-merge. Do not auto-deploy. The next user message is either an address-review `gogogo!` (more atomic commits on the same branch) or a merge `gogogo!`.

If a step fails, surface — do not fake-complete.

**CHANGELOG.md merge-conflict surface:** with multiple concurrent feature branches each prepending entries to `CHANGELOG.md`, rebase-on-pull will sometimes produce conflicts. Resolve mechanically (keep both sections, ordered by version descending) and re-push.

## Version-bump rule

ANY change → bump. Never overwrite a version with different content under it.

## Deploy timing

**Deploy is bundled with merge** — fires once per merged PR as the third sub-step of the merge `gogogo!` (atomic over `gh pr merge --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy). Topic-branch commits do not deploy. <PROJECT-SPECIFIC: e.g. "Single live environment; no separate dev/stage during this phase." Add project-specific timing if dev/stage/live exist.>

## After a violation

1. Apologize directly.
2. Offer to revert (`git revert <sha>` + redeploy + push).
3. Do NOT propose follow-up code work in the same turn.
4. Save the new failure-mode phrasing to project auto-memory.

## Env-metadata contract

<!-- C4:env-metadata-contract:start -->
**`.env.example` env-metadata contract (per B-020):** Each var's metadata is declared via `@directive` comments — `@description` · `@required` · `@optional` · `@default` · `@validator` · `@sensitive`. Both `bootstrap.sh` and `check-env.sh` read the same shared parser (`templates/scripts/_env-schema-parse.sh`); the directives are the contract, not the prose. Free-text comments without `@` are shown in bootstrap prompts but not parsed as metadata. Default-if-neither-given is `@required`. Full vocabulary + parsing rules in B-020.
<!-- C4:env-metadata-contract:end -->
