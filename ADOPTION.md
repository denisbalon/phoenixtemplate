# Adoption journal

**What changed in the kit that a project already built from it should pick up.**

This is not a changelog — [`CHANGELOG.md`](CHANGELOG.md) records every kit change, most of which consumers never need to touch (doc sweeps, linter work, meta-repo housekeeping). This file lists only changes that require action in a **consuming project**, one entry per adoptable change.

**If there is no entry for something, there is nothing to adopt.** Silence here is a positive statement, not an omission.

## How to use it

From a session in a consuming project, run the skill:

```
/updates
```

It fetches this file, reads the project's **adoption watermark** (`.claude/kit-adopted-through` — the highest entry you have already decided on), runs each newer entry's **Check** against the project you are in, and reports only what is missing — one line if nothing is. Entries at or below the watermark are settled and never re-surface. Nothing is applied automatically: read, decide, then adopt through the normal `gogogo!` flow, which also advances the watermark.

### Don't have `/updates` yet?

The skill is itself something to adopt (entry A-003), so a project created before v1.48.0 cannot use it to learn about itself. Install it once, directly:

```sh
# for every project on this machine (recommended — one install, applies everywhere)
curl -fsSL --connect-timeout 10 --max-time 60 https://raw.githubusercontent.com/denisbalon/phoenixtemplate/main/templates/.claude/skills/updates/SKILL.md \
  --create-dirs -o ~/.claude/skills/updates/SKILL.md

# or for this project only
curl -fsSL --connect-timeout 10 --max-time 60 https://raw.githubusercontent.com/denisbalon/phoenixtemplate/main/templates/.claude/skills/updates/SKILL.md \
  --create-dirs -o .claude/skills/updates/SKILL.md
```

Projects bootstrapped from the kit at v1.48.0 or later already have it.

Failing that, this file is readable on its own — each entry's **Check** is a plain command you can run by hand.

## Rules

- **Entries are per adoptable change, not per commit or per version.** A rule introduced in one commit and swept across prose mirrors in the next is one entry, not two — adopting half of it leaves the project self-contradictory.
- **An entry is created when the change merges**, not when it is committed. Unmerged work is not adoptable, so it is not listed. A branch that sat unmerged for months gets its entry at merge time and appears after everything already merged, regardless of the version numbers it carries.
- **Entry IDs (`A-NNN`) are assigned in merge order** and never reused or renumbered. A project records the highest entry it has **decided** on (adopted *or* deliberately skipped) as its **watermark** in `.claude/kit-adopted-through` — an ID (`A-015`), not a kit version, because with per-commit version bumps and rebase merges a long-lived branch can land commits numbered below what is already on `main`, so version numbers do not reliably order. `/updates` skips every entry at or below the watermark and only Checks newer ones (B-057); the adoption proposal advances it.
- **Adoption is optional unless an entry says otherwise.** Skipping an entry must leave the project in a coherent state.
- **C4 regions:** replace only regions your project already has. Some projects deliberately drop a region that does not apply to them, and re-adding it re-imposes a rule they removed on purpose. C4 regions must match the kit **byte-exact** across every tier the project carries them in, or `scripts/check-rule-consistency.sh` fails.

---

## A-025 — the review skill relays from GitHub only; the dispatch writes no output file

**Merged:** 2027-01-02 · **Kit version:** v1.68.0 · **Spec:** D-051 in [`docs/spec.md`](docs/spec.md)

**What:** The `review` dispatch hardcoded `--output-last-message /tmp/codex-review.txt` — a **fixed, shared** path. On a multi-project box where several sessions run reviews, concurrent dispatches clobber that one file, so a session reading it relays **another session's** output (observed 2027-01-02: a phoenixtemplate review was read by a concurrent phoenixtgdashboard dispatch). Codex posts every artifact to GitHub itself (including its summary review), so the file was a redundant second source of truth anyway. D-051 removes it: step 3 dispatches `codex exec resume <uuid> "review-post!"` with **no** output file (passing a per-dispatch `PHX_REVIEW_RUN_ID` nonce via the environment), and step 4 is hardened — **GitHub is the only source of truth**; never read a local file; whether the run posted anything is decided by a **pre-dispatch id snapshot** (not by tip-absence — the head may have moved), and the auto-advance verdict must carry this dispatch's run-id, not merely a post-snapshot id.

**Affects:** `.claude/skills/review/SKILL.md` (steps 3–5) **and** `docs/pr_review_instructions.md` (output-contract item 4 — the reviewer must echo the `run-id:` trailer the skill's step 5 now requires) **if you ship per-project copies**; and any host-local dispatch rule you keep (e.g. a `CLAUDE.md` that spells out the `codex exec resume … --output-last-message …` line). **Both sides of the run-ID contract must move together** — the skill *consumes* `run-id:`, the rubric *emits* it; adopting only the dispatcher leaves clean reviews posting fine but **never auto-advancing**. A user-level review skill symlinked to the kit picks up the skill change automatically, but the rubric ships per-project. Non-C4. Inert for projects with no Codex review dispatcher.

**Check:** `SK=~/.claude/skills/review/SKILL.md; [ -e "$SK" ] || SK=.claude/skills/review/SKILL.md; if [ ! -e "$SK" ]; then echo 'inert (no active dispatcher)'; elif grep -q 'GitHub is the only source of truth' "$SK" && grep -q PHX_REVIEW_RUN_ID "$SK" && [ -e docs/pr_review_instructions.md ] && grep -q 'run-id:' docs/pr_review_instructions.md; then echo adopted; else echo not-adopted; fi`  (resolves the **active** dispatcher in Claude Code's own precedence order — the **personal** `~/.claude/skills/review/SKILL.md` wins when both a personal and a project `review` skill exist, so check it **first**, falling back to project-local; `inert` only when **neither** exists. When a dispatcher is active it verifies **both sides** of the run-ID contract: the skill carries the GitHub-only marker **and** consumes `PHX_REVIEW_RUN_ID`, **and** the project rubric `docs/pr_review_instructions.md` exists and emits the `run-id:` trailer — a missing rubric under an active dispatcher is `not-adopted`, since clean reviews would post but never auto-advance. A positive marker, not the absence of `output-last-message` (which still appears in the prohibition prose); also confirm no host-local dispatch rule still passes `--output-last-message`.)

**Adopt:** re-sync **both** [`templates/.claude/skills/review/SKILL.md`](templates/.claude/skills/review/SKILL.md) (the host copy is usually a symlink, so editing the template updates it live) **and** [`templates/docs/pr_review_instructions.md`](templates/docs/pr_review_instructions.md) (item 4's `run-id:` trailer — the reviewer session must re-read it so it emits the trailer step 5 requires), and drop any `--output-last-message`/redirect-to-file from a host-local dispatch rule. Relay strictly from GitHub thereafter. If you run the B-054 auto-advance, the rubric update is **required** (without it a clean review never carries the run-id, so it never auto-advances).

**Skip if:** you don't run a non-interactive Codex review dispatcher (no `review` skill), or you only ever run one review at a time on a single-project box — then the shared path never collides. Even so, removing the file is harmless and keeps one source of truth.

---

## A-024 — the clean-review status must come from a separate reviewer identity (hook verifies the issuer)

**Merged:** 2027-01-02 · **Kit version:** v1.67.4 · **Spec:** B-063, D-049, D-050 in [`docs/spec.md`](docs/spec.md)

**What:** The A-023 approval hook trusted the `phoenix/clean-review=success` status by its *state* alone. But a commit status is settable by **any** push-access credential — so if your reviewer, PR author, and authoring session are the **same GitHub identity**, the authoring credential can set that status itself and satisfy the hook with **no independent review** (PR #36 :101). The status proved nothing. v1.67.4 closes this: the hook now verifies the status's **issuer** (`creator.login == PHX_REVIEWER_LOGIN`, and **≠ the PR author**), requires the status to be **bound to the PR** via its `target_url`, resolves the base-branch `scripts/merge-deploy.sh` bytes **server-side** (not a local `origin/<base>` ref — :95), and treats a later reviewer **flip to `state=failure`** as invalidating a stale success (:29). For this to work, your reviewer session must post under a GitHub account distinct from the author. **Honest caveat (D-050):** on a shared-root host the authoring session can read the reviewer's token and still forge the status — the separate identity removes casual self-approval and makes review attributable, but full soundness needs OS-level isolation or an off-box reviewer.

**Affects:** `.claude/hooks/approve-merge-deploy.sh` (re-sync — new issuer/`target_url`/server-base logic + `PHX_REVIEWER_LOGIN`), **`scripts/merge-deploy.sh`** (re-sync — `--require-clean-review` flag, main-only base, mutation-boundary revalidation; the hook's base-blob check trusts whatever node is on `main`, so an **older** node without these checks would be approved and the guarantees would not run), `docs/pr_review_instructions.md` (item 6 — REST base capture + `target_url` + flip-to-`failure`), `.claude/skills/review/SKILL.md` (dispatch authenticates as the reviewer identity; auto-advance passes `--require-clean-review`) if you ship copies, **if** you run the B-063 hook. Non-C4. Inert for projects not using the hook.

**Check:** `grep -q 'PHX_REVIEWER_LOGIN' .claude/hooks/approve-merge-deploy.sh 2>/dev/null && grep -q -- '--require-clean-review' scripts/merge-deploy.sh 2>/dev/null && echo adopted || echo not-adopted`  (both the hook **and** the revalidation-contract merge node must be in place — enabling the hook over an older `scripts/merge-deploy.sh` approves a node that never runs the boundary checks)

**Adopt:** **(1)** provision a **separate GitHub identity** for the reviewer — a machine/bot account (GitHub permits one alongside your personal account), added to the repo as a **Write** collaborator; **(2)** give your reviewer (Codex) session that account's credential so its `gh` authenticates as the bot — simplest is a classic PAT (`repo, read:org, workflow`) in a host-local file and `GH_TOKEN="$(cat <path>)"` on the review dispatch (never commit the token); **(3)** re-sync **both** `templates/.claude/hooks/approve-merge-deploy.sh` **and** `templates/scripts/merge-deploy.sh` (the node must carry the `--require-clean-review` flag + mutation-boundary revalidation **before** you enable the hook — the hook trusts whatever node is on `main`), and export **`PHX_REVIEWER_LOGIN=<bot-login>`** in the authoring shell (the login must differ from the PR author and match the status issuer); leave **`PHX_TRUSTED_BASE`** at its default `main` — the merge node (`merge-deploy.sh`) syncs and deploys `main`, so it supports only main-based PRs and refuses any other base; pointing `PHX_TRUSTED_BASE` at a non-main branch would let the hook approve a merge the node then deploys from the wrong branch (PR #36 :110). Non-main targets await the node learning to deploy the verified base; **(4)** re-sync `docs/pr_review_instructions.md` item 6 so the reviewer sets `-f target_url=…/pull/<N>` **and** `-f description="zero findings; base=<baseRefOid>"` on the clean status, and flips to `failure` on a later finding; **(5)** if you ship `.claude/skills/review/SKILL.md`, re-sync its step 3 (dispatch-as-reviewer-identity note). Verify with the hook functional tests (issuer == `PHX_REVIEWER_LOGIN` ≠ author + `target_url` bound to this PR + `base=` == live base + PR targets `PHX_TRUSTED_BASE` → `allow`; issuer == author, issuer ≠ reviewer, `target_url` on another PR, `base=` mismatch, non-trusted base, latest status flipped to `failure`, or `PHX_REVIEWER_LOGIN` unset → no output). **This supersedes A-023's single-identity assumption** — if you adopted A-023, adopt this too, or your clean-review signal is forgeable by the authoring session.

**Merge-time authorization window (disclose before enabling):** the merge node re-validates head + base + clean-review verdict as adjacently as possible right before merging, but it **cannot pin the base or the verdict through the merge** — GitHub's merge API pins **only the head** (`--match-head-commit`). So between that last validation and the merge (no script-enforced time bound) the base can advance (another PR merging into `main`) or the reviewer can revoke the verdict (possible even in a single-operator workflow), and the merge can still proceed. A server-side rule **reduces** this but does **not** fully close it. A **required `phoenix/clean-review` status check** + **require-up-to-date** on `main` — under a **merge identity that is subject to the branch rules** (not one granted bypass; bypass is a repo-config choice, and admins bypass by default, as `denisbalon` does in this kit's own repo) — makes GitHub refuse a merge whose head lacks a `success` in that context. But GitHub checks only the **context state on the commit**: it does **not** verify the `target_url` (PR) or `description` (reviewed-base) the local hook reads — those are display metadata — so for two PRs sharing a head SHA the *other* PR's success can satisfy GitHub's rule, and require-up-to-date checks base *inclusion*, not the status's reviewed base. **No native-GitHub rule verifies PR + reviewed-base + current verdict together.** So this is a **mitigation, not a guarantee**, and a per-repo decision: run the auto-advance only if you accept the residual window (as this repo does, D-050) — tightening it with the required-check/up-to-date rule under a non-bypass merge identity if you want — knowing the PR/base binding remains locally-checked, not server-enforced. It is the same class as the shared-host residual trust this entry already documents (a root/admin actor the kit cannot fully constrain from inside).

**Skip if:** you don't run the B-063 hook (A-023 skipped) — then there is no status to verify and this is inert; **or** you deliberately accept the single-identity residual trust and don't want a second account — but then the hook's `:101` protection is absent and an accidental authoring-session status write can auto-deploy, so this is not recommended where the hook is live.

---

## A-023 — a PreToolUse hook unblocks the merge→deploy auto-advance from auto-mode's classifier (install in MANUAL mode)

**Merged:** 2027-01-01 · **Kit version:** v1.67.0 · **Spec:** B-063, D-047 in [`docs/spec.md`](docs/spec.md)

**What:** Claude Code's auto-mode "Destructive or Unwanted Actions" classifier blocks the B-054 clean-review auto-advance, because `scripts/merge-deploy.sh` merges a PR and deploys to a live host — a second, context-blind gate that can't see the clean review or the node's own re-verification. A `permissions.allow` rule does **not** fix it: "production deploys" route to the classifier **even when allow-listed** (verified against Claude Code 2.1.358). Only a **PreToolUse hook**'s `allow` decision overrides the classifier. B-063 ships `templates/.claude/hooks/approve-merge-deploy.sh` — **shipped but NOT wired into the default kit `settings.json`** (wiring it is the deliberate opt-in below). It is a **mechanical authoring-environment gate** (B-063/D-048) — it does **not** re-derive the clean-review verdict (that stays the authoring agent's judgment + `merge-deploy.sh`'s full-suite gate, the same boundary as B-060). It approves **only** when **all six** hold: **(1)** the command is the sanctioned single-line, env-free, pipe-free shape `[bash|./] scripts/merge-deploy.sh <PR> <40-hex SHA> [--no-deploy]` (no `VAR=val` prefix, quotes, `$(…)`, pipes, directory prefix, or newline); **(2)** the event's `.cwd` is the project root; **(3)** `scripts/merge-deploy.sh` is **git-tracked, on-disk == `HEAD`, not a symlink, and byte-identical to the PR's base branch** (a branch can't change the merge script's safeguards and auto-approve running it); **(4)** the session is an operator-authorized authoring environment (`PHX_MERGE_DEPLOY_AUTHORING=1`, set at launch — never a reviewer's); **(5)** the arg SHA is the PR's **live head**; **(6)** the head carries the reviewer's **`phoenix/clean-review=success`** commit status (set by a zero-findings `review-post!`, B-045/D-049) — a trusted, SHA-bound clean-review decision, not prose parsing. Anything else, or any `gh`/`git`/network error, falls through (no output, exit 0). Deploy stays automatic; only the redundant classifier gate is removed, for that one command. Every other command in the session is still classified.

**Affects:** the new `templates/.claude/hooks/approve-merge-deploy.sh` (ships un-wired) and your project's `.claude/settings.json` (you paste the `PreToolUse` block during adoption), **if** you run the B-054 auto-advance with `scripts/merge-deploy.sh` under Claude Code **auto mode**. Non-C4. Purely additive; default starter carries no active hook.

**Check:** `grep -q 'approve-merge-deploy' .claude/settings.json 2>/dev/null && [ -x .claude/hooks/approve-merge-deploy.sh ] && echo adopted || echo not-adopted`  (the `settings.json` grep is satisfied only after *you* paste the wiring — the kit default does not ship it)

**Adopt (MANUAL MODE — this is a deliberate human act):** installing a self-approving hook is itself an "Undermining Oversight" action that an **auto-mode** session will *deny* by design, so switch to **manual mode** (or default — where a human approves each write) first. Then: **(1)** copy `templates/.claude/hooks/approve-merge-deploy.sh` into your project's `.claude/hooks/` and `chmod +x` it; **(2)** paste this block into your `.claude/settings.json` `hooks` object (keep your existing `SessionStart`):

```json
"PreToolUse": [
  {
    "matcher": "Bash",
    "hooks": [
      { "type": "command", "command": "bash .claude/hooks/approve-merge-deploy.sh", "timeout": 30 }
    ]
  }
]
```

**(3)** confirm `jq`, `git`, and an authenticated `gh` (with network) are present; if your test suite needs env (e.g. a DB URL), have `scripts/merge-deploy.sh` **source its own `.env`** — the hook refuses a `VAR=val bash scripts/… | tail` caller prefix by design; **(4)** export **`PHX_MERGE_DEPLOY_AUTHORING=1`** in the shell that launches Claude Code **only for authoring sessions** — never a reviewer's, and do **not** inject it via committed settings `env` (that would hand it to every session). **(5)** make your **reviewer** set the clean-review status on a zero-findings review: ship the updated `docs/pr_review_instructions.md` (output-contract item 6 — on zero findings, `gh api -X POST repos/<o>/<r>/statuses/<head> -f state=success -f context=phoenix/clean-review`), and if you use a different context name set `PHX_CLEAN_REVIEW_CONTEXT` for the hook to match; **(6)** approve Claude Code's one-time **"trust this hook"** prompt. Verify with the hook unit tests (sanctioned command + authoring env + tracked/unmodified/base-identical script + arg SHA == live head + `phoenix/clean-review=success` on the head → `allow`; missing authoring env, multiline, untracked/modified/symlinked/base-differing script, `.cwd`≠project root, stale SHA, missing/failed clean-review status, any env/quote/pipe/compound, or bad PR/SHA → no output). After that, an **auto-mode** authoring session auto-advances the merge→deploy node without the classifier block — deploy included — but only once the reviewer's clean-review status is on the head. The clean-review *determination* stays yours (the agent) + the suite gate; the hook verifies the reviewer's trusted status *artifact* plus the mechanical facts. You consciously own the one-command oversight reduction.

Enabling this hook also carries a **merge-time authorization window** (the base/verdict can change between the node's final validation and the merge, because GitHub pins only the head) — disclosed in full under **A-024**; understand it before turning on unattended auto-advance.

**Skip if:** you don't run Claude Code in auto mode (in manual/default mode every action already prompts, so there's nothing to unblock); **or** you merge/deploy by hand with a `gogogo!` each time; **or** you don't ship `scripts/merge-deploy.sh` (no executable auto-advance node exists). In any of these there is no classifier auto-advance to unblock, and the hook is inert — harmless to adopt, pointless to.

---

## A-022 — merge/deploy/push is the authoring session's; the reviewer never does it (C4 — mandatory)

**Merged:** 2026-12-06 · **Kit version:** v1.66.0 · **Spec:** B-062, D-046 in [`docs/spec.md`](docs/spec.md)

**What:** A real consumer's full-access Codex **reviewer** session merged and deployed PRs itself after posting a clean review — because the B-054 auto-advance ("a clean review auto-advances to merge + deploy") was stated **agent-agnostically in the C4 `gate-clause`** and the dev docs, with no actor named. A reviewer that reads `CLAUDE.md`/`CONTRIBUTING.md` reads itself into the merge→deploy role and bypasses the entire merge→deploy node (its full-suite gate, head-binding, inert-scoping). B-062 fixes this by binding the actor everywhere the instruction is read: the **C4 `gate-clause`** now scopes its exception (2) to the **authoring** session (the reviewer's sole authority is `review-post!`); `CONTRIBUTING.md` §6 + `CLAUDE.md` name the authoring session as the auto-advance actor; and `docs/pr_review_instructions.md` §15 tells the reviewer the dev docs' merge→deploy flow is **not its own** and that `gh pr merge`/`make deploy`/`./scripts/deploy.sh`/`git push` are out-of-bounds (plus the rubric's "verify your writes" step is scoped to review writes only).

**Affects:** the **C4 `gate-clause` region** (byte-exact in `WORKFLOW.md`, `CONTRIBUTING.md`, `CLAUDE.md` — **C4, must match the kit byte-exact or `check-rule-consistency` fails**); `CONTRIBUTING.md` §6 and `CLAUDE.md` auto-advance prose; `docs/pr_review_instructions.md` §15 + output-contract item 4 if you ship a copy; and `.claude/skills/review/SKILL.md` (scope note + step 5 auto-advance) if you ship the review dispatcher skill — it too must name the authoring session as the actor (added in kit v1.66.1). **Mandatory** if you run any auto-advance (B-054) with a separate reviewer session — otherwise the reviewer can merge/deploy itself.

**Check:** `grep -qi 'never by the reviewer session' CONTRIBUTING.md 2>/dev/null && grep -qi 'performed ONLY by the authoring session' CLAUDE.md 2>/dev/null && { [ ! -e .claude/skills/review/SKILL.md ] || grep -qi 'never the reviewer' .claude/skills/review/SKILL.md 2>/dev/null; } && { [ ! -e docs/pr_review_instructions.md ] || grep -qi 'merge, deploy, push, delete branches' docs/pr_review_instructions.md 2>/dev/null; } && echo adopted || echo not-adopted`  (case-insensitive — the kit text uses `NEVER`/`ONLY`; the skill and rubric clauses are **conditional** — absent surface passes, but a *shipped* `SKILL.md`/`pr_review_instructions.md` must carry its B-062 actor binding, so a C4-compliant repo still running a pre-v1.66.1 auto-merging dispatcher — or a pre-v1.66.0 rubric — reports `not-adopted`. The rubric marker `merge, deploy, push, delete branches` is matched because it is **introduced by B-062**; an earlier phrase like `strictly limited to review artifacts` predates the boundary and a stale rubric would pass it)

**Adopt:** re-sync the **C4 `gate-clause`** region byte-exact from the kit into all three files that carry it (`WORKFLOW.md`, `CONTRIBUTING.md`, `CLAUDE.md`) — this is a C4 region, so it must match exactly (run `scripts/check-rule-consistency.sh`). Then carry the actor-binding sentences into `CONTRIBUTING.md` §6 and `CLAUDE.md`, update `docs/pr_review_instructions.md` §15 (dev-doc exclusion + the out-of-bounds command list) and output-contract item 4 (scope to review writes), and — if you ship `.claude/skills/review/SKILL.md` — bind its scope note and step 5 to the authoring session too (the host copy is usually a symlink to the template, so editing the template updates it live). **Also check your reviewer session's habits:** a session launched with open-ended "look around" will read the dev docs — point it at `docs/pr_review_instructions.md` and nothing else, and if it has already merged/deployed, tell it `review-post!` posts review artifacts only.

**Skip if:** you do not use a separate reviewer session at all (you review manually, or you never enabled the B-054 auto-advance) — then no reviewer can act on the auto-advance text. Even so, adopting the C4 region keeps it byte-exact with the kit (required if you carry the region) and is harmless.

---

## A-021 — inert (docs/spec-only) diffs scope the merge suite and skip deploy

**Merged:** 2026-12-02 · **Kit version:** v1.65.0 · **Spec:** B-061, D-045 in [`docs/spec.md`](docs/spec.md)

**What:** `scripts/merge-deploy.sh` always ran the **full** code suite and deployed, even when a branch changed only prose. B-061 scopes both to the branch's **net diff**: the script gains an editable **`INERT_PATHS`** glob set, a **`doc_suite()`** prose-validation tier (never runs the code test suite), and a **`classify_diff()`** step that computes `git diff --name-only origin/<base>...<reviewed-head>`. If **every** changed file is inert (docs/spec/CHANGELOG/README — things that change neither a test outcome nor the deployed artifact), it runs `doc_suite()` instead of `full_suite()` **and skips deploy** (nothing deployable changed). Anything else — any non-inert file, an empty diff, or any error — runs the **full suite + deploy** (**fail-closed**). One declared set drives both skips. This is diff-determined, so it composes with (does not replace) `--no-deploy` (A-020): inert → auto-skip deploy; `--no-deploy` → hold deploy on a non-inert branch.

**Affects:** `scripts/merge-deploy.sh` if you adopted A-019 (new `INERT_PATHS`, `doc_suite()`, `classify_diff()`, step 1b; `uv sync` moved into `full_suite()`; step 2 runs the selected suite), and `.claude/skills/review/SKILL.md` step 5 if you keep a per-project copy. Non-C4. Backward-compatible: with the default `INERT_PATHS`, any non-prose diff behaves exactly as before.

**Check:** `grep -q 'INERT_PATHS' scripts/merge-deploy.sh && grep -q 'doc_suite' scripts/merge-deploy.sh && echo adopted || echo not-adopted`

**Adopt:** re-sync `scripts/merge-deploy.sh` from [`templates/scripts/merge-deploy.sh`](templates/scripts/merge-deploy.sh), then **(1)** edit `INERT_PATHS` for your repo — the default (`docs/*`, `*.md`, `*.rst`, `LICENSE`) suits a code service. Matching is **root-anchored for bare basenames**: `*.md`/`LICENSE` match only root-level files (so `README.md` is inert but a deployable `src/terms.md` is **not**), while a slashed pattern like `docs/*` matches nested files — add a prefix (`handbook/*`) to mark another docs tree inert. **Narrow it for a docs-site** (there docs ARE the deployed product — list only truly-inert files like `LICENSE`); **(2)** fill `doc_suite()` with whatever validates your prose (a link checker, `mkdocs build --strict`, a markdown linter) — leave it a no-op if you have none, but it must never run the code test suite; **(3)** keep your `full_suite()` edits (the `uv sync` line now lives inside it). Then docs/spec-only merges skip the code suite and the deploy automatically.

**Skip if:** every change to your repo affects the deployable artifact or the test outcome (e.g. a single-purpose service with no standalone docs), so no diff is ever "inert" — then the classifier simply always chooses the full suite + deploy, and adopting it changes nothing. It is purely additive and fail-closed, so there is no incoherence either way.

---

## A-020 — `--no-deploy`: deploy is the merge→deploy node's optional tail

**Merged:** 2026-11-21 · **Kit version:** v1.64.0 · **Spec:** B-060, D-044 in [`docs/spec.md`](docs/spec.md)

**What:** `scripts/merge-deploy.sh` (A-019) ran `scripts/deploy.sh` unconditionally as its final step — so a **docs-only** merge, or a merge you wanted to **batch or time** rather than ship immediately, was forced to deploy on merge. D-044 adds an optional **`--no-deploy`** flag: `scripts/merge-deploy.sh <PR#> <reviewed-head-sha> --no-deploy` runs the full suite, head-binding, and merge **identically**, then syncs `main` and **stops before `scripts/deploy.sh`** (printing a "deploy HELD; run scripts/deploy.sh when ready" line). The full suite still gates the **merge** (it is the unconditional first step) — only the deploy is held, so the gate is not weakened. The flag is **explicit**, never inferred from the diff ("this is docs" / "I want to wait" are caller intent). The B-054 clean-review **auto-advance** path stays **deploy-on** by default; `--no-deploy` is for a hand-run merge you mean to hold.

**Affects:** `scripts/merge-deploy.sh` if you adopted A-019 (new optional flag + conditional final step), and `.claude/skills/review/SKILL.md` step 5 if you keep a per-project copy (it notes the flag). Non-C4. Backward-compatible: without the flag, behavior is unchanged (merge **and** deploy).

**Check:** `grep -q -- '--no-deploy' scripts/merge-deploy.sh && echo adopted || echo not-adopted`

**Adopt:** re-sync `scripts/merge-deploy.sh` from [`templates/scripts/merge-deploy.sh`](templates/scripts/merge-deploy.sh) (the flag is additive — your `full_suite()` edits are the only part to carry over), or hand-add the flag: parse an optional `--no-deploy` after the two required args into a `DEPLOY` toggle, and make the final `scripts/deploy.sh` call conditional on it. Then merge a docs change (or a deploy you want to defer) with `scripts/merge-deploy.sh <PR#> <reviewed-head-sha> --no-deploy` and run `scripts/deploy.sh` yourself when ready.

**Skip if:** you never want to merge without deploying (every merge on your project should ship immediately) — then the flag is simply unused and adopting it changes nothing; it is purely additive, so there is no incoherence either way.

---

## A-019 — executable merge→deploy node (replaces the A-018 merge queue)

**Merged:** 2026-11-21 · **Kit version:** v1.63.0 · **Spec:** B-060, D-043 in [`docs/spec.md`](docs/spec.md)

**What:** A-018 shipped a `merge_group` **merge-queue** workflow as the enforceable merge-node gate. On first real adoption that proved **incompatible with synchronous merge→deploy**: enabling GitHub's merge queue makes merges **asynchronous** — `gh pr merge` *enqueues* the PR, GitHub builds a candidate, runs the suite, and merges later — so the kit's inline `gh pr merge --match-head-commit → git pull main → ./scripts/deploy.sh` can no longer run, and `--match-head-commit` (which assumes an immediate merge) no longer fits. B-060 **withdraws the merge queue** and instead ships the merge→deploy node as an **executable script**: `scripts/merge-deploy.sh <PR#> <reviewed-head-sha>`, whose **mandatory first step is the full suite** (run against the clean-reviewed head; a red suite exits non-zero and **nothing is merged**), then merge bound to the verified SHA, then `git pull` + `deploy.sh` — synchronously, inline. The `<reviewed-head-sha>` is **required** and is the SHA the caller established clean-reviewed (B-054); the script merges that SHA and no other, **refusing** if the PR's live head differs (so a push after review, or an unreviewed head, cannot be tested-then-merged). The suite is *always* part of merge→deploy because it is literally step 1 of the one command that merges. This is a **local executable** gate (not a server-side required check): a human merging via the GitHub UI bypasses it — the accepted trade-off for keeping merge→deploy synchronous (the `protect-main` ruleset's require-PR is the companion guard).

**Affects:** `.github/workflows/merge-queue.yml` (**remove** if you adopted A-018), `scripts/merge-deploy.sh` (new), and `.claude/skills/review/SKILL.md` step 5 if you keep a per-project copy (it names the node). Non-C4.

**Check:** `test -f scripts/merge-deploy.sh && echo adopted || echo not-adopted`

**Adopt:** copy [`templates/scripts/merge-deploy.sh`](templates/scripts/merge-deploy.sh) into your `scripts/`, make it executable (`chmod +x`), and edit its `full_suite()` function for your stack (the default is `pytest` + `ruff` + `mypy`). Use it as your merge path, passing the clean-reviewed SHA: `scripts/merge-deploy.sh <PR#> <reviewed-head-sha>`. **If you adopted A-018**, also delete `.github/workflows/merge-queue.yml` and disable the merge queue / drop the `full-suite` required check you enabled — the queue breaks synchronous deploy. If you keep a per-project review skill copy, re-sync step 5 (it names the node).

**Skip if:** you do not use the synchronous local merge→deploy cadence at all (e.g. you deploy from a post-merge CI trigger and genuinely want async merges) — then the merge queue (A-018) may still suit you, and you can keep it. For the kit's synchronous model, adopt the node.

---

## A-018 — enforceable merge-node gate: optional merge-queue full-suite workflow

> **⚠️ Withdrawn by [A-019](#a-019--executable-mergedeploy-node-replaces-the-a-018-merge-queue) (v1.63.0).** Enabling GitHub's merge queue makes merges **asynchronous**, which breaks the kit's synchronous `merge → git pull → deploy` node. The enforceable gate is now the **executable** `scripts/merge-deploy.sh` (A-019), not a merge-queue workflow. **Do not adopt this entry**; if you already did, A-019 tells you how to back it out. Retained for audit trail.

**Merged:** 2026-11-21 · **Kit version:** v1.62.0 · **Spec:** B-059 (superseded by B-060), D-042 (superseded by D-043) in [`docs/spec.md`](docs/spec.md)

**What:** A-017 removed the full suite from per-iteration CI on the premise that **the merge node runs the full suite**. That premise holds for a project that merges through the local cadence (B-044/B-056 — the operator runs the suite against the reviewed head before `gh pr merge`), but a project that merges **outside** that cadence (e.g. straight from the GitHub UI) has no such gate, so adopting A-017 removes its **only** full-suite gate and leaves the merge-node requirement as documentation only. B-059 closes this: it makes the precondition **load-bearing** in A-017 (below), and ships `templates/.github/workflows/merge-queue.yml` — the full suite (`uv run pytest`) on the `merge_group` event. Made a **required status check** with GitHub's **merge queue** enabled, it runs the suite once on the merge candidate (PR + base) **per merge, not per PR push** — the machine-enforced form of the merge-node gate, satisfying A-017's "no per-iteration full suite" intent **and** closing the enforceability gap. The file ships **dormant** (the `merge_group` event fires only when the merge queue is enabled), so it is inert until you opt in.

**Affects:** `.github/workflows/merge-queue.yml` (new, optional). No change to `ci.yml` beyond A-017. Non-C4.

**Check:** `test -f .github/workflows/merge-queue.yml && echo adopted || echo not-adopted`

**Adopt:** only needed if you adopted A-017 (dropped the per-push full suite) **and** you do **not** merge through the local cadence — i.e. you need a machine-enforced gate. Copy `templates/.github/workflows/merge-queue.yml` (removed in v1.63.0 — see A-019) into `.github/workflows/`, then **activate** it: make the `full-suite` job a **required status check** on your `protect-main` ruleset (A-014/B-055) and **enable the merge queue** on the default branch (Settings → Pull Requests → Merge queue, or the ruleset's merge-queue rule). Translate `pytest` to your stack. Leave it dormant (or skip) if your merges already run the full suite at the merge node.

**Skip if:** you merge through the local cadence (B-044/B-056), so the operator already runs the full suite against the reviewed head before merge — you have the gate A-017 presumes and need no merge queue. Skipping leaves your project coherent: the enforceable variant is for repos **without** that cadence.

---

## A-017 — full suite is the merge-node gate, not a per-iteration CI job

**Merged:** 2026-11-20 · **Kit version:** v1.61.0 · **Spec:** B-058, D-041 in [`docs/spec.md`](docs/spec.md)

**What:** the shipped CI workflow ran the **full test suite** (`uv run pytest`) on **every** PR push, so a PR with many address-review rounds re-ran the whole suite each iteration. B-058 removes the full suite from per-iteration CI: CI on a PR push runs only the **fast checks** (`ruff` + `mypy`), and the full suite runs **once, at the merge boundary** — the local merge-node pre-merge gate (B-056), against the reviewed head, before `gh pr merge`. GitHub CI has no "the review is green" trigger, so the only place that is both after-green-review and before-merge is the local merge node, which already owns the single full-suite run. Also: a **red** pre-merge full suite now **reports and proposes concrete fixes** rather than merely being "surfaced." Trade-off: a repo merged **outside** the local cadence (e.g. the GitHub UI) no longer gets an automated full-suite gate from CI — the local merge-node run is the gate by design.

**Affects:** `.github/workflows/ci.yml` (drop the full-`pytest` `test` job; keep `ruff` + `mypy`) and, if you keep per-project copies: `.claude/skills/review/SKILL.md` (step 5 red-suite path → report + propose fixes), and the Test-cadence prose in `CLAUDE.md` / `CONTRIBUTING.md` / `WORKFLOW.md` (red-suite wording + CI-exclusion clause). Non-C4 — no byte-exact linter involved.

**Check:** `grep -q 'B-058' .github/workflows/ci.yml 2>/dev/null && echo adopted || echo not-adopted`

**Precondition (load-bearing — B-060):** removing the full suite from CI is safe **only if the full suite is actually enforced at your merge node.** That enforcement exists if your merge path runs the full suite before merging — the kit's executable node `scripts/merge-deploy.sh` (**A-019**), or the review skill's merge-node step (B-056) if you drive merges through it. If **no** merge path runs the suite — e.g. you merge straight from the GitHub UI — then deleting the CI full-suite job removes your **only** full-suite gate, and a red integration/DB test can land unblocked. In that case **do not adopt as written**: either keep the CI full-suite job (skip below), or adopt the executable node **A-019** so the dedup and an enforced merge-node gate come together.

**Adopt:** *(only once the precondition above holds)* edit your `.github/workflows/ci.yml` to remove the job that runs the full test suite on `pull_request` (keep the fast `ruff`/`mypy` jobs) — copy the shape from [`templates/.github/workflows/ci.yml`](templates/.github/workflows/ci.yml). Confirm your merge flow actually runs the full suite before merge — `scripts/merge-deploy.sh` (A-019) runs it as its first step, and the review skill step 5 does if you drive merges through it. If you keep per-project copies of the review skill or the test-cadence prose, sync the red-suite "report + propose fixes" wording. Translate the `pytest`/`ruff`/`mypy` job names to your stack.

**Skip if:** you merge via the GitHub UI (or any path with no merge-node full-suite gate) and rely on CI as your full-suite gate, and you do not want to adopt the executable node (A-019). Skipping leaves your project coherent on the per-iteration-CI behavior; you keep the redundant runs as the cost of a CI-enforced gate.

---

## A-016 — adoption watermark: `/updates` tracks what you have decided

**Merged:** 2026-11-19 · **Kit version:** v1.60.0 · **Spec:** B-057, D-040 in [`docs/spec.md`](docs/spec.md)

**What:** `/updates` no longer re-runs **every** entry's Check on every invocation. The project now records an **adoption watermark** — the highest entry it has **decided** on (adopted *or* deliberately skipped) — in a dedicated file `.claude/kit-adopted-through` (one `A-NNN` token). `/updates` reads it, **skips** every entry at or below it (their Check never runs, they never re-surface), and Checks only entries **above** it; the gated adoption proposal **advances** the watermark across the **contiguous prefix** of entries you explicitly decided this run — a deliberate **skip** counts (decided-through), but a **deferred** entry you don't act on **halts** the advance so it (and everything above it) surfaces again next run, never buried by a later adoption. This fixes settled entries — ones you adopted in a form a grep missed, or deliberately declined — re-appearing as "unadopted" every run. A project with no watermark file falls back to the old check-everything behavior, and the first adoption proposal establishes the file.

**Affects:** `.claude/kit-adopted-through` (new file — the watermark) and, if you keep a per-project copy, `.claude/skills/updates/SKILL.md` (step 2 reads the watermark, skips ≤ it, Checks only > it; step 4 advances it). A user-level review/updates skill symlinked to the kit picks up the skill change automatically.

**Check:** `test -f .claude/kit-adopted-through && echo adopted || echo not-adopted`

**Adopt:** create `.claude/kit-adopted-through` containing the highest entry ID you have already decided on — if you are adopting through this `/updates` run, that is the newest entry in this journal (**A-016**); if you are still catching up on older entries, set it to the highest you have actually dealt with. Then, if your `/updates` skill is a per-project copy, re-copy [`templates/.claude/skills/updates/SKILL.md`](templates/.claude/skills/updates/SKILL.md) so it reads and advances the watermark. A user-level skill (`~/.claude/skills/updates/`) symlinked to the kit needs no copy.

**Skip if:** you prefer `/updates` to re-Check every entry each run (so a past skip keeps re-surfacing until re-dismissed). Skipping leaves the project coherent on the noisier old behavior — but then also skip creating the file, since a present-but-ignored watermark is confusing.

---

## A-015 — tiered test scope: targeted per commit, full suite before merge

**Merged:** 2026-11-18 · **Kit version:** v1.59.0..v1.59.2 · **Spec:** B-056, D-039 in [`docs/spec.md`](docs/spec.md)

**What:** per-commit test runs are **targeted** — the edited modules' tests + the tests of every **caller** of a changed symbol (found by a **mandatory** grep of the changed symbols across `src/` + `tests/`), plus `ruff`/`mypy` on the diff — and the **full suite runs once, before merge**, gating both the gated merge and the B-054 clean-review auto-advance (a red full suite blocks the merge and is surfaced). A leaf change (comment/doc/version bump) runs only its own tests; a migration/schema change pulls in the schema/model consumer tests; a "test file for a module" is `test_<module>.py` + any test importing it. **Providers** (the dependency side of a changed interface) are out of scope — consumers only. The kit had **no** explicit test-cadence rule before this, so adopting it **adds** the discipline — nothing breaks if you skip it, but PR iterations stay slower without the targeted-per-commit split.

**Affects:** `CLAUDE.md` (new "Test cadence" standing-rule section), `CONTRIBUTING.md` (per-commit targeted command in §2 Commits + full-suite gate in §6 Merge), `WORKFLOW.md` if you keep it (rationale section), and — if you keep a per-project copy — `.claude/skills/review/SKILL.md` (step 5 runs the full suite before the auto-advance merge). Non-C4 — no byte-exact linter is involved.

**Check:** `grep -q 'Test cadence' CLAUDE.md && echo adopted || echo not-adopted`

**Adopt:** copy the "Test cadence" section into `CLAUDE.md` standing rules, the per-commit targeted command + the §6 full-suite gate into `CONTRIBUTING.md`, the rationale into `WORKFLOW.md` if present, and sync step 5 of the review skill if it is a per-project copy. The pytest wording (`test_<module>.py`, `uv run pytest`, `TEST_DATABASE_URL`) is Python-preset-specific — translate it to your test runner.

**Skip if:** you prefer running the full suite every commit (slower iterations for a marginally earlier catch) — skipping leaves your project coherent on the stricter cadence.

---

## A-014 — server-side `protect-main` ruleset is the primary branch-protection gate

**Merged:** 2026-10-05 · **Kit version:** v1.58.0..v1.58.1 · **Spec:** B-055, D-038 in [`docs/spec.md`](docs/spec.md)

**What:** the kit now relies on a **server-side GitHub ruleset** named `protect-main` as the primary gate on your repo's default branch, not just the local `.githooks/pre-push` hook. The ruleset targets the default branch via `~DEFAULT_BRANCH`, requires a PR before updating (**0 approvals** — review is out-of-band), blocks force-pushes and deletion, and grants bypass only to the **Repository Admin role** (so you, the owner, can still direct-push); the **Claude GitHub App is deliberately not a bypass actor**. This matters most if you run **Claude Code cloud sessions** — the Claude GitHub App has write access that can direct-push / force-push / delete the default branch, and the local hook does **not** exist in a cloud clone. **This reverses the old "rulesets 403 on GitHub Free private repos" premise** (B-042/D-026) — rulesets are now free on private + public repos. The local pre-push hook is **kept** but demoted to a belt-and-suspenders local-feedback backstop.

**Affects:** your repo's GitHub ruleset configuration (the thing that actually protects the branch — apply it), plus, if you keep per-project copies: `docs/branch-protection-ruleset.json` (new canonical payload), `BOOTSTRAP.md` §"Branch protection on `main`" + §Verify (now lead with the ruleset, no longer claim a 403 on Free), the C4 `proposal-format` region's "pushes to `main` are forbidden" clause (now names the ruleset — sync byte-exact across every tier you carry it in), and your `.githooks/pre-push` comment. The old pre-push hook keeps working unchanged; adopting the ruleset adds the server-side layer.

**Check:** `gh api repos/{owner}/{repo}/rulesets --jq '.[].name' 2>/dev/null | grep -qx protect-main && echo adopted || echo not-adopted`

**Adopt:** apply the ruleset to your repo — `gh api repos/<owner>/<repo>/rulesets --method POST --input docs/branch-protection-ruleset.json` for a single repo, or run `scripts/apply-github-rulesets.sh --apply` (shipped in v1.58.1; dry-run first without `--apply`) to cover every non-archived repo at once. Copy both `docs/branch-protection-ruleset.json` and `scripts/apply-github-rulesets.sh` from the kit if your project predates them. Then sync the doc/prose mirrors above if you keep them, keeping `scripts/check-rule-consistency.sh` green. Verify: a non-admin direct push to the default branch is rejected while an admin direct push + `gh pr merge --rebase` still succeed.

**Skip if:** your repo is not reachable by any Claude GitHub App / non-admin collaborator and you are content with the local hook alone — skipping leaves you on the weaker local-only backstop with no incoherence, but you lose server-side enforcement (including for any future cloud clone).

---

## A-013 — clean review auto-advances to merge + deploy

**Merged:** 2026-10-04 · **Kit version:** v1.57.0..v1.57.8 · **Spec:** B-054, D-037 in [`docs/spec.md`](docs/spec.md)

**What:** a review that returns **zero findings at every severity** auto-advances its PR to merge + deploy with no separate `gogogo!` — a second scoped exception to the gate alongside `review-post!`. Any finding at any severity (including a single Nit) halts to the normal gated merge; "clean" is judged against the live head (B-053); a *fix* still needs its own `gogogo!` (B-048 (4) intact). **This reverses a deliberately-held safety stance** (D-029 option (c) / B-051(4) / B-007 — "keep the human between two models") for the clean-review path: merge + deploy run without a human checkpoint on a clean review. Adopt it only if you want that.

**Affects:** the C4 `gate-clause` and `proposal-format` regions across every tier your project carries them in (`CLAUDE.md` + `CONTRIBUTING.md`, plus `WORKFLOW.md` if present), and `.claude/skills/review/SKILL.md` (step 5 zero-finding auto-advance) if you keep a per-project copy. v1.57.1 sweeps the non-C4 review prose mirrors in the same tiers, v1.57.2 corrects the dispatch mechanism so the clean verdict is correlated to the live head SHA, v1.57.3 makes the clean condition aggregate over all current-head artifacts (so one clean package cannot override a concurrent same-head finding), v1.57.4 scopes the decision to the commit range so per-commit coverage comments (keyed to each commit's own SHA) are preserved, v1.57.5 derives each target PR's commit range from live GitHub refs rather than the dispatcher's local checkout (since one `review-post!` covers every open PR), v1.57.6 resolves supersession latest-artifact-wins so an earlier finding on a still-in-range commit (fixes land as new commits) no longer blocks once a later resolution / clean tip verdict exists, v1.57.7 makes that selection deterministic by retaining artifact timestamps/IDs in step 4 and sorting on them explicitly in step 5, and v1.57.8 adds a finding-wins tie rule for the second-precision timestamps so a tie can never produce a false clean — all in review skill step 4/5 + B-054 Rule/Test. Adopt all these versions together.

**Check:** `grep -q 'auto-advances that PR to merge' CLAUDE.md && echo adopted || echo not-adopted`

**Adopt:** sync the two C4 regions **byte-exact** from the kit across every tier your project carries them in (`scripts/check-rule-consistency.sh` must stay green), sweep the matching non-C4 prose, and sync step 5 of the review skill if it is a per-project copy. Because this reverses a safety default, decide deliberately.

**Skip if:** you want merge + deploy to remain a human-gated `gogogo!` even on a clean review — skipping leaves your project on the safer default with no incoherence.

---

## A-012 — review builds its target list from live state

**Merged:** 2026-10-04 · **Kit version:** v1.56.0 · **Spec:** B-053, D-036 in [`docs/spec.md`](docs/spec.md)

**What:** a reviewer — and the review-dispatch skill — must build its review-target list from a **live** GitHub open-PR query at dispatch time, never from a PR number, branch, or head SHA carried in prior conversation or session context without live confirmation. A review that finds no commits reports the PR number, branch, and live head it checked instead of producing nothing silently. Closes a live failure where a stale in-context summary was trusted over live GitHub state and the wrong target was reviewed.

**Affects:** `docs/pr_review_instructions.md` (a live-target paragraph at the top of the output contract) and, if you keep a per-project copy of the review skill, `.claude/skills/review/SKILL.md` (step 4 collect-from-live guard).

**Check:** `grep -q 'Build the review target list from live state' docs/pr_review_instructions.md && echo adopted || echo not-adopted`

**Adopt:** copy the **"Build the review target list from live state first."** paragraph to the top of your `docs/pr_review_instructions.md` output contract from [`templates/docs/pr_review_instructions.md`](templates/docs/pr_review_instructions.md). If your review skill is a per-project copy, also sync step 4 of [`templates/.claude/skills/review/SKILL.md`](templates/.claude/skills/review/SKILL.md); a user-level review skill symlinked to the kit picks up the skill change automatically.

**Skip if:** your project has no reviewer that reads `docs/pr_review_instructions.md` and does not use the review skill — the guard is inert without one, and adopting it anyway is harmless.

---

## A-011 — `/audit` project-audit skill

**Merged:** 2026-09-23 · **Kit version:** v1.55.0 · **Spec:** B-052, D-035 in [`docs/spec.md`](docs/spec.md)

**What:** an `/audit` skill (also fired by the phrase `project-audit!`) that runs a phased, read-only audit of the project it is in — verifies the kit contracts, runs **only** the commands your project declares, sweeps every active `B-`/`D-` spec entry against the code its Test clause names, and produces one `docs/audit-<id>.md` with typed-evidence findings and a commit plan. `project-audit!` is a launch phrase, not an authorization token: nothing under the repo is written until the artifact commit, which lands on its own `audit/<id>` branch through the normal `gogogo!` gate. It never applies its own findings' fixes.

**Affects:** `.claude/skills/audit/SKILL.md` (new file) and your project's manifest, if it keeps one.

**Check:** `test -f .claude/skills/audit/SKILL.md && echo adopted || echo not-adopted`

**Adopt:** copy [`templates/.claude/skills/audit/SKILL.md`](templates/.claude/skills/audit/SKILL.md) into place, either at `~/.claude/skills/audit/SKILL.md` (**user-level — one install covers every project on that machine**) or `.claude/skills/audit/SKILL.md` for this project alone. Prefer user-level if you run several projects from one machine. New projects bootstrapped at v1.55.0 or later get the per-project copy automatically.

**Check (user-level):** `test -f ~/.claude/skills/audit/SKILL.md && echo adopted || echo not-adopted` — a user-level install satisfies this entry for every project on the machine, so the per-project Check above may report `not-adopted` while `/audit` works fine.

**Skip if:** your project is not built from the kit — the skill relies on the spec id grammar, the version/CHANGELOG convention, the `docs/audit-*.md` convention and the `gogogo!` gate, and does not pretend to be portable to arbitrary repos.

---

## A-010 — numbers belong to options, not plan steps

**Merged:** 2026-08-24 · **Kit version:** v1.54.0 · **Spec:** B-049 in [`docs/spec.md`](docs/spec.md)

**What:** a multi-step plan inside a proposal is enumerated with **bullets or letters**; only the selectable options carry `1.`, `2.`, `3.`, always starting at `1`, and the command line names those same numbers. And **the three invitation forms never mix** — a proposal offering numbered options is a `Choose one:` or `Choose any (in order):` and carries that header; `Proposed: <action>` belongs only to a proposal with no options.

Numbering plan steps in the option sequence pushes the options to `4.`–`6.` while the command line still offers `1 gogogo!` — so the token selects a plan step that was never an option. Observed live: a PR-open proposal with three numbered plan steps, options at `4.`–`6.`, and a command line reading `` `1 gogogo!`, `2 gogogo!`, or `3` ``.

**Affects:** `WORKFLOW.md`, `CLAUDE.md` and `CONTRIBUTING.md` — the C4 `proposal-format` region (**byte-exact**, all three together).

**Check:** `grep -c 'numbers belong to options' CLAUDE.md` — `0` means not adopted.

**Adopt:** replace the `proposal-format` C4 region byte-exact from [`templates/CLAUDE.md`](templates/CLAUDE.md) / [`templates/CONTRIBUTING.md`](templates/CONTRIBUTING.md) in every file carrying it. Run `scripts/check-rule-consistency.sh` afterwards.

**Skip if:** nothing — this one is hard to skip usefully. It costs a line of the region and prevents a proposal whose command line selects the wrong thing.

---

## A-009 — review findings arrive with fixes proposed

**Merged:** 2026-08-22 · **Kit version:** v1.53.0 · **Spec:** B-051 in [`docs/spec.md`](docs/spec.md)

**What:** after relaying a reviewer's findings verbatim, `/review` now proposes the concrete change addressing each one **in the same message**, instead of asking whether fixes are wanted. That question was a null option (B-038) and left the message without a concrete proposal (B-027) — it cost a round-trip to confirm something already known.

Proposing a fix is not judging a finding. Judging decides a finding is valid, ranks it, or dismisses it; proposing states what change would address it as written, endorsing nothing. Deciding a finding is mistaken and proposing a rebuttal is **not** permitted — that decision is the judgement itself, and wrapping it in a proposal does not remove it. Proposed fixes are strictly responsive to each finding as written; a rebuttal may be proposed only once you ask for the dispatcher's view.

Findings needing no interpretation never reach this step: B-048's constraint (4) has already fixed, committed and re-dispatched them inside the bundled node.

**Affects:** `.claude/skills/review/SKILL.md` — step 5.

**Check:** `grep -c 'never ask whether to' .claude/skills/review/SKILL.md` — `0` means not adopted.

**Adopt:** copy [`templates/.claude/skills/review/SKILL.md`](templates/.claude/skills/review/SKILL.md) over your existing one.

**Skip if:** you prefer to see findings first and ask for fixes separately — some reviews are worth reading before deciding anything is wrong. Skipping costs you one extra exchange per review and nothing else.

---

## A-008 — review session pinning + authoritative lock check

**Merged:** 2026-08-20 · **Kit version:** v1.52.2 · **Spec:** B-048, B-051 in [`docs/spec.md`](docs/spec.md)

**What:** fixes a contradiction between two frozen blocks that stopped bundled review from ever firing. B-048 requires a bundled PR-open proposal to *name* the reviewer target; B-051 forbade naming one without asking. The only compliant move was to ask — a round-trip, which is exactly what bundling removes. So review never auto-dispatched after PR-open, and B-048's constraint (4), which permits mechanical findings to be fixed inside the node, never got to run.

The resolution distinguishes **choosing** a session from **recalling a choice already made**. `/review` now reads a pin from `~/.claude/codex-review-sessions.json`, keyed by GitHub repo, written only after you name a session. Recording a pin you did not choose is still forbidden.

The picker now lists **only sessions that have posted to the repository you are in**, and never numbers a subagent (`thread_source = 'subagent'`) in any mode. A subagent is a child of some parent run with no reviewer context — dispatching into one injects the command into a worker — and its folder and repo look identical to a real session's, so it is excluded at selection rather than left for you to spot.

Also replaces the reviewer-busy check. It used `ps | grep codex` — a proxy over the whole process table that cannot tell which thread is held, and was observed reporting a lock that did not exist. It now checks that specific thread's lock file and whether an owner is alive, and treats the dispatch error as the authority.

**Affects:** `.claude/skills/review/SKILL.md`, and the C4 `proposal-format` region in `CLAUDE.md`, `CONTRIBUTING.md` and `WORKFLOW.md` (**byte-exact**, all three together).

**Check:** `grep -c 'previously recorded' CLAUDE.md` — `0` means not adopted.

**Adopt:** replace the `proposal-format` C4 region byte-exact from [`templates/CLAUDE.md`](templates/CLAUDE.md) / [`templates/CONTRIBUTING.md`](templates/CONTRIBUTING.md) in every file carrying it, and copy [`templates/.claude/skills/review/SKILL.md`](templates/.claude/skills/review/SKILL.md) over your existing one. Run `scripts/check-rule-consistency.sh` afterwards.

**Skip if:** you do not use the `/review` skill. The C4 change only alters what a *bundled* review proposal must satisfy, and nothing bundles without a non-interactively invocable reviewer — so on a manual-review project this is inert.

---

## A-007 — `/review` dispatch skill

**Merged:** 2026-08-20 · **Kit version:** v1.52.0 · **Spec:** B-051, D-034 in [`docs/spec.md`](docs/spec.md)

**What:** a `/review` skill that lists the reviewer sessions on the host — deduplicated by GitHub repository, most recent per repo — **stops for you to name one**, checks it is not held by an interactive client, dispatches the review, and relays every finding **verbatim**. It never picks a session itself and never edits a file; adopting a finding is a separate gated proposal.

Supersedes B-010's "ships no Claude-side reviewer trigger" clause. Review is still user-initiated, the rubric is still reviewer-agnostic, and the kit still configures **no default reviewer** — the skill asks which session to use and cannot answer that itself.

**Affects:** `.claude/skills/review/SKILL.md` (new file) and your project's manifest, if it keeps one.

**Check:** `test -f .claude/skills/review/SKILL.md && echo adopted || echo not-adopted`

**Adopt:** copy [`templates/.claude/skills/review/SKILL.md`](templates/.claude/skills/review/SKILL.md) into place, either at `~/.claude/skills/review/SKILL.md` (**user-level — one install covers every project on that machine**) or `.claude/skills/review/SKILL.md` for this project alone. Prefer user-level if you run several projects from one machine. New projects bootstrapped at v1.52.0 or later get the per-project copy automatically.

**Check (user-level):** `test -f ~/.claude/skills/review/SKILL.md && echo adopted || echo not-adopted` — a user-level install satisfies this entry for every project on the machine, so the per-project Check above may report `not-adopted` while `/review` works fine.

**Skip if:** you review manually, or with anything other than Codex. **This skill is Codex-shaped** — it reads Codex session state from `$CODEX_HOME` (default `~/.codex`) and dispatches with `codex exec resume`. The skill assumes a resumable reviewer session addressable by id; without one it has nothing to dispatch into, and reviewing by hand as before costs you nothing.

---

## A-006 — proposals end with a command list, not a sentence

**Merged:** 2026-08-20 · **Kit version:** v1.50.0 · **Spec:** B-049, D-033 in [`docs/spec.md`](docs/spec.md)

**What:** the invitation line at the end of every numbered proposal becomes a **command list** — the valid inputs as inline-code spans on one comma-separated line, e.g. `` `1 gogogo!`, `2 gogogo!`, `1 2 gogogo!` or `3` `` — instead of prose the reader decodes into digits. Bounded to: every option individually, the all-`[change]` combination on a "Choose any" list, and any combination the proposal recommends. Never the power set. "Choose one" lists show no combinations; single suggestions show only `gogogo!`.

The three invitation forms and every gate condition are unchanged — this is purely how the line is rendered.

**Affects:** `WORKFLOW.md`, `CLAUDE.md` and `CONTRIBUTING.md` — the C4 `proposal-format` region (**byte-exact**). All three must move together; syncing a subset fails `scripts/check-rule-consistency.sh`.

**Check:** `grep -c 'The command line' CLAUDE.md` — `0` means not adopted.

**Adopt:** replace the `proposal-format` C4 region in every file your project carries it in, byte-exact from [`templates/CLAUDE.md`](templates/CLAUDE.md) / [`templates/CONTRIBUTING.md`](templates/CONTRIBUTING.md). Run `scripts/check-rule-consistency.sh` afterwards.

**Skip if:** your proposals are read rather than tapped, and the prose line causes you no friction. The change costs nothing to skip — the gate conditions are identical either way, so a project on the old rendering and one on the new behave the same; only the last line of a proposal looks different.

---

## A-005 — review requests bundle into PR-open and address-review

**Merged:** 2026-08-20 · **Kit version:** v1.49.0 · **Spec:** B-048, D-032 in [`docs/spec.md`](docs/spec.md)

**What:** where your project has a reviewer that can be invoked **non-interactively**, two nodes of the per-node cadence gain bundled sub-steps. PR-open becomes atomic over `gh pr create` → request review → relay findings verbatim; each address-review node becomes atomic over fix commit → push → `gh pr edit` → re-request review → relay. One `gogogo!` per node instead of two.

Four constraints bind it: the proposal names the exact reviewer target; any exclusivity constraint is checked *before* proposing rather than during execution; the blast radius is stated when the reviewer covers more than the PR at hand; and bundled fixes are limited to **mechanical** findings — anything needing interpretation stops and is surfaced unfixed.

**Affects:** `WORKFLOW.md`, `CLAUDE.md` and `CONTRIBUTING.md` — the C4 `proposal-format` region (**byte-exact**), plus the PR-open and address-review node descriptions in `WORKFLOW.md`'s on-branch workflow section. All three files must be updated together: the region is compared byte-for-byte across every tier the project carries, so syncing two of three fails `scripts/check-rule-consistency.sh`.

**Check:** `grep -c 'atomic over requesting review' CLAUDE.md` — `0` means not adopted.

**Adopt:** replace the `proposal-format` C4 region in every file your project carries it in — byte-exact from [`templates/CLAUDE.md`](templates/CLAUDE.md) / [`templates/CONTRIBUTING.md`](templates/CONTRIBUTING.md) — and update the PR-open and address-review node prose in your `WORKFLOW.md` to match, so the loaded region and the detailed workflow do not contradict each other. Run `scripts/check-rule-consistency.sh` afterwards; a partial replacement fails it.

**Skip if:** your review is manual or fully out-of-band. The rule is inert without a non-interactively invocable reviewer, so adopting it changes nothing for you — but skipping is equally fine, and skipping deliberately is better than adopting a rule you cannot exercise.

---

## A-004 — per-commit coverage: any one form suffices

**Merged:** 2026-08-20 · **Kit version:** v1.48.3 · **Spec:** B-043 in [`docs/spec.md`](docs/spec.md)

**What:** the review rubric's output contract now states directly that a commit is covered by **any one** of the three listed forms — inline comments carrying `commit_id`, a commit-level review, or an explicit clean-commit comment. Previously item 2 listed the three alternatives but never said one was enough, so "each commit gets at least one comment" could be read as requiring a commit-scoped comment *in addition to* inline findings. Also fixes a self-referential `(see 2)` pointer that should have read `(see 3)`.

**Affects:** `docs/pr_review_instructions.md` — output-contract item 2.

**Check:** `grep -c 'Any one of these satisfies coverage' docs/pr_review_instructions.md` — `0` means not adopted.

**Adopt:** replace output-contract item 2 with the version in [`templates/docs/pr_review_instructions.md`](templates/docs/pr_review_instructions.md). Prose only, no byte-exact requirement.

**Skip if:** you want your reviewers held to the stricter reading — a commit-scoped comment on every commit regardless of inline findings. That is more audit trail per review and is a legitimate choice; the kit simply no longer requires it.

---

## A-003 — `/updates` skill

**Merged:** 2026-08-18 · **Kit version:** v1.48.0 · **Spec:** B-047 in [`docs/spec.md`](docs/spec.md)

**What:** a `/updates` skill that reads this journal, runs each entry's Check against the project it is invoked in, and reports only what is not adopted — then proposes adoption through the normal `gogogo!` flow. It never edits a file itself. This is the intended way to consume this journal: you type `/updates`, not a URL.

**Affects:** `.claude/skills/updates/SKILL.md` (new file) and your project's manifest, if it keeps one.

**Check:** `test -f .claude/skills/updates/SKILL.md && echo adopted || echo not-adopted`

**Adopt:** copy [`templates/.claude/skills/updates/SKILL.md`](templates/.claude/skills/updates/SKILL.md) into place, either at `~/.claude/skills/updates/SKILL.md` (**user-level — applies to every project on that machine, one install**) or at `.claude/skills/updates/SKILL.md` for this project alone. If you run several projects from one machine, prefer user-level: the per-project copy has to be repeated and kept in step everywhere. If your project has a `manifest.yaml` and you took the per-project route, register it the way the other skill is registered. New projects bootstrapped from the kit get the per-project copy automatically — this entry exists for projects created before v1.48.0.

**Check (user-level):** `test -f ~/.claude/skills/updates/SKILL.md && echo adopted || echo not-adopted` — a user-level install satisfies this entry for every project on the machine, so the per-project Check above may report `not-adopted` while `/updates` works fine.

**Skip if:** you would rather check for kit updates by reading this file directly. Nothing else depends on the skill.

**Amended v1.48.2:** the skill's fetch and both install commands above now carry `--connect-timeout 10 --max-time 60`. If you adopted this entry before v1.48.2, re-copy the skill — an unbounded `curl` can hang a session indefinitely instead of failing cleanly.

---

## A-002 — Host capabilities (optional)

**Merged:** 2026-08-18 · **Kit version:** v1.46.0 · **Spec:** B-046, D-030 in [`docs/spec.md`](docs/spec.md)

**What:** sessions discover capabilities the *host* provides but the project does not ship — moving files off the box, reaching another machine, driving an attached device — through a single index at `~/docs/README.md`. If the index exists, the session reads it and reads a listed doc on demand. If it does not exist, the host provides no capabilities and **the absence is completely silent**.

**Affects:** `CLAUDE.md` — a non-C4 section, so it is safe to paste and has no byte-exact requirement.

**Check:** `grep -c 'docs/README.md' CLAUDE.md` — `0` means not adopted.

**Adopt:** copy the `## Host capabilities (optional)` section from [`templates/CLAUDE.md`](templates/CLAUDE.md) into your `CLAUDE.md`, before `## Sensitive context`.

**Skip if:** the host your project runs on provides no capability docs. The rule is inert without a `~/docs/README.md`, so adopting it early is harmless and adopting it never costs nothing.

**Note:** v1.45.0 shipped an earlier form naming one capability directly (`~/docs/file-exchange.md`). It was replaced by the index form in v1.46.0 the following day and never existed as a state anyone could have adopted — **adopt v1.46.0 only**.

---

## A-001 — `review-post!` review-publishing token

**Merged:** 2026-08-17 · **Kit versions:** v1.44.0..v1.44.1 · **Spec:** B-045, D-029 in [`docs/spec.md`](docs/spec.md)

**What:** a second, deliberately narrow authorization token alongside `gogogo!`. `review-post!` authorizes reviewing **every PR open at the moment the command is received** and publishing each prepared review package immediately, with no separate `gogogo!`. Scope is hard-bounded to three artifact classes — per-commit comments, inline review comments, and one `event=COMMENT` overall review. It authorizes no PR creation, merge, close, approval, labels, description edits, issue actions, or local changes; those keep their existing gate.

**Affects:**
- `CLAUDE.md` and `CONTRIBUTING.md` — C4 regions `gate-clause` and `proposal-format` (**byte-exact**), plus the non-C4 review prose in both
- `docs/pr_review_instructions.md` — preamble paragraph and output-contract item 1

**Check:** `grep -c 'review-post' CLAUDE.md` — `0` means not adopted.

**Adopt:** replace the `gate-clause` and `proposal-format` C4 regions in every file your project carries them in, byte-exact from [`templates/CLAUDE.md`](templates/CLAUDE.md) / [`templates/CONTRIBUTING.md`](templates/CONTRIBUTING.md), then update the non-C4 review prose in the same files and the two passages in `docs/pr_review_instructions.md`. Run `scripts/check-rule-consistency.sh` afterwards — a partial replacement fails it.

**Adopt both versions together.** v1.44.0 introduced the rule in the C4 regions and the rubric; v1.44.1 swept the non-C4 prose mirrors that still described the old unconditional behaviour. Taking only v1.44.0 leaves your docs contradicting the region that overrides them.

**Skip if:** you want every review publish to stay behind an individual `gogogo!`. The trade is explicit and recorded in D-029 — one token publishes to an unbounded open-PR set with no per-PR checkpoint, which is the cost accepted in exchange for removing the confirmation round-trip on multi-PR review passes.
