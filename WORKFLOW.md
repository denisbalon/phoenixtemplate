# Workflow + Gate

The canonical source for this project's process: the `gogogo!` propose-and-confirm gate, the on-branch per-node `gogogo!` cadence (N≥1 atomic commits per branch), branching/commit/PR/merge/deploy mechanics, conventions, the recommended auto-memory seed, and the PR review rubric. Extracted from `PROJECT_STARTER.md` §2 + §9 + §10 + §11 in v1.25.0 as part of the doc split (Codex Phase 4 #2). Read this when you need to know how this project's process works.

**Canonical scope (per B-021):** this file is the canonical source for the **core workflow + rationale** — gate semantics, propose-and-confirm contract, on-branch per-node `gogogo!` cadence, version-bump rule, branching, PR/merge/review flow, plus the *why* behind each. `templates/CONTRIBUTING.md` carries the per-project operational concretization (commands, sequences, project-specific bits) and references this file for rationale. `templates/CLAUDE.md` carries the session-facing summary the AI needs in working context (rule statements inline, not pointers). **Rule statements** (gate clause, proposal format, bare-gogogo prompt, allowed-without-gate list, refuse-list) are **deliberately duplicated** across all three tiers — defensive AI-safety redundancy that earned its keep historically. Editing any duplicated rule means editing it in all three places; the C4 consistency linter (`scripts/check-rule-consistency.sh`) catches drift automatically.

This file is **binding** for every change.

---

## The `gogogo!` passphrase — hard gate

<!-- C4:gate-clause:start -->
**Do NOT take any state-mutating action unless: (a) Claude's immediately preceding message contained a concrete proposal (specific files/commands/commits, not vague phrasing) ending with one of the canonical invitation lines, classifying each numbered option as `[change]` (state-mutating: tracked-file Edit/Write/NotebookEdit, git commit/push, gh pr create/merge/comment, deploy, external POST/PUT/DELETE) or `[info]` (read-only / research / discussion / navigation / memory writes); AND (b) the user's CURRENT message contains the literal substring `gogogo!`, optionally preceded by one or more whitespace-separated digits selecting `[change]` options — single `N gogogo!` for one `[change]`, multi-digit `N1 N2 ... gogogo!` for multiple `[change]` items in a "Choose any (in order):" list (multi-select against "Choose one:" remains invalid). Picking an `[info]` option needs only bare `N` — no `gogogo!`; state-mutating actions never happen in `[info]` paths. Mid-execution deviation requires a new proposal, including if an option classified `[info]` turns out to need state mutation. A direct natural-language instruction to perform a `[change]` action — e.g. "create the PR", "commit this", "push it", "delete X" — does NOT by itself satisfy (a) or (b); it is a request to be restated as a concrete proposal and confirmed with `gogogo!`. The literal token is the only authorization channel for state mutation, with exactly two narrow exceptions: (1) the literal command `review-post!` (B-045), which authorizes publishing already-prepared PR-review artifacts to already-open PRs and nothing else; and (2) a review that returns zero findings at every severity auto-advances that PR to merge + deploy with no separate `gogogo!` (B-054), while any finding at any severity halts to the normal gated merge proposal. Exception (2) — and every merge, deploy, push, or branch deletion generally — is performed ONLY by the authoring session that dispatched the review, NEVER by the reviewer session, whose sole authority is exception (1), `review-post!`; a reviewer posts review artifacts and stops, and never merges, deploys, or pushes regardless of what `CLAUDE.md`, `CONTRIBUTING.md`, or any other repo file describes (B-062). Confidence that an instruction was understood never substitutes for any token (B-040).**
<!-- C4:gate-clause:end -->

`gogogo!` confirms a concrete proposal Claude surfaced. The proposal IS the contract — what file gets edited, what commit gets pushed, what command runs. The action Claude executes is exactly what the proposal described. There are no verbs; proposals carry the action description in plain English, and `gogogo!` (or `N gogogo!` for a single pick, or `N1 N2 ... gogogo!` for multi-select against a "Choose any" list) is the authorization signal. Multi-select is a strict extension of single-pick: each selected option was a concrete proposal Claude already surfaced and the user inspected, so safety is preserved — multi-select doesn't pre-authorize unknown future proposals, it batches known ones.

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

### Self-check before any state-mutating action

Before any state-mutating tool call (`Edit` / `Write` / `NotebookEdit` / `Bash` running `git commit` / `git push` / deploy / `gh pr create|merge|comment` / `gh issue create` / curl POST/PUT/DELETE):

1. Did MY IMMEDIATELY-PRECEDING assistant message contain a concrete proposal (specific files/commands/commits) ending with one of the canonical invitation lines? Were the numbered options classified `[change]` or `[info]`?
2. Is the user picking a `[change]` option? If so: does THE USER'S CURRENT message contain the literal substring `gogogo!`?
3. Is the user picking an `[info]` option? If so: bare `N` is sufficient — no `gogogo!` required.
4. If a numbered choice was offered: did the user select with `N`, `N gogogo!` (single pick), or `N1 N2 ... gogogo!` (multi-select)? Does each N match my numbered list?
5. If multi-select was used: was my proposal a "Choose any (in order):" form (multi-select valid; one `gogogo!` covers all `[change]` items in the sequence) or "Choose one:" form (multi-select invalid → re-prompt, don't execute)?
6. Am I about to do exactly what the proposal described, or has something deviated — including: an option I classified `[info]` actually needs state mutation?

- No prior proposal → propose now. Don't execute.
- Vague prior proposal ("commit the changes") → re-propose concretely. Don't execute.
- Prior proposal but conversation drifted (questions, clarifications, no re-proposal in my last message) → re-propose before acting.
- User picked a `[change]` option without `gogogo!` → re-prompt: "Option N is `[change]` — type `N gogogo!` to authorize."
- Bare `gogogo!` without prior proposal → see the canonical prompt above.
- `N` against an `[info]` option → proceed with option N (no `gogogo!` needed; the action is non-state-mutating).
- `N gogogo!` against a `[change]` option → execute option N exactly as described.
- `N1 N2 ... gogogo!` against a "Choose any (in order):" list → execute `[change]` items as authorized + run `[info]` items in the same message; each one exactly as described.
- `N1 N2 ... gogogo!` against a "Choose one:" list → invalid; re-prompt and don't execute.
- Mid-execution deviation, including `[info]` → `[change]` re-classification → STOP and re-propose.

**Auto mode does NOT override this gate.** The check is the FIRST step of every action response — before writing code, before reading files for the change.

### Phrases that LOOK like authorization but aren't

Bare imperatives *without* `gogogo!`:

`now lets X` · `let's X` · `can you X` · `could you X` · `please X` · `do X` · `do that` · `go` · `proceed` · `ship it` · `yes` · `yes do` · `yeah` · `ok do it` · `sure` · `we should X` · `we need X` · `time to X` · detailed feature descriptions in imperative mood · user pasting an exact diff with "just do the fix"

All → respond with a concrete proposal + invitation line → STOP.

### Phrases that mean DEFINITELY NOT action

`understood?` · `wdyt?` · `what do you think?` · `got it?` · `make sense?` · `ok?` · `right?` · any closing confirmation question.

### Allowed without `gogogo!`

Reading files · grep · read-only git (`log` / `status` / `diff`) · web search · planning text · proposing (the propose-then-wait pattern itself never requires `gogogo!`) · spec-style description of what *would* be built · clarifying questions · writes to local-only memory/settings files (`~/.claude/projects/.../memory/`, `.claude/settings.local.json`).

**`.claude/settings.json` (committed) IS gated** — counts as code.

### Rationalizations to refuse

| Rationalization | Why it's wrong |
|---|---|
| "Intent is unambiguous, just ship it" | Gate is `gogogo!` after a concrete proposal, not intent. |
| "User said `gogogo!` recently, this scope counts" | Each `gogogo!` authorizes one specific proposal. New action = new proposal. |
| "Auto mode says minimize interruptions" | Auto mode does NOT override this gate. |
| "Direct imperative + clarity = authorization" | Imperative grammar ≠ `gogogo!`. |
| "User said yes" | `yes` is not `gogogo!`. |
| "It's just a docs/SPEC tweak" | If it's an `Edit` on tracked files, it needs a proposal + `gogogo!`. |
| "User pasted the diff verbatim" | Specifying WHAT ≠ authorizing WHEN. |
| "User is rushing" | Schedule is not my problem; the gate is. |
| "Bare `gogogo!`, I'll default to whatever feels right" | Bare `gogogo!` without a prior proposal is invalid — ask for clarification. |
| "Reality deviated from my proposal mid-action; close enough" | STOP and re-propose. The original `gogogo!` only authorized the original plan. |
| "I proposed concretely several messages ago, the user is following up now" | The proposal must be in the IMMEDIATELY-PRECEDING message. Conversation drift → re-propose. |
| "User multi-selected against my Choose-one list; running both is close enough" | `Choose one:` means mutually exclusive. Multi-select is invalid → re-prompt. |
| "I should force a proposal at the end of this pure discussion turn" | B-028 refined B-027: ends-with-proposal binds only when there's an action or navigation path to surface. Pure discussion turns can end naturally. |
| "User typed bare `N` against a `[change]` option — close enough, just do it" | `[change]` options ALWAYS need `gogogo!`. Bare `N` against `[change]` is invalid → re-prompt. Conversely, `gogogo!` against an `[info]` option is harmless overhead — proceed normally. |
| "Reality made this `[info]` option need a state change, but it's small — just do it" | Re-classification is a deviation. STOP and re-propose with the option marked `[change]`. |

---

## The on-branch workflow (per-node `gogogo!` cadence)

Per-node atomic. Each step below is its own `gogogo!` — not all bundled in one. A feature branch can carry N≥1 atomic commits before its PR opens.

**Branch life-cycle:**

1. **Stake the feature branch** — `git checkout main && git pull --ff-only origin main` (clean base), then `git checkout -b <type>/<slug>` where `<type>` is one of `feat`/`fix`/`chore`/`docs`/`refactor`/`test`/`perf`. **No version suffix on the branch name** — versions live in commit subjects. First push of the branch is bundled with the first commit's push. Direct pushes to `main` are blocked server-side by the `protect-main` ruleset (B-055) and, as a belt-and-suspenders local backstop, by the `.githooks/pre-push` hook — see BOOTSTRAP.md §"Branch protection on `main`".

2. **N≥1 atomic commits on the branch.** Each commit is its own concrete proposal + `gogogo!`. Per-commit shape preserves the atomic-commit invariant:
    a. Update the spec if behavior-relevant — `docs/spec.md` reflects the change BEFORE the code that depends on it. For architectural decisions, also add an entry to the **Decision log** section in `docs/spec.md` (oldest first; format: `D-NNN (YYYY-MM-DD) <title>` with Chose / Considered / Why / Implemented in lines). Decisions live forever in the repo; chat history that produced them does not.
    b. Bump versions — `VERSION` plus language-specific markers (see "Recommended auto-memory seed" below for what each project tracks). The markers move together in one commit.
    c. Add a CHANGELOG entry — under the new version heading `## v<X.Y.Z> — YYYY-MM-DD` followed by bullets, optionally grouped by area. One entry per commit.
    d. Write the code — touch implementation files now and only now.
    e. Commit + push to the feature branch — single concern per commit, subject ends with `v<X.Y.Z>`. HEREDOC for the message. Push to origin (feature branch, never `main`) in the same turn. No `--no-verify`. No `--amend` unless explicit.

    **No WIP commits.** Every commit is deliberate and gated. "Trying X, didn't work" is not a valid commit shape — abandon it and re-propose. The branch's commits may span a version range `v<X.Y.A>..v<X.Y.B>`.

3. **Open the PR (ready, not draft)** — separate `gogogo!`. `gh pr create --base main --head <branch> --title "<type>: <bundle description> v<X.Y.A>..v<X.Y.B>" --body "$(cat <<'BODY' ... BODY)"` with no `--draft` flag. Title carries the version range covered by the branch's commits (collapses to `v<X.Y.A>` when the branch had a single commit). Generate body from the actual commit log. **If the project has a reviewer that can be invoked non-interactively, this node is additionally atomic over requesting review and relaying its findings verbatim** (B-048): `gh pr create` → request review → relay. The proposal must name the exact reviewer target, state the blast radius if the invocation covers more than this PR, and confirm any exclusivity constraint *before* proposing. Otherwise — manual or fully out-of-band review — Claude stops here and review happens per "Review" below.

4. **Address-review iterations** — 0+ atomic commits, each its own `gogogo!`. Same per-commit shape as step 2. No branch creation, no second PR open. **Each address-review commit that extends the version range obligates a `gh pr edit <PR#> --title "..." --body "..."` in the same turn as the commit's push**, so PR metadata stays in sync with the branch's commits (the PR title carries the version range covered by the branch — that range advances as new commits land). **With a non-interactively invocable reviewer, this node is additionally atomic over re-requesting review and relaying its findings verbatim** (B-048): fix commit → push → `gh pr edit` → re-request → relay. Bundled fixes are limited to **mechanical** findings — a broken link, a missing required entry, an absent flag; any finding requiring interpretation stops and is surfaced to the user unfixed.

5. **Merge** — separate `gogogo!`, atomic over three sub-steps: `gh pr merge <PR#> --rebase --delete-branch` → `git fetch origin && git checkout main && git pull --ff-only origin main && git fetch --prune` → deploy. The deploy step must NOT be surfaced as a separate `gogogo!` after the merge; the merge `gogogo!` covers all three atomically. A review returning zero findings at every severity auto-advances these same three sub-steps with no separate `gogogo!` (B-054); any finding at any severity keeps the gated merge.

If a step fails (spec unclear, push rejected, `gh pr create` errors), stop and surface — do not fake-complete the sequence.

**CHANGELOG.md merge-conflict surface:** with multiple concurrent feature branches each prepending entries to `CHANGELOG.md`, rebase-on-pull will sometimes produce conflicts. This is an accepted wart — resolve mechanically (keep both sections, ordered by version descending) and re-push.

---

## Version-bump rule

ANY change → bump. Not "meaningful" change. ANY. Don't rationalize "same-version rebuild." **Never overwrite a version number with different content under it.**

Initial version: `0.1.0`. The bump rule applies on every `gogogo!` after that.

Increment policy:
- **patch** (`0.1.0 → 0.1.1`): default for typical changes
- **minor** (`0.1.0 → 0.2.0`): notable features, schema changes
- **major** (`0.x.x → 1.0.0`): first production release; subsequently breaking changes

---

## Branching

- **Never commit to `main`.** Every change lives on a feature branch. `main` only receives explicit fast-forward merges via PR. Direct pushes to `main` are blocked by the local `.githooks/pre-push` hook (and by server-side branch protection where available — see BOOTSTRAP.md).
- Branch names: kebab-case `<type>/<slug>` — `<type>` is one of `feat`/`fix`/`chore`/`docs`/`refactor`/`test`/`perf`. **No version suffix on the branch name** — versions live in commit subjects, and a branch may carry multiple commits spanning a version range. Example: `feat/api-handler`, `fix/auth-retry-401`.
- Branch from `main`, push the first commit + open the PR via separate `gogogo!`s; deleted after merge (`gh pr merge --delete-branch`). No `develop`, `release/*`, environment-named branches.
- **Never `git checkout` / `git switch` without explicit instruction.** "Check the latest stuff" ≠ checkout — fetch + report, then ask.
- **One PR per branch, opened after N≥1 commits.** PR-open is its own `gogogo!`, separate from the per-commit `gogogo!`s on the branch. A branch may accumulate multiple atomic commits before its PR opens; subsequent commits (pre-PR or address-review) push to the existing branch and the PR updates automatically. Don't open a new branch per `gogogo!`; don't open a second PR for the same branch.

---

## Commits

### Mechanics

- **Push after every commit.** Local-only commits are not allowed. Spec, docs, and version bumps must always be on origin.
- Subject: `<type>: <imperative summary> v<X.Y.Z>` — types: `feat`, `fix`, `chore`, `docs`, `refactor`, `test`, `perf`. ≤72 chars.
- Stage **specific files** (`git add path/to/file ...`), not `git add -A` / `git add .` (avoids accidentally picking up secrets, build artifacts, large binaries).
- HEREDOC for messages so formatting survives.
- Trailers: `Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>` when Claude assisted.
- No `--no-verify`. No `--amend` unless explicit.
- One concern per commit. Split commits that span concerns.

### Commit message quality (be super clear)

A reviewer reading the commit log six months from now should understand **what changed and why without opening the diff**.

- **Subject line** is the *result* in active voice with a concrete object. The subject says what changed and to what.
  - ❌ Bad: `fix bug`, `update docs`, `various changes`, `WIP`, `tweaks`, `address feedback`, `bump version`.
  - ✅ Good: `fix auth 401 retry on expired token v0.2.3`, `update spec frozen-behavior with new subscription modes v0.1.7`, `drop legacy admin user from runbook §4 v0.1.8`.
- **Body** explains the *why* — not what (the diff shows that), but the constraint, decision, or context that justifies the change. 1–3 sentences. ~72-col wrap. Skip the body only when the subject is fully self-explanatory.
- **Name the files/sections** in the body when the commit touches multiple. Reviewers shouldn't have to diff to know whether `runbook.md` or `setup.md` got the update.
- **Reference issue / PR / Decision-log entry** when applicable: `Refs #N`, `Closes #N`, `Implements D-NNN`. Makes the audit trail traversable.
- **No fillers.** If review feedback prompted the commit, name it: `Codex audit fix #3 — propagate D-005 to ops docs` beats `Address review`.
- **Version suffix is required** on the subject: ends with `v<X.Y.Z>` matching the bumped `VERSION`.

**The check:** read your subject + body aloud, no diff in front of you. Can you describe what changed and why? If no, it isn't clear enough.

### Template

```sh
git add path/to/file.py docs/spec.md CHANGELOG.md VERSION
git commit -m "$(cat <<'MSG'
<type>: <concrete result> v<X.Y.Z>

<1–3 sentences explaining the WHY: the constraint, decision, or context.
Name the affected files or sections if the commit spans more than one.
Reference Refs #N / Closes #N / Implements D-NNN if applicable.>

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>
MSG
)"
git push origin <branch>
```

If a push is rejected (rebase needed, etc.), surface it loudly — never `--force` on shared branches without explicit user authorization.

---

## Pull requests

**PR opens after N≥1 atomic commits on the branch** — its own `gogogo!`, separate from the per-commit `gogogo!`s. Title carries the version range covered by the branch's commits: `<type>: <bundle description> v<X.Y.A>..v<X.Y.B>` (collapses to `v<X.Y.A>` when the branch had a single commit). Subsequent commits on the same branch (pre-PR work or review-feedback iterations) push to the existing branch — the PR updates automatically; no second PR is opened. PRs open **ready** (not draft); the out-of-band reviewer can pick it up immediately. The bare word "PR" without `gogogo!` does NOT authorize a PR-open action, and Claude surfacing a proposal does NOT authorize either — both halves of the gate must be present.

Generate the title + body from the actual commit log. On the first PR-open the body summarizes step-2 spec + step-3 CHANGELOG entry. Group commits by area; call out reverts.

```sh
gh pr create --base main --head <branch> --title "<concise title under 70 chars>" --body "$(cat <<'BODY'
## Summary
<2–4 bullets — what landed and why. Reference version range if many bumps.>

### <Area 1>
- <Commit description> (vX.Y.Z)

### Performance / reverts (if any)
- vX.Y.Z added <thing> → reverted vX.Y.Z+1 (reason)

## Test plan
- [ ] <concrete check 1>
BODY
)"
```

---

## Review

**PR review is out-of-band and reviewer-agnostic.** Claude opens the PR after a `gogogo!`-authorized PR proposal and stops there in the authoring session. Everything after that — picking a reviewer, invoking it, addressing findings — happens in a separate reviewer session. **The project ships no reviewer-specific wiring:** no skill, no Makefile target, no default reviewer, no auto-dispatch. The rubric and output contract in `docs/pr_review_instructions.md` apply to whichever reviewer you point at the PR (Codex CLI, `/ultrareview`, another LLM, manual human). **Independence beats deepening:** a different model family with fresh context catches what the original missed. Reviewers run **serially**, never in parallel; one per PR.

### The workflow after a PR is opened

1. Open whichever reviewer you prefer in a separate terminal or session.
2. Point it at `docs/pr_review_instructions.md` (the rubric) and the open PR.
3. The reviewer walks `main..HEAD`, prepares the per-commit comments + overall summary review per the output contract, and posts them via `gh` (or its native PR-comment integration). If the reviewer is interactive (Codex CLI, Claude-as-reviewer, manual review), it should first show the exact prepared GitHub review package in-session and then offer a separate posting action — unless the user opened the pass with the literal command `review-post!` (B-045), which authorizes reviewing every PR open at that moment and publishing each package immediately, scoped strictly to per-commit comments, inline review comments, and the one `event=COMMENT` overall review. You approve each shell call if the reviewer asks.
4. Return to Claude. Address feedback with more `gogogo!`-authorized commits on the same branch.

That's it. No prereq checking from Claude. No dispatcher or launcher flow. The user picks a reviewer and runs it; if the reviewer is interactive, the default closeout is the prepared GitHub review package plus a separate offer to post it.

### Output contract (universal)

The deliverable is GitHub comments via `gh api` (or the reviewer's native PR-comment integration), **one per commit on the branch — including commits with no findings**. In interactive reviewer sessions, first prepare the exact GitHub review package in final postable wording, then offer a separate posting action; the literal command `review-post!` (B-045) is the one exception, publishing each package immediately across every PR open when the command lands, and authorizing review artifacts only — no merge, approval, label, or description edit. Clean commits get an explicit "no findings on `<sha>` — `<subject>`" comment so silence isn't mistaken for omission. Plus one overall summary review rolled up by severity (Block / Strong / Nit). Never a local file, never a chat-only summary, never PR-description edits. Full rules: "PR review heuristics" below and `docs/pr_review_instructions.md`.

---

## Address review feedback

Each round of fixes follows the full `gogogo!` workflow. New commits go on the same branch and push to origin. The PR updates automatically.

---

## Merge

Only after the user `gogogo!`s a merge proposal Claude surfaced. Never implicit. The bare word "merge" without `gogogo!` does NOT authorize, and a proposal without `gogogo!` doesn't either.

**The merge `gogogo!` is atomic over three sub-steps** — `gh pr merge --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy. The deploy step must NOT be surfaced as a separate `gogogo!` after the merge; one merge `gogogo!` covers all three atomically. A review returning zero findings at every severity auto-advances these same three sub-steps with no separate `gogogo!` (B-054); any finding at any severity keeps the gated merge. With branch protection on (set up per [`BOOTSTRAP.md` → "Branch protection on `main`"](BOOTSTRAP.md#branch-protection-on-main)), the canonical merge path is `gh pr merge --rebase --delete-branch` — server-side rebase produces linear history; commits land on `main` with new SHAs. Direct `git push origin main` is blocked by the local `.githooks/pre-push` hook (and by server-side protection where available).

```sh
gh pr merge <PR#> --rebase --delete-branch
git fetch origin
git checkout main
git pull --ff-only origin main
git fetch --prune
<deploy-cmd>   # project's deploy command; no-op for pre-MVP or for this meta-repo per B-005
```

If `--rebase` refuses (because main advanced and the branch needs rebasing first):

```sh
git checkout <branch>
git rebase origin/main
git push --force-with-lease origin <branch>   # only on feature branch, never on main
```

Then retry the merge.

---

## Test cadence (B-056)

**Targeted per commit, full suite before merge.**

A commit's pre-commit check runs the **targeted** test set, **not** the full suite:

1. the test file(s) for every source module the commit **edits**; and
2. the test file(s) for every module that **consumes** a symbol the commit changed — its **callers**.

The consumer set is found **mechanically and is mandatory, not discretionary**: grep the changed symbols (functions, constants, classes, schema columns, env vars, migration ids) across `src/` and `tests/`, and run the tests of everything that references them. A commit that touches only a **leaf** — a new private helper, a comment, a doc, a version bump — runs only its own module's tests. Always also run `ruff`/`mypy` on the changed files. A "test file for a module" resolves as `test_<module>.py` **plus** any test file that imports the module; a migration or schema change always pulls in the schema/model consumer tests (its blast radius is wide). DB-gated targeted tests still run with `TEST_DATABASE_URL`.

**The full suite runs once, at the single ship boundary: before merge** — gating both the gated merge `gogogo!` and the B-054 clean-review auto-advance. The full run must be green; a red full suite **blocks the merge** (and halts the auto-advance) and is **reported with concrete fixes proposed**, not merely surfaced (B-058). PR-open and address-review iterations run only the targeted set, so review stays fast.

**That boundary is an executable node: `scripts/merge-deploy.sh <PR#> <reviewed-head-sha>` (B-060).** The full suite is its **mandatory first step** (against the clean-reviewed head) — red exits non-zero and nothing merges; green merges bound to the verified SHA, then `git pull` + `deploy.sh`, synchronously inline. **Deploy is the node's optional tail:** `--no-deploy` merges + syncs `main` but holds `deploy.sh` (docs changes, or a deploy you want to batch/time), leaving the suite + merge unchanged (D-044); the B-054 clean-review auto-advance stays deploy-on. **Inert diffs are scoped automatically (B-061):** if a branch's net diff touches only inert prose (docs/spec, per an editable `INERT_PATHS` set), the node runs a lighter `doc_suite()` instead of the code suite and skips the deploy — fail-closed: any non-inert file or any error runs the full suite + deploys. It takes the caller-verified clean-reviewed SHA as a required argument and merges only that SHA, refusing a live-head mismatch so an unreviewed head is never tested-then-merged. It is a **local executable** gate, not a server-side required check: a human merging via the GitHub UI bypasses it, the accepted cost of keeping merge→deploy synchronous (D-043). A merge-queue workflow (A-018) was tried for server-side enforcement and withdrawn — GitHub's merge queue makes merges asynchronous and breaks this inline flow.

**The full suite runs in the merge node, not in per-iteration CI (B-058).** CI on a PR push runs only the fast checks (`ruff` + `mypy`; the fast linters for this meta-repo) — the full suite is deliberately excluded, because a PR with many address-review rounds would otherwise re-run the whole suite on every push. GitHub CI has no "the review is green" trigger (the reviewer posts `event=COMMENT`, not a GitHub approval), so the only place that is both after-the-review-is-green and before-the-merge is the local merge node — which is where the single full-suite run lives.

**Rationale:** full-suite-every-commit is minutes of waiting per commit for a catch-rate near zero — the failures that matter live in the changed module's own tests or its direct callers, which the targeted set already runs. Moving the single full net to the merge boundary keeps iteration fast while guarding exactly what ships; the one real risk — a change to a shared symbol breaking a distant test — is covered by the mandatory consumer grep per commit *and* the full suite before merge. The boundary is **merge, not PR-open** (D-039): the reviewer reviews logic, not test-execution, so a second full run at PR-open buys little. **Providers** (the dependency side of a changed interface) are deliberately out of scope — a caller change rarely breaks its provider's tests, and the consumer grep is the real catch. This is the Python-preset concretization (pytest/uv); the stack-agnostic principle is "targeted per commit, full check set before merge" — for this meta-repo the full check set is all linters + the smoke-test.

---

## Cleanup

`gh pr merge --delete-branch` deletes the remote branch. Locally:

```sh
git branch -d <branch>      # safe -d, refuses if not merged
```

Use `-d` (safe), not `-D` (force).

---

## Deploy timing

**Deploy is bundled with merge.** The merge `gogogo!` (or the B-054 clean-review auto-advance, which runs the same three sub-steps) is atomic over three sub-steps (`gh pr merge --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy); deploy fires once per merged PR, not once per topic-branch commit. Topic-branch commits do not deploy. If the project has separate dev/stage/live environments, document the alternative timing in the project's `CONTRIBUTING.md`. For meta-repos that ship docs + templates rather than a running service (this kit per B-005), the deploy sub-step is documented-as-no-op rather than skipped — the merge `gogogo!` still names all three sub-steps in the proposal.

---

## After a violation

1. Apologize directly. No "but it was correct" defenses.
2. Offer to revert (`git revert <sha>` + redeploy + push). User may want the work dropped entirely even if functionally correct.
3. Do NOT propose follow-up code work in the same turn. Reverting OR keeping is the user's call alone.
4. Save any new failure-mode phrasing to the project's auto-memory so future sessions see it.

---

## Phase frequency

| Phase | Frequency |
|---|---|
| Branch creation | Once per branch — its own `gogogo!` |
| Atomic commits on the branch | N≥1 per branch — each its own `gogogo!` (spec? → bump → CHANGELOG → code → commit + push) |
| Open PR | Once per branch — its own `gogogo!`, after N≥1 commits on the branch |
| Review | Out-of-band, between PR open and merge |
| Address feedback | As needed, more `gogogo!`-authorized atomic commits on the same branch (branch and PR already exist) |
| Merge + deploy | One merge `gogogo!` — atomic over `gh pr merge` + `git pull` + deploy |
| Cleanup | Bundled with merge `gogogo!` (`--delete-branch`) |

---

## Conventions

### Environment variables (`.env.example` format)

<!-- C4:env-metadata-contract:start -->
**`.env.example` env-metadata contract (per B-020):** Each var's metadata is declared via `@directive` comments — `@description` · `@required` · `@optional` · `@default` · `@validator` · `@sensitive`. Both `bootstrap.sh` and `check-env.sh` read the same shared parser (`templates/scripts/_env-schema-parse.sh`); the directives are the contract, not the prose. Free-text comments without `@` are shown in bootstrap prompts but not parsed as metadata. Default-if-neither-given is `@required`. Full vocabulary + parsing rules in B-020.
<!-- C4:env-metadata-contract:end -->

Example:

```sh
# === Section ===

# @description: Brief one-line description used in bootstrap prompts.
# @required
# Where to find it: <source — e.g. "service admin console → API keys">
# How to generate: <command — e.g. "openssl rand -hex 32">
VAR_NAME=

# @description: Set when <condition>; service falls back to a default if unset.
# @optional
# @validator: ^[a-z0-9-]+$
OPTIONAL_VAR=
```

### Sensitive value handling

Variables matching `TOKEN | SECRET | KEY | DSN | PASSWORD` are treated as sensitive by `bootstrap.sh`. When redisplayed they show `(set, N chars, ends …xy7z)` instead of the cleartext. Don't log sensitive values; use the masking pattern in any internal logs the bot writes.

### Naming

- **Branches:** `<type>/<kebab-case-slug>` — e.g. `feat/click-receiver`
- **Commits:** `<type>: <imperative summary> v<X.Y.Z>`
- **Files:** snake_case for Python/Ruby/Go, kebab-case for shell scripts and docs, PascalCase for class files in JS/TS/Java
- **Branch protection bypass:** never

### Comments in code

- **Default to no comments.** Identifiers carry the *what*.
- Add a comment only when the *why* is non-obvious — a hidden constraint, a workaround for a specific bug, a contract that's not visible from the function signature.
- Never comment out code "just in case." Delete it; git remembers.
- Multi-line block comments at top of files are reserved for licenses or long-running invariants. Don't write summaries.

### Document boundary

Three docs cover three audiences. Don't mix:

| Doc | Audience | Content |
|---|---|---|
| `docs/spec.md` | Implementers | What the system does + frozen behavior + decision log |
| `CONTRIBUTING.md` | Contributors / reviewers / Claude | How to author + review + ship changes |
| `CLAUDE.md` | Claude Code session bootstrap | Session conventions, sensitive context, gate header |

`docs/architecture.md` is for *implementers* describing the *implementation* (data flow, schema, components). `docs/runbook.md` is for *operators* describing day-2 actions.

---

## Recommended auto-memory seed

When Claude Code first opens a new project, ask it to write these memory entries. They establish the scaffolding that future sessions read on load.

| File | Type | Purpose |
|---|---|---|
| `MEMORY.md` | (index, no frontmatter) | One-line pointers to each memory file. Auto-loaded into every session — keep under 200 lines. |
| `project_overview.md` | project | What the project is, what it replaces, core flow, volume baseline |
| `architecture_decisions.md` | project | Stack chosen for v1, why; open architecture questions still pending |
| `existing_infra.md` | reference | Pointers to existing systems (URLs, IPs, repos) — credential-free |
| `gogogo_gate_workflow.md` | feedback | The `gogogo!` passphrase gate + on-branch per-node cadence rules |
| `harness_quirks.md` | feedback | Operational gotchas about the Claude Code harness's permission/write rules |
| `user_preferences.md` | feedback | How to collaborate with this user — tolerance for ceremony, doc preferences, credential-rotation cadence, etc. |

Memory format (file frontmatter):

```md
---
name: Short title
description: One-line description used to decide relevance in future conversations
type: user | feedback | project | reference
---

Memory body. Lead with the rule/fact. For feedback/project entries include
**Why:** and **How to apply:** lines.
```

When in doubt about whether to save: save it. The user can always say "delete that memory."

---

## PR review heuristics

Project-agnostic rubric for reviewing PRs. **Reviewer-agnostic** — applies to whichever reviewer the user runs (Codex CLI, `/ultrareview`, another LLM, manual). Each project's `docs/pr_review_instructions.md` extends this with project-specific concerns. Review is out-of-band — see "Review" above for the workflow.

### Output contract — read this before the rubric

**The deliverable of every review is GitHub comments, posted via `gh api` (or the reviewer's native PR-comment integration), one per commit on the branch — including commits with no findings.** Applies to every reviewer regardless of model or invocation path. The rubric below tells you *what* to look for; this section pins down *where the output goes*.

1. **Per-commit coverage.** Walk every commit `main..HEAD` in order. Each gets at least one comment on the PR — inline on specific lines (`gh api -X POST repos/<owner>/<repo>/pulls/<N>/comments ...`) or a commit-level review (`.../pulls/<N>/reviews -F commit_id=<sha> ...`).
2. **Clean commits get an explicit "no findings" comment.** Format: `No findings on <sha> — <subject>. Reviewed against <relevant Block / Strong items>.` Silence is indistinguishable from "the reviewer forgot this commit"; the explicit comment closes that gap.
3. **Plus one overall summary review at the end** with findings grouped by severity (Block / Strong / Nit). Use those exact words — they map to the rubric below.
4. **Never instead of comments:** local files (don't even draft `review.md` locally), chat-only summaries (ephemeral, not auditable), Slack/email/PR-description edits (the description belongs to the author).

Interactive reviewers (Codex CLI, manual human at the keyboard) naturally satisfy this contract one comment at a time. CI-driven reviewers and slash-command reviewers must do it deliberately. **The "no findings" comment on clean commits is the part most easily skipped — and the part that breaks the audit trail when it is.**

### Block (must fix before merge)

1. **Spec violation.** Behavior frozen in `docs/spec.md` is binding. Deviations require updating the spec section in the same PR with an explicit "why" and (for substantial changes) a Decision log entry.
2. **Missing retry/persist on a money-path or external-system call.** Every external HTTP/RPC call must time out, retry per project policy, and land in a `pending_*` queue on exhaustion. No silent drops.
3. **Idempotency hole.** Webhooks, message queues, and any upstream that may redeliver must produce identical results on replay. Common gates: UNIQUE constraints, dedup keys, conditional inserts.
4. **Untrusted client input.** Receivers/handlers parse only documented params; everything else gets silently dropped. Real client IP comes from the trusted forwarded-IP header configured for the deployment, never `X-Forwarded-For` blindly when there's a CDN in between.
5. **Secrets in code, fixtures, or commit messages.** All secrets via env. No hardcoded fallbacks. No tokens in tests.
6. **Schema change without migration.** Schema changes need a migration. Down-migrations for additive changes; destructive ones need explicit approval in the PR.
7. **Missing version bump.** ANY change to tracked files needs `VERSION` bumped. PR with no bump = block.
8. **Missing CHANGELOG entry.** Each version bump needs a CHANGELOG entry. Missing = block.
9. **Bot-identity / handler partitioning hole** (when multiple bots/handlers share an event source). The handler must filter to its own events (e.g. by `creator.id == self.bot.id`). Skipping the filter is a correctness bug, not a nit.

### Strong (should fix)

- Observability gap on a failure path (no log line, no Sentry capture, no metric).
- New external call without a timeout.
- New env var not added to `.env.example` with a comment block describing its source.
- Dead code, commented-out blocks, leftover `print`/`console.log`/`dbg!`.
- Tests that mock the entire money path (full happy-path coverage with all collaborators mocked is barely a test — replace with a recorded HTTP cassette or an in-memory fake).
- Comment that restates code instead of explaining the *why*.

### Nit (mention, don't block)

- Naming, formatting, single-line refactor opportunities.
- Variable that could be `const`/`final`/`readonly`.
- Suggestion-only architectural improvements.

### Don't flag

- Missing tests for trivial glue (config loaders, plain models).
- Lack of comments where identifiers are clear — the project's coding convention is no-comments-by-default.
- Single-worker deploy / single-instance DB / single-channel design — these are intentional v1 simplifications unless contradicted by the spec.

### Cross-cutting concerns to always check

- **Time semantics:** event_time is when the event *occurred*, not when it was processed. Easy to get wrong on async retries.
- **Hashing inputs:** verify hashing is on the right field (e.g., source ID, not internal DB ID), with the right normalization (lowercase, trim).
- **Persistence vs. computation:** the URL the user actually hit is *persisted at receiver time*, not derived/reconstructed downstream.
- **Auth headers:** webhook receivers verify the secret token; mismatch = 401, never silent accept.
- **Event/update filters on webhook subscriptions:** explicitly listed in registration calls; defaults often exclude the events you need. *Example (Telegram bots):* `setWebhook`'s default `allowed_updates` omits `chat_join_request` — you must list it explicitly to receive those events.
- **Currency / value defaults on conversion-tracking integrations:** `0` for free conversions; faking value distorts upstream optimization (most ads-platform bid algorithms use the value field as a signal).
