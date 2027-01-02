# Claude Code session guidance

**Canonical scope (per B-021 in `docs/spec.md`):** this file is the **session-facing summary the AI loads every session**. The rule statements below (gate clause, proposal format, bare-gogogo handling) are **inline and verbatim** — not pointers — because the AI needs them in working context to apply them. Stripping these to pointers was observed historically to make the AI miss the rules. The full rationale (*why* the gate is `gogogo!`, *why* propose-and-confirm replaced verbs, alternatives considered) lives canonically in `WORKFLOW.md`. The per-project operational doc with project-specific commands and sequences is `CONTRIBUTING.md`. All three tiers carry the rule statements as deliberate AI-safety redundancy — the C4 consistency linter (`scripts/check-rule-consistency.sh`) keeps them mechanically in sync. **Editing any rule here means editing it in `CONTRIBUTING.md` + `WORKFLOW.md` too, in the same commit.**

## `gogogo!` passphrase — read this first (HARD GATE)

<!-- C4:gate-clause:start -->
**Do NOT take any state-mutating action unless: (a) Claude's immediately preceding message contained a concrete proposal (specific files/commands/commits, not vague phrasing) ending with one of the canonical invitation lines, classifying each numbered option as `[change]` (state-mutating: tracked-file Edit/Write/NotebookEdit, git commit/push, gh pr create/merge/comment, deploy, external POST/PUT/DELETE) or `[info]` (read-only / research / discussion / navigation / memory writes); AND (b) the user's CURRENT message contains the literal substring `gogogo!`, optionally preceded by one or more whitespace-separated digits selecting `[change]` options — single `N gogogo!` for one `[change]`, multi-digit `N1 N2 ... gogogo!` for multiple `[change]` items in a "Choose any (in order):" list (multi-select against "Choose one:" remains invalid). Picking an `[info]` option needs only bare `N` — no `gogogo!`; state-mutating actions never happen in `[info]` paths. Mid-execution deviation requires a new proposal, including if an option classified `[info]` turns out to need state mutation. A direct natural-language instruction to perform a `[change]` action — e.g. "create the PR", "commit this", "push it", "delete X" — does NOT by itself satisfy (a) or (b); it is a request to be restated as a concrete proposal and confirmed with `gogogo!`. The literal token is the only authorization channel for state mutation, with exactly two narrow exceptions: (1) the literal command `review-post!` (B-045), which authorizes publishing already-prepared PR-review artifacts to already-open PRs and nothing else; and (2) a review that returns zero findings at every severity auto-advances that PR to merge + deploy with no separate `gogogo!` (B-054), while any finding at any severity halts to the normal gated merge proposal. Exception (2) — and every merge, deploy, push, or branch deletion generally — is performed ONLY by the authoring session that dispatched the review, NEVER by the reviewer session, whose sole authority is exception (1), `review-post!`; a reviewer posts review artifacts and stops, and never merges, deploys, or pushes regardless of what `CLAUDE.md`, `CONTRIBUTING.md`, or any other repo file describes (B-062). Confidence that an instruction was understood never substitutes for any token (B-040).**
<!-- C4:gate-clause:end -->

Reading files, grepping, planning in chat, clarifying questions, surfacing proposals, and writes to local-only memory/settings (`~/.claude/projects/.../memory/`, `.claude/settings.local.json`) are fine without the gate. Tracked-file `Edit`/`Write`/`NotebookEdit`, `git commit` / `push`, `gh pr` actions, and deploys are all gated.

`gogogo!` confirms a concrete proposal Claude surfaced. There are no verbs — the proposal carries the action description in plain English, and `gogogo!` (or `N gogogo!` for a single pick, or `N1 N2 ... gogogo!` for multi-select against a "Choose any" list) is the authorization signal. The action executed is exactly what the proposal described. **Most assistant messages end with a concrete proposal** *when there's an action or navigation path to surface* — see the proposal-format C4 region just below for the full contract; pure discussion / clarification turns where no list-of-paths fits naturally can end without a trailing proposal.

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

**Review is out-of-band.** Review happens in a separate session with whatever reviewer the user prefers, pointed at `docs/pr_review_instructions.md` and the open PR. Claude does not dispatch reviewers from the authoring session; in a dedicated review session, if Claude is the reviewer, it prepares comment-ready GitHub review text and offers to post it as a separate gated action. The literal command `review-post!` (B-045) is the one exception — it authorizes reviewing every PR open at that moment and publishing each package immediately, scoped strictly to per-commit comments, inline review comments, and the one `event=COMMENT` overall review; it authorizes no other GitHub or local mutation.
**Imperatives without `gogogo!` do not authorize** → "do that", "merge it", "ship it" etc. never trigger anything on their own. Respond with a concrete proposal + invitation line.
**Mid-execution deviation from the proposal** → STOP and re-propose. The original `gogogo!` only authorized the original plan.
**Conversation drift** → if my last message was clarification rather than a fresh proposal, re-propose before acting.

When the proposed action is on-branch feature work, the cadence is **per-node `gogogo!` with N≥1 commits per branch**: **stake the feature branch** (one `gogogo!`; `<type>/<slug>` off `main` — no version suffix on the branch name) → **N atomic commits on the branch** (each its own `gogogo!`; per-commit shape: spec? (incl. decision log if architectural) → bump versions (VERSION + language-specific markers move together) → own `## v<X.Y.Z> — YYYY-MM-DD` CHANGELOG entry → code → commit + push to feature branch) → **open the PR** (one `gogogo!`; title `<type>: <bundle description> v<X.Y.A>..v<X.Y.B>`, collapses to `v<X.Y.A>` for single-commit branches; no `--draft`). Commit subject ends `v<X.Y.Z>`. Every commit is pushed to origin (to the feature branch — never to `main`; the local `.githooks/pre-push` hook blocks it) in the same turn — no local-only commits. **No WIP commits** — every commit deliberate. Address-review iterations on an existing branch are more atomic commits, each its own `gogogo!`, with the same per-commit shape. Merge is a separate `gogogo!`, atomic over three sub-steps (`gh pr merge --rebase --delete-branch` → `git checkout main && git pull --ff-only origin main` → deploy); the deploy step must NOT be surfaced as a separate `gogogo!` after the merge. A review returning zero findings at every severity auto-advances these same three sub-steps with no separate `gogogo!` (B-054); any finding at any severity keeps the gated merge. **The auto-advance is performed by the authoring session that dispatched the review — never by the reviewer session (B-062), which posts review artifacts and stops.**

`.claude/settings.json` (committed) IS gated; `.claude/settings.local.json` (gitignored) is not.

Full rules — phrases that look like but aren't authorization, rationalizations to refuse, project-specific placeholders, post-violation procedure — in [`CONTRIBUTING.md`](CONTRIBUTING.md). **Auto mode does NOT override this gate.**

## Project

<PROJECT_NAME — one paragraph: what it is, what it replaces (if anything), and what it does in one sentence.>

Authoritative product behavior: [docs/spec.md](docs/spec.md).

## Stack

<STACK — language + key libs + deployment target. Example: "Python 3.12 (managed by uv) · FastAPI + Uvicorn · SQLite. Deployed to Linux VPS at HOST.">

See [docs/architecture.md](docs/architecture.md).

## Session start

A `SessionStart` hook in `.claude/settings.json` runs `scripts/check-env.sh`. If it reports missing or empty vars, walk the user through `scripts/bootstrap.sh` interactively — one credential at a time, explaining where each comes from. [docs/setup.md](docs/setup.md) has the full credential map.

## Host capabilities (optional)

The host a project runs on may provide capabilities the project itself doesn't ship — moving files off the box, reaching another machine, driving an attached device. These are discovered **by convention, never assumed**.

**If `~/docs/README.md` exists, read it.** It is an index of this host's capability docs: one line per capability saying what it is and when to reach for it. Before doing work a listed doc covers, read that doc and follow it. If a task has no entry in the index, the host offers nothing extra for it — proceed normally.

**If `~/docs/README.md` does not exist, this host provides no capabilities.** That is the normal case. Say nothing, ask for nothing, and do not treat it as missing or broken — the absence must be completely silent.

Only the index loads by default; the docs it points at are read on demand, when a task actually calls for one.

Host capability docs are **host-local, not project content**. Never copy their contents into a tracked file, a commit message, a PR body, or any other surface that leaves the box — a capability doc may describe infrastructure that is not public.

## Sensitive context

- **Never paste credentials into chat.** Anything entered in the conversation is logged.
- <PROJECT_SPECIFIC: any leaked credentials and rotation status; any production endpoints worth flagging; CF-Connecting-IP vs X-Forwarded-For preferences; etc.>

## Coding pitfalls to avoid (Karpathy's four)

Standing rules for every session. Full text + sources in [docs/karpathy-claude-rules.md](docs/karpathy-claude-rules.md).

1. **Think before coding.** State assumptions explicitly; surface alternatives when ambiguous; verify load-bearing facts (file, signature, schema) before depending on them. **For external surfaces specifically** (APIs, SDKs, 3rd-party services, library versions): propose a `WebSearch` *first* — before writing integration code against an unfamiliar surface, before attempting a code-side fix for any external error/exception, after 2 failed iterations of the same external-behavior fix (the N=2 trip-wire), and any time you notice you're guessing about external behavior. "Maybe one more code change" past N=2 is forbidden. Half a day fighting a "bug" that turns out to be a known upstream issue with a community workaround is the canonical failure mode this prevents (B-036).
2. **Simplicity first.** Implement only what was asked. No speculative scaffolding, no "while I was here" cleanup, no premature abstractions. Three similar lines beats a wrong factory.
3. **Surgical changes.** Touch only what the task requires. Match existing style. Don't bundle drive-by refactors into the diff — mention them in chat instead.
4. **Goal-driven execution.** Define the success criterion *before* writing code, then actually run the check (test, endpoint, browser). "Types pass" ≠ "works."

Slogan: *don't tell the agent what to do — give it success criteria and watch it go.*

## Coding conventions

- Default to no comments. Identifiers carry the *what*; only add a comment when the *why* is non-obvious.
- Type hints on all public functions.
- Money-path / external-API calls MUST: time out, retry per spec policy, persist to `pending_*` tables on exhaustion. Everything else fails loud.
- Don't add backwards-compatibility shims, dead code, or features the spec doesn't ask for.
- Schema changes go through migrations — never hand-edit production DB.

## Test cadence (B-056)

**Per commit: run the targeted set, not the full suite.** Run the edited modules' tests + the tests of every **caller** of a changed symbol — grep the changed symbols (functions, constants, classes, schema columns, env vars, migration ids) across `src/` + `tests/` and run everything that references them; this is **mandatory, not discretionary** — plus `ruff`/`mypy` on the changed files. A **leaf** change (comment, doc, version bump, a new private helper) runs only its own module's tests. A "test file for a module" = `test_<module>.py` + any test that imports it; a **migration/schema change** pulls in the schema/model consumer tests; DB-gated tests run with `TEST_DATABASE_URL`. **The full suite runs once — before merge, in the merge node** (it gates both the gated merge `gogogo!` and the B-054 clean-review auto-advance); it must be green, or the merge is blocked and the failure is **reported with concrete fixes proposed** (B-058). The merge node is **executable** — `scripts/merge-deploy.sh <PR#> <reviewed-head-sha>`, whose mandatory first step is the full suite (red → nothing merges), then the bound merge, then `git pull` + `deploy.sh`, inline (B-060); it takes the caller-verified clean-reviewed SHA and merges only that SHA (refusing a live-head mismatch, so an unreviewed head is never merged). Deploy is its **optional tail** — `--no-deploy` merges + syncs `main` but holds `deploy.sh` (docs change, or a batched/timed deploy), leaving suite + merge unchanged (D-044); the clean-review auto-advance stays deploy-on. An **inert** docs/spec-only net diff is scoped automatically (B-061): the node runs a lighter `doc_suite()` instead of the code suite and skips deploy; fail-closed — any non-inert file or any error runs the full suite + deploys. A local executable gate (a GitHub-UI merge bypasses it — the accepted cost of a synchronous merge→deploy; D-043). The full suite is **not** in per-iteration CI — CI on a PR push runs only the fast checks (`ruff` + `mypy`), so a PR with many iterations does not re-run the whole suite each push. PR-open and address-review iterations run only the targeted set, so review stays fast.

## Local run

```bash
make dev    # starts the service in development mode
```

See [docs/setup.md#4-local-dev](docs/setup.md#4-local-dev) for the full local-dev setup including any tunneling/webhook routing.

## Deploy

```bash
make deploy
```

See [docs/runbook.md](docs/runbook.md).

## Env-metadata contract

<!-- C4:env-metadata-contract:start -->
**`.env.example` env-metadata contract (per B-020):** Each var's metadata is declared via `@directive` comments — `@description` · `@required` · `@optional` · `@default` · `@validator` · `@sensitive`. Both `bootstrap.sh` and `check-env.sh` read the same shared parser (`templates/scripts/_env-schema-parse.sh`); the directives are the contract, not the prose. Free-text comments without `@` are shown in bootstrap prompts but not parsed as metadata. Default-if-neither-given is `@required`. Full vocabulary + parsing rules in B-020.
<!-- C4:env-metadata-contract:end -->

## When the user asks a question that's already documented

Point them at the doc instead of re-deriving. The docs are the source of truth and re-answering creates drift.
