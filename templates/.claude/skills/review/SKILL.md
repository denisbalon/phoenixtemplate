---
name: review
description: Dispatch a code review to the project's warm Codex session and report what it posted. Use when asked to review a PR, get a second opinion on a branch, send something to Codex, or check what the reviewer found. Codex reviews and posts to GitHub itself; this skill only dispatches and relays its findings verbatim, never judging them.
---

# review — dispatch to the reviewer session, relay verbatim

> **Scope: this skill assumes Codex as the reviewer.** It reads Codex session
> state from `$CODEX_HOME` (default `~/.codex`) and dispatches with
> `codex exec resume`. That is a deliberate choice recorded in B-051, not an
> oversight — the kit names no default reviewer in its *rubric*, but this
> skill is Codex-shaped and a project using a different reviewer should not
> adopt it. Session paths resolve per-user; nothing here assumes root.
>
> **This skill is run by the AUTHORING session — never the reviewer (B-062).**
> It is the dispatcher's tool: the authoring window presses `review-post!` in a
> *separate* reviewer Codex session, relays what that session posts, and (step 5)
> performs the B-054 auto-advance — full suite, `gh pr merge`, pull, deploy —
> **as the authoring session acting on the reviewer's verdict**. The reviewer
> session never runs this skill or those merge/deploy steps; its sole authority
> is posting review artifacts (`docs/pr_review_instructions.md` §15). The
> merge-node steps live here precisely because this is authoring-session, not
> reviewer, instruction.

The second reviewer is a **long-lived Codex session per project**, holding the accumulated context of everything it has reviewed here. This skill presses `review-post!` in that session from the current window and brings back what landed on GitHub.

## The one rule

**Never judge what Codex returns.** Present its findings verbatim — its words, its order, its severities. Do not rank, filter, dismiss, agree, summarise into your own phrasing, or pre-empt with your own read. The whole value of a second model is that it is not you; relaying it through your judgement destroys exactly what it was for.

If the user asks what *you* think, answer then — after they have seen the raw findings, never before.

## Steps

### 1. Resolve the session — pinned, or ask once

**You never choose a reviewer session. You may read a choice the user already made.**

That distinction is the whole rule. Selecting a session is forbidden; recalling one the user pinned is not. Without it, a PR-open node that must *name* a reviewer target can never satisfy that requirement without a round-trip, and bundled review never fires.

Pins live in `~/.claude/codex-review-sessions.json`, keyed by GitHub repo:

```sh
python3 - <<'PY'
import json, os, subprocess
PIN=os.path.expanduser('~/.claude/codex-review-sessions.json')
repo=subprocess.run(['gh','repo','view','--json','nameWithOwner','-q','.nameWithOwner'],
                    capture_output=True, text=True).stdout.strip()
pins=json.load(open(PIN)) if os.path.exists(PIN) else {}
print(f"repo: {repo or '(not a GitHub repo)'}")
print(f"pinned session: {pins.get(repo, '(none)')}")
PY
```

**If a pin exists**, verify it still resolves — the session must exist, be unarchived, and belong to this repo. If it does, use it and say which session you are using. If it does not, **stop and say so**; never silently fall back to another.

**If no pin exists**, list the candidates and stop, asking which number to use. Then record the choice before dispatching, so the next PR-open in this repo needs no round-trip:

```sh
python3 - <<'PY'
import sqlite3, datetime, re, collections, os, subprocess
CODEX=os.environ.get('CODEX_HOME') or os.path.expanduser('~/.codex')
st=sqlite3.connect(f'file:{CODEX}/state_5.sqlite?mode=ro', uri=True)
hi=sqlite3.connect(f'file:{CODEX}/thread_history_1.sqlite?mode=ro', uri=True)
ALL = os.environ.get('ALL')

# Scope to the repository this check is running against. A session that never
# touched this repo cannot be its reviewer, and listing it is noise the user
# would have to filter by eye.
here=subprocess.run(['gh','repo','view','--json','nameWithOwner','-q','.nameWithOwner'],
                    capture_output=True, text=True).stdout.strip()
rows=list(st.execute("select id,updated_at_ms,cwd,thread_source from threads "
  "where archived is null or archived=0 order by updated_at_ms desc"))
seen=set(); shown=[]; sub=[]; older=0; other=0
for i,up,cwd,src in rows:
    repos=collections.Counter()
    for (ij,) in hi.execute("select item_json from thread_items "
        "where thread_id=? and item_type='commandExecution'", (i,)):
        for m in re.finditer(r'repos/([\w.-]+/[\w.-]+)', ij): repos[m.group(1)]+=1
    if not repos: other+=1; continue
    repo=repos.most_common(1)[0][0]
    if here and repo != here: other+=1; continue
    # Subagents are NEVER selectable, in any display mode. Codex spawned them;
    # they are children of a parent run with no reviewer context, and their
    # cwd and repo look identical to a real session here. ALL=1 lists them
    # unnumbered below, so they can be seen but never picked.
    if src=='subagent': sub.append((up,i)); continue
    if repo in seen: older+=1; continue
    seen.add(repo)
    shown.append((up,(cwd or '?').replace(os.path.expanduser('~')+'/projects/','').replace(os.path.expanduser('~'),'~'),repo,i))
print(f"  repo: {here or '(not a GitHub repo — showing all)'}\n")
print(f"  {'#':<4}{'last used':<14}{'launched in':<24}session")
for n,(up,folder,repo,i) in enumerate(shown,1):
    when=datetime.datetime.fromtimestamp((up or 0)/1000, datetime.UTC).strftime('%m-%d %H:%M')
    print(f"  {n:<4}{when:<14}{folder:<24}{i}")
if not shown: print("  (none — no session on this host has posted to this repo)")
if older: print(f"\n  {older} older session(s) for this repo hidden — a newer one exists.")
if other: print(f"  {other} session(s) hidden — other repos, or no GitHub activity.")
if sub:
    print(f"\n  {len(sub)} subagent session(s) — NOT selectable, shown for reference only:")
    if ALL:
        for up,i in sub:
            when=datetime.datetime.fromtimestamp((up or 0)/1000, datetime.UTC).strftime('%m-%d %H:%M')
            print(f"      {when}  {i}  (spawned by Codex; dispatching here injects into a worker)")
    else:
        print( "      re-run with ALL=1 to see them")
PY
```

Do not rank the entries, do not recommend one, and **do not proceed on a single result — one candidate is not consent.** Record the pin only after the user names it; writing a pin the user did not choose is choosing.

**Changing or clearing a pin** is a normal request — rewrite the entry, or delete the key so the next run asks again.

### 2. Check that session is free — before proposing, and authoritatively

A thread has **exactly one writer**. B-048 requires this checked **before** the bundled node is proposed: a proposal that half-executes is worse than two proposals, so dispatch-time failure cannot serve as the gate.

Run it with the session id resolved in step 1 — substitute it for `<uuid>`:

```sh
CODEX="${CODEX_HOME:-$HOME/.codex}" SESSION=<uuid> python3 - <<'PY'
import os, glob
codex=os.environ['CODEX']; uuid=os.environ['SESSION']
lock=os.path.join(codex,'thread-writer-locks',f'{uuid}.lock')
if not os.path.exists(lock):
    print(f'FREE — no writer lock for {uuid[:8]}'); raise SystemExit(0)
# A lock file can outlive its process, so attribute it: a Codex client holds
# the thread open by keeping a descriptor on the lock. Scan /proc for one.
holder=None
for fd in glob.glob('/proc/[0-9]*/fd/*'):
    try:
        if os.path.realpath(fd)==os.path.realpath(lock):
            holder=fd.split('/')[2]; break
    except OSError:
        continue
if holder:
    try: cmd=open(f'/proc/{holder}/cmdline','rb').read().decode('utf8','replace').replace('\0',' ').strip()
    except OSError: cmd='(exited)'
    print(f'HELD by pid {holder} — {cmd[:70]}')
else:
    print(f'FREE — lock file for {uuid[:8]} is stale, no process holds it')
PY
```

**`HELD`** → do not propose the bundled node. Name the pid and what it is, and say which thread is held. Do not kill it; it may hold context the user is mid-way through.

**`FREE`** → the thread is dispatchable and the bundled node may be proposed.

**Never substitute `ps | grep codex`.** It is a proxy over the whole process table: it cannot tell which thread a process holds, matches unrelated Codex work in other repositories, and matches a dispatch this session started itself. It was observed reporting a lock that did not exist and asking the user to close a client already closed. Attributing the lock file to a live file descriptor answers the actual question — *is this thread held* — rather than *does any Codex process exist*.

### 3. Dispatch

```sh
codex exec resume <uuid> "review-post!"
```

Send **exactly** `review-post!` and nothing else. The session already knows the repo and the rubric; coaching it changes what it reviews and defeats the point. Run it in the background if the harness supports it — reviews take minutes and the user should not wait. **Do not** capture the run with `--output-last-message` or any redirect-to-file: the review is whatever lands on GitHub (step 4), never a local file (D-051) — a captured file is a second source of truth, and a shared path is a cross-session race (the 2027-01-02 incident: a fixed `/tmp/codex-review.txt` was clobbered across concurrent dispatches, so one session relayed another's output).

`review-post!` reviews **every PR open at that moment** and publishes immediately (B-045). If the user wants only one PR reviewed, say that this command does not scope that way rather than inventing a different prompt.

**Snapshot before dispatching (D-051).** `review-post!` publishes *in place* on GitHub, so the relay must be able to tell **this dispatch's** artifacts from ones already there — otherwise a **failed** dispatch (rate limit, a preamble-only run) leaves the *previous* review in the results and step 5 could auto-advance on a stale clean verdict. Immediately **before** dispatching, record a **UTC timestamp one second before dispatch** (`TS="$(date -u -d '-1 second' +%Y-%m-%dT%H:%M:%SZ)"` — the inclusive `since` bound for step-4 discovery; the 1s overlap guards against a PR updated in the same second as the snapshot being missed, since GitHub timestamps are second-precision), capture the **set of open PR numbers** (`review-post!`'s targets), and for each its **max review id**, **max review-comment id**, and **tip `headRefOid`**. Those target numbers seed the step-4 **collection set** — but they are **not** the whole of it: a target can close, or a new PR can open, between the snapshot and the reviewer's own live enumeration, so step 4 discovers targets by **activity since `$TS`**, not by this snapshot alone:

```sh
gh api repos/<owner>/<repo>/pulls/<N>/reviews  --paginate --jq '[.[].id] | max // 0'
gh api repos/<owner>/<repo>/pulls/<N>/comments --paginate --jq '[.[].id] | max // 0'
```

After the dispatch, an artifact that post-dates the snapshot (id above that PR's pre-dispatch max) is **new** — but "newer than baseline" is **not** the same as "posted by *this* run": a concurrent *independent* reviewer could also post after the snapshot, and if this dispatch fails, step 5 must not accept that other review as this run's verdict. So also **tag this run**: generate a nonce **and retain it in the dispatcher**, then pass that same value through the **environment** — never the `review-post!` prompt, which stays exact — and have the reviewer echo it as a trailer in its overall review (rubric output contract):

```sh
RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)-$$-$RANDOM"          # generate + RETAIN before dispatch
PHX_REVIEW_RUN_ID="$RUN_ID" GH_TOKEN="$(cat <reviewer-token>)" \
  codex exec resume <uuid> "review-post!"                # drop the GH_TOKEN prefix if not using a reviewer identity
```

Keep `$RUN_ID` in the dispatcher — the command-scoped assignment reaches the reviewer but the dispatcher needs its **own** copy to compare against the GitHub trailer after the run returns. Step 5's auto-advance then requires the clean tip verdict to **carry `$RUN_ID`** (not merely a post-snapshot id). Fail-closed: no matching run-id ⇒ not this dispatch's verdict ⇒ do not advance, re-dispatch.

**The reviewer session authenticates as the reviewer identity, not the author (D-050).** Where the B-063 approval hook is in use, the clean-review commit status the reviewer sets is trusted by the hook **only** if it was issued by a GitHub account distinct from the PR author and matching the hook's `PHX_REVIEWER_LOGIN`. So the dispatch runs the reviewer's `gh` as that identity — e.g. `GH_TOKEN="$(cat <reviewer-token-path>)" codex exec resume <uuid> "review-post!" …` (the token is host-local operator config, never committed; its login must equal `PHX_REVIEWER_LOGIN`). A project not using the hook can skip this; relay and per-commit coverage are unaffected either way.

### 4. Collect and relay

**Discover the full dispatch target set by activity since `$TS` — any state — then collect by number.** `review-post!` reviewed whatever was open *at dispatch*, which is **not** the step-3 snapshot: a target can **close** before collection, and a PR can **open/reopen in the gap** and even **close again** before collection — in which case it is in neither the snapshot nor the live-open list, yet carries a real verdict. So discover candidates by **what changed in the dispatch window, regardless of state**, from the **Issues REST endpoint's server-side `since` filter** — the purpose-built "changed since T" query. Do **not** use `gh pr list --search` (its search index **lags**, silently omitting a just-changed PR) and do **not** page the pulls list by `updated` (a mutable sort key: a row whose `updated_at` changes mid-traversal can shift to an already-read page and be **skipped** — e.g. page 1 `[41,40]`, PR 39 gets a comment, page 2 becomes `[40,38]`, omitting 39). The Issues endpoint filters `since` **server-side** and is paged in stable **creation** order; PRs are the rows with a `.pull_request` field:

```sh
gh api "repos/<owner>/<repo>/issues?state=all&sort=created&direction=desc&since=$TS&per_page=100" --paginate \
  --jq '.[] | select(.pull_request) | .number'
```

Take the **union** (deduplicated) of those numbers with the step-3 snapshot targets, and collect each **by number** (`gh api repos/<o>/<r>/pulls/<N>/reviews|comments`, paginated) even when `gh pr view <N>` now shows it closed. A review carrying **this run's `run-id:` trailer** attributes itself to this dispatch **even with no snapshot baseline** (a gap-opened target — its trailered artifacts are all new). **If candidate discovery fails, the REST pagination truncates, or coverage of the dispatch set otherwise can't be established, report the collection `incomplete`** rather than claim full coverage. Auto-advance (step 5) is still keyed to the **live-open** state, never a transcript number.

**GitHub is the only source of truth for the relay (D-051).** Fetch what actually landed on GitHub via `gh api` — never a local file, never the dispatch's stdout, never a transcript claim; never fill a gap from a file. **Whether the run posted anything is decided by the snapshot test (below), not by what is present at the live head** — a dispatch can post to a head that then moves. Record the live head SHA, and retain each artifact's **`commit_id`, its ordering key (`submitted_at` for reviews, `created_at` for comments), and its identity (`id`, and for comments `pull_request_review_id`)** — step 5's latest-artifact-wins determination depends on all three, and endpoint return order is not a reliable substitute:

```sh
HEAD=$(gh pr view <N> --json headRefOid -q .headRefOid)
gh api repos/<owner>/<repo>/pulls/<N>/reviews  --paginate --jq '.[] | "[\(.state)] id=\(.id) commit=\(.commit_id) submitted=\(.submitted_at)\n\(.body)\n"'
gh api repos/<owner>/<repo>/pulls/<N>/comments --paginate --jq '.[] | "\(.path):\(.line) id=\(.id) review=\(.pull_request_review_id) commit=\(.commit_id) created=\(.created_at)\n\(.body)\n"'
```

**Paginate both queries** (`--paginate`) — a PR with many artifacts spills past the first page, and a truncated fetch can miss the newest review or a coverage comment. Report three **distinct** facts, never conflated (D-051):

- **New GitHub activity** — artifacts whose id exceeds the step-3 snapshot. This says *something* was posted since the baseline; it does **not** say *who* posted it (a concurrent independent reviewer also clears the snapshot).
- **This dispatch's verdict** — the overall review carrying **this run's `run-id:` trailer** (`$RUN_ID`). Only that attributes an overall review to *this* dispatch. New activity **without** a matching trailer is reported as **unconfirmed attribution** — not "this dispatch posted it."
- **Applies to the live head** — `commit_id` == the current tip. Independent of the above: the head can **move during the dispatch**, leaving this dispatch's fresh artifacts on the *previous* head, so **absence at the current tip does NOT mean nothing was posted**.

Conclude "this dispatch posted nothing" only when there is **no new activity and no matching trailer** (a rate-limited or preamble-only run); if there is partial new activity but no trailer, say the outcome is **unconfirmed** and re-dispatch.

Show every finding in full — relay **all** artifacts, from every head, verbatim. (Relay is unfiltered; only the step-5 clean/merge decision filters by head and selects the latest by the retained timestamps/IDs.)

### 5. Propose the fixes in the same message — never ask whether to

**The clean verdict is scoped to the PR's live commit set and is aggregate — not a single package, not a count over the whole PR history, and not a tip-SHA-only filter.** Compute the current commit set **from live GitHub, per target PR** — `gh api repos/<owner>/<repo>/pulls/<N>/commits --paginate --jq '.[].sha'` (the PR's commits; the tip is `gh pr view <N> --json headRefOid`). **Do not** use the dispatcher's local `git rev-list origin/main..HEAD`: one `review-post!` covers *every* open PR, so the local checkout's `HEAD` is the wrong branch for all but one target, and a stale local `origin/main` can add or drop commits — the same live-state discipline as B-053. An artifact is **current** when its `commit_id` is in that live set — this deliberately keeps the per-commit coverage comments, which the output contract posts against each commit's *own* SHA, not the tip. Artifacts whose `commit_id` is **not** in the set are from a prior or amended head and are excluded in both directions: a superseded finding must not block a clean re-review, and a stale clean package must not pass for the current branch. Evaluate the clean condition over the current set, resolving supersession by **latest artifact wins** — later review rounds supersede earlier findings on commits that are still in range (fixes landed as new commits leave the earlier commits, and their original finding comments, in the range). Select "latest" by **explicitly sorting on the retained `submitted_at`/`created_at`** (and associating comments to their `pull_request_review_id`) — never by endpoint return order, which is not guaranteed and can pick a stale clean result. These timestamps are only **second-precision**, so ties are possible; resolve them **finding-wins**: a finding is superseded only by a no-finding/resolution artifact with a **strictly-later** timestamp on the same commit — an equal-timestamp finding is **not** superseded (treated as unresolved), and if the maximum-timestamp tip overall-review set contains any non-clean verdict the PR is **not** clean. This makes a false clean impossible on a tie; the only cost is a false-negative that a strictly-later re-review clears. It holds only when **(a)** the **latest** completed overall review submitted against the **tip** `headRefOid` reports zero findings at every severity **AND that review carries this dispatch's `PHX_REVIEW_RUN_ID` trailer** (step 3) — the run-id, not a mere post-snapshot id, is what attributes the verdict to *this* run; an id above the snapshot only proves the review post-dates the baseline, which a **concurrent independent reviewer** could also do. This is the authoritative aggregate verdict, since the reviewer re-assesses the whole PR each round, so it is what reconciles superseded findings. A dispatch whose run-id is **not** on a zero-findings tip review (it failed, was rate-limited, landed artifacts on a since-moved head, or the review is someone else's) must **not** auto-advance — re-dispatch and re-evaluate; **(b)** every commit in the PR's live commit set has at least one coverage artifact keyed to **that commit's own SHA** (confirming each commit was walked); and **(c)** no commit's **most recent** per-commit artifact (by the retained timestamp) is an unresolved finding — an earlier finding superseded by a later no-finding or resolution artifact on that same commit, or by the current tip verdict, does not block, but a single clean package never overrides a concurrent *unresolved* finding. (Step 4 fetches the whole history for verbatim relay; this decision uses only the current-range subset, newest-artifact-per-commit.)

**If the current set satisfies (a)–(c), do not propose fixes — there are none. Auto-advance the PR to merge + deploy per B-054** — this is the **authoring session** (the window running this skill) acting on the reviewer's clean verdict, **never the reviewer session itself** (B-062); the merge/deploy below is yours as dispatcher, not something a reviewer runs**:** first **run the full test suite** (B-056) — the single pre-merge net, since per-commit runs are targeted; for a docs-only meta-repo this is all linters + the smoke-test. **Run it against the target PR's live reviewed head, not the dispatcher's local checkout:** `review-post!` covers every open PR, so for any target but the session's own branch the local checkout is the wrong code — check out (or `git worktree add` for) the target's live `headRefOid` and run the full check set there. After the run (it can take minutes), **re-query `gh pr view <PR#> --json headRefOid`**: if the head moved — a push landed during the suite — the suite and the clean verdict are both stale, so **halt the auto-advance and re-review** the new head; never merge a head the suite did not cover. **Only if the suite is green on the still-current head**, merge **bound to that verified SHA** — `gh pr merge --rebase --delete-branch --match-head-commit <headRefOid> <PR#>` → `git checkout main && git pull --ff-only origin main` → deploy, with no separate `gogogo!`. This whole sequence — **full suite first (against the verified head), then the bound merge, then pull + deploy** — is the executable **merge→deploy node**: a project that ships `scripts/merge-deploy.sh` runs it as `scripts/merge-deploy.sh <PR#> <verified headRefOid>` — invoked **bare** (no `VAR=val` prefix, no `| tail`, no quotes; a suite needing env sources it inside the script) so the optional B-063 approval hook can recognize it — **appending `--require-clean-review` ONLY when this project is configured for the B-063 status hook** (the operator has set `PHX_REVIEWER_LOGIN`): that flag is the auto-advance execution-mode marker that makes the node re-verify the reviewer's clean-review status at the merge boundary (PR #36 :231), and the hook requires it. A project that ships the script/skill but **leaves the hook disabled** (the A-023 default) has no reviewer status and **omits the flag** — the plain B-054 invocation, unchanged (PR #36 :181). Where the hook is configured, it also requires the reviewer's `phoenix/clean-review=success` commit status on the head (set by the zero-findings `review-post!` per B-045/D-049) plus a `PHX_MERGE_DEPLOY_AUTHORING=1` authoring-env marker — passing the SHA this clean verdict was bound to, which the node merges **and no other** (it refuses if the live head differs, so it never merges an unreviewed head; the full suite is its mandatory first step; a red suite exits non-zero and nothing merges — B-060) — and the meta-repo runs the equivalent steps inline. **This auto-advance path always deploys** — it is the clean-review zero-friction merge→deploy, so invoke the node with **no** `--no-deploy` flag. (The node's optional `--no-deploy` — merge + sync `main`, hold `scripts/deploy.sh` — is for a **hand-run** merge the operator deliberately means to hold, e.g. a docs change or a batched/timed deploy; D-044. It is never used on this autonomous path, which has no operator to hold it.) **Inert diffs scope this (B-061):** before running the suite, classify the target's **net diff** — `git diff --name-only origin/main...<headRefOid>`. If **every** changed file is meta-prose — `docs/` or a root-level `*.md`, **excluding `templates/**` and `scripts/**`** (the shipped product and tooling, never inert in this repo) — the diff is **inert**: skip the **smoke-test** (the kit's only expensive tier; the fast doc/spec linters still run) and skip the **deploy** step (publishing *is* the merge here, so there is nothing more to do). **Fail-closed:** any file outside that set, an empty diff, or any error → run the **full** suite (all six linters + smoke-test) and deploy as normal. A project that ships `scripts/merge-deploy.sh` gets this from the script's `classify_diff()`; the meta-repo applies the same predicate inline. The `--match-head-commit` closes the residual TOCTOU window between the post-suite head query and the merge mutation: if a push lands in that final window GitHub **rejects** the merge, which is treated as a moved head — halt the auto-advance and re-review, never retry the merge unqualified. A **red** full suite likewise halts the auto-advance — do not merge — and is **reported with concrete fixes proposed** (an ordinary gated proposal per B-049, the same shape as the review-finding fixes below): show the failing output, then in the same message propose the change that addresses it, never merely surfacing the failure and stopping (B-058). (The full suite is the merge-node pre-merge gate and runs **only** here, not in per-iteration CI — B-058.) If the latest overall review was not submitted against the live tip (e.g. a fix landed after it), the verdict is stale — re-review before any merge. Any **unresolved** finding at **any** severity (a commit whose most-recent per-commit artifact is a finding, or a non-zero latest tip verdict) — from **any** reviewer — instead falls through to the fix proposal below.

After the verbatim findings, **in the same message**, propose the concrete change that addresses each one. Do not ask *"want me to fix these?"* — the answer is always yes, so the question is a null option (B-038) and a message that ends with it has no concrete proposal (B-027). It costs the user a round-trip to say something you already knew.

**Proposing a fix is not judging a finding.** Judging is deciding a finding is valid, ranking it, dismissing it, or agreeing with it ahead of the user. Proposing is: *given this finding as written, here is the change that addresses it.* The proposal endorses nothing — the user still decides, but decides on a real plan instead of on whether to be shown one.

Each proposed fix names specific files and specific changes, the way any proposal does. Vague restatement of the finding is not a proposal.

**Mechanical findings are already fixed, not proposed.** Under B-048's constraint (4), a bundled address-review node fixes findings needing no interpretation — a broken link, a stale version reference, a missing required entry — commits, updates the PR and re-dispatches. Those never reach this step. Only findings requiring judgement arrive here, and they arrive *with a plan attached*.

The proposal is an ordinary one and must obey the format in full — every option prefixed `✏️ **[change]**` or `👀 **[info]**`, closing with the bounded command line (B-049). Put acting on everything first, since that is the common case.

**Pick the invitation form by whether the fix options exclude each other.** Scopes that overlap — *fix all* versus *fix a subset* — are mutually exclusive, so the form is `Choose one:` and no combination is listed:

> **Choose one:**
>
> 1. ✏️ **[change]** Fix all three findings — `<file>:<line>` each, named concretely.
> 2. ✏️ **[change]** Fix the two Blocks only, leaving the Strong.
> 3. 👀 **[info]** Walk finding 2 in detail before deciding.
>
> `` `1 gogogo!`, `2 gogogo!` or `3` ``

Use `Choose any (in order):` only when the options are genuinely independent — one per finding, each fixable alone — and then the all-`[change]` combination **must** appear in the command line:

> **Choose any (in order):**
>
> 1. ✏️ **[change]** Fix the `0600` ledger mode finding — `<file>:<line>`.
> 2. ✏️ **[change]** Fix the generation-retention finding — `<file>:<line>`.
> 3. 👀 **[info]** Walk either finding in detail first.
>
> `` `1 gogogo!`, `2 gogogo!`, `1 2 gogogo!` or `3` ``

**What this step must never do:** dispute a finding, rank findings by your own severity, tell the user which to skip, or characterise one as wrong.

That includes deciding a finding is mistaken and proposing a rebuttal. An earlier draft of this step permitted exactly that, arguing the judgement was acceptable because it was expressed as a proposal. It is not: **deciding a finding is wrong is the judgement**, whatever is done with the conclusion afterwards. Every fix proposed here is strictly responsive to a finding as written. If the user asks what you think, answer then — and a rebuttal is a fine thing to propose *once they have asked*.

**The only file this skill writes is the session pin** (`~/.claude/codex-review-sessions.json`), and only after the user names a session. That is a user-scoped preference record outside every repository — the same class of write the gate already exempts. It edits no tracked file, no project file, and nothing under the repository. Acting on a finding is always a separate gated proposal.

## Notes

- Codex posts to GitHub itself and verifies each write with a read-back. You are not in the transport path and should not add yourself to it.
- Watch for contract gaps worth mentioning *after* the findings: the rubric requires one comment per commit including clean ones, and a run may post only inline comments plus a summary. Reporting a gap in coverage is not judging a finding.
- Reviews are the reviewer's; commits are yours. Never edit or "tidy" a posted comment.
