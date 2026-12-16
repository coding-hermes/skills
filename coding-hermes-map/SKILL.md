---
name: coding-hermes-map
description: Skill map for all coding-hermes skills. Shows what each skill does, when to use it, when to skip it, and which role owns it. Included in every coding-hermes skill so agents always know the full toolbox.
version: 2.0.0
author: Bane + Hermes
platforms: [linux]
metadata:
  hermes:
    tags: [coding-hermes, map, reference, navigation]
---

# Coding Hermes — Skill Map

Every coding-hermes skill ships this map. Load any one skill and you get the full
picture: which role owns which work, which skill to load for a phase, when to skip
it, and where the depth lives. **Load this map at the start of any coding-hermes
session**, then pull individual skills LAZILY as a phase needs them — never preload
the whole fleet.

How to read a catalog row: **Load when** is the trigger, **Skip when** is the
negative condition, **Role/layer** is who owns it. The full procedure for any skill
is in that skill's own `SKILL.md` (and its `references/`); this map routes you there,
it does not replace it.

## Which role loads what

The five installed `ch-*` agent profiles map to the fleet roles like this. A profile
name is an intent, not proof of runtime wiring — the scheduler's lane row and the
namespace default decide what actually runs.

| Profile | Role | Entry skills | What it owns |
|---|---|---|---|
| **ch-cos** | Chief of Staff | coding-hermes-cos, coding-hermes-map | Initiative management, acceptance push, daily self-audit across the fleet. Coordinates; does not write code. |
| **ch-pm** | Project Manager (-pm lane) | coding-hermes-project-manager, coding-hermes-map | Board dispatchability, clear acceptance criteria, evidence-verified closes. |
| **ch-foreman** | Project Foreman (foreman lane) | coding-hermes-foreman, coding-hermes-self-heal, coding-hermes-discovery, coding-hermes-never-done, coding-hermes-specs, coding-hermes-worker-model, coding-hermes-map | Runs the delivery loop, dispatches workers, verifies what lands. |
| **ch-worker** | Worker (task implementation) | coding-hermes-worker, coding-hermes-map | Implements one assigned task in its worktree. Dispatched by a foreman, not a recurring satellite. |
| **ch-sync** | Memory Sync (-sync lane) | context-sync-duckbrain (+ project *-sync-data / *-namespace) | Bounded DuckBrain namespace syncs with a completion gate. Distribution exists; profile not installed on this host. |

### Lane roles without a dedicated ch-* profile

These are recurring satellite lanes. Do not assume one of the five profiles above
executes them; each is driven by its own lane row + namespace prompt.

| Lane suffix | Loads | Notes |
|---|---|---|
| `-qa` | qa-foreman-ops | Clean-machine brittleness battery; files QA-* rows. |
| `-dogfood` | coding-hermes-dogfood | Deep hands-on value discovery; files findings. |
| `-releng` | coding-hermes-releng | Release decisions, cuts, audits. |
| `-review` | carterlasalle-project-review (+ review ns prompt) | Hands-on project review verdicts. |
| `-docs` | coding-hermes-docs | Documentation gap audits. |
| `-readme` | coding-hermes-readme | README staleness/accuracy audits. |
| `-ops` | coding-hermes-ops | Containers, metrics, alerts, supervision, deploy paths. |
| `-perf` | coding-hermes-perf | Profile and speed up; PERF-* rows. |

## Phase flow — one tick, end to end

```mermaid
graph TD
    subgraph "Phase 0 — Prepare"
        CFG[coding-hermes-config<br/>Fleet keys/models/paths<br/>When: first, always<br/>Why: every skill reads it]
        SH[coding-hermes-self-heal<br/>Identity, co-author, pull, cleanup<br/>When: start of every tick<br/>Why: clean working state]
    end
    subgraph "Phase 1 — Orient"
        MAP[coding-hermes-map<br/>This map<br/>When: session start<br/>Why: pick the right skill]
        BD[coding-hermes-boardctl<br/>Read board, select work<br/>When: after self-heal<br/>Why: decide what to do or idle]
    end
    subgraph "Phase 2 — Discover"
        DS[coding-hermes-discovery<br/>Build/vet/test/lint/endpoints<br/>When: board is empty<br/>Why: find work humans missed]
        ND[coding-hermes-never-done<br/>Empty board = find more work<br/>When: foreman considers stopping<br/>Why: anti-self-disable]
    end
    subgraph "Phase 3 — Plan"
        WM[coding-hermes-worker-model<br/>Pick model by capability<br/>When: assigning a task<br/>Why: right model at right price]
        SP[coding-hermes-specs<br/>Implementation-ready spec/brief<br/>When: a worker needs exact intent<br/>Why: unambiguous dispatch]
    end
    subgraph "Phase 4 — Work"
        WK[coding-hermes-worker<br/>Write code, don't plan<br/>When: implementing a task<br/>Why: isolates work from foreman]
        TB[coding-hermes-trailblazer<br/>Probe adjacent systems<br/>When: risky cross-system change<br/>Why: find preventable failures early]
    end
    subgraph "Phase 5 — Verify & Close"
        GD[GitReins guard<br/>Secrets/build/lint/tests<br/>When: before every commit<br/>Why: blocks broken code]
        CO[Closeout<br/>Evidence, hashes, board row<br/>When: work lands<br/>Why: done is proven, not claimed]
    end
    subgraph "Phase 6 — Remember"
        DB[DuckBrain<br/>Project facts/decisions/pitfalls<br/>When: after meaningful work<br/>Why: survives sessions]
        LR[Skills repo references/<br/>Generalized lesson via PR<br/>When: a rule generalizes<br/>Why: improves future ticks]
    end
    CFG --> SH --> MAP --> BD
    BD --> DS
    BD --> ND
    DS --> WM
    WM --> SP --> WK
    WK --> TB --> GD --> CO
    CO --> DB --> LR
```

### Foreman preflight ordering (unattended ticks)

On unattended foreman ticks, make the opening tool batch the skill loads and any
explicitly mandated `fabric_status` only — do not parallelize Git, board, remote or
CI probes with those loads, because they can run before their ownership rules are
known. Treat `git fetch` as a write to shared tracking refs, not a harmless read.
Load `unattended-session-execution`, the project's own `coding-hermes-foreman-<project>`
ops skill, and `coding-hermes-self-heal` before any terminal command, board read,
DuckBrain call, CI query, GitReins mutation, worktree creation or worker dispatch.
Resolve checkout ownership before fetch, authoritative selection or mutation; a board
reader naming a remote-tracking ref does not prove that ref is fresh. Load
`duckbrain-write-verify-content-string` before the FIRST DuckBrain write of a tick,
not after a refusal.

## Traceability — `ch:trace`

Fleet work carries a `ch:trace` marker so a board row, commit, memory or verdict can
be traced back to the card and tick that produced it. The doctrine, the exact grammar
and the mechanical enforcement live in the **`coding-hermes-traceability`** skill
(load it before writing board rows, commits or memories that must be traceable). That
skill is **not bundled in the `ch-*` profile payloads** — pull it when a task needs
traceability, and do not assume it is present just because this map mentions it.

## Full skill catalog

Denominator: the 51 skills in `skills-manifest.json` (the shipped/pinned set) plus
`coding-hermes-autoshuffle` and `coding-hermes-kanban`, which are real loadable skills
but not yet in the manifest. Descriptions are verbatim from each skill's frontmatter.

| Skill | What it does | Load when | Skip when | Role/layer |
|---|---|---|---|---|
| `carterlasalle-project-review` | Use when asked to explore, test, and report on a project — hands-on clone/build/run/compare review, delivered as one self-contained HTML verdict. | Asked to explore, test and report on a project as a hands-on review (clone/build/run/compare) delivered as one HTML verdict. | Not a review request; normal implementation work. | review lane |
| `causal-outcome-strategist` | Predictive causal reasoning for decisions: rank possible outcomes, build causal chains then webs, map which factors trigger which conditions, then influence the wanted outcome by manipulating the right inputs at the right times under the right conditions. Use for fleet dispatch strategy, provider failover, incident prevention, spec/negotiation strategy, and any multi-step decision where acting on the first plausible move is a trap. | Ranking possible outcomes for a decision and building causal chains/webs to see which factors trigger which conditions. | No decision to rank, or the question is not predictive/causal. | analysis |
| `coding-hermes-autoshuffle` | Use when the owner says get these cards done. Drive the board until it is done. | The owner says “get these cards done” and a standing goal must drive the board to completion. | No board goal, or the work is a single bounded change. | cos/foreman orchestration |
| `coding-hermes-bankai` | BANKAI: full-auto mode — finish ALL tasks, drive the fleet. | Full-auto mode is requested: finish ALL tasks and drive the fleet without per-tick gating. | Normal bounded tick; bankai overrides the usual gates. | fleet |
| `coding-hermes-boardctl` | Use when reading, writing, or validating coding-hermes JSONL foreman boards — boardctl CLI (list/show/create/update/event/header/validate/stats). The JSONL files ARE the board; board.db/parquet retired 2026-09-03. | Any read, write, create, update, event-append or validate of a coding-hermes JSONL foreman board. | No board work in scope. | foreman/pm/worker |
| `coding-hermes-broker` | Scheduling brain — explains the weight-budget knapsack model deciding which projects run and when; reference for tuning fleet scheduling. | Explaining or tuning the weight-budget knapsack that decides which projects run and when. | Not touching scheduling. | fleet/ops |
| `coding-hermes-config` | Foundation config skill — loads FIRST for all coding-hermes skills; stores fleet setup (keys, models, providers, paths) in DuckBrain /fleet/config. | Foundation config — load FIRST for any coding-hermes work; fleet keys, models, providers and paths live in DuckBrain /fleet/config. | Never skipped; it is the foundation every other skill reads. | fleet/foundation |
| `coding-hermes-cos` | Chief of Staff — daily kanban-native initiative management for the coding-hermes fleet. Tracks initiatives (long-lived blocks of intent) across projects, shepherds the foremen that implement them, unblocks what is stuck, and pushes acceptance until initiatives are PROVEN complete — never merely marked done. Self-audits its own calls and the system daily. Reports to the project review channel. | Chief-of-Staff role: daily kanban-native initiative management across the fleet (ch-cos). | Not CoS/initiative work. | cos |
| `coding-hermes-discovery` | Discovery sweep for coding-hermes foremen — finds work when the board is empty. Ordered priority sweep: build integrity, live endpoints, spec alignment, CI audit, dependency vuln scan, dependency integrity, WebUI admin panel, E2E verification, real-world input pipeline test. Covers Go, Python, Node/TypeScript, and Rust stacks. Self-contained — loadable by any foreman cron job without needing the full foreman skill. | The board is empty and work must be found (build integrity, endpoints, spec alignment sweep). | The board already has actionable tasks. | foreman |
| `coding-hermes-docs` | Use when auditing a project for documentation gaps, or when a weekly documentation-health lane runs — including the fleet's own skills directory. Files each gap as an actionable row for the owning foreman and its worker; never writes the docs itself. | Auditing a project for documentation gaps, or the weekly docs-health lane (including the skills dir). | Not a docs task. | docs lane |
| `coding-hermes-dogfood` | Value discovery through real use. Picks a random fleet project and does a DEEP hands-on dogfood run — not test scripts, but actually USING the system the way a real user would: integrate the library into something, sign up for the website and do a real task, run the CLI end-to-end, drive the API. Then judges whether it delivers value, how hard it is to use, and feeds every finding back: tasks on the board, docs and integration guides, skill directories in the project so other agents learn how to use it, and a diagnostic trail (how things were built, errors hit, the right way) that lets a user later ask "is this project worth anything / does it actually work?" and get a real answer from the repo records — not "all tests are green". | Value discovery by actually USING a randomly picked fleet project deeply — the dogfood lane. | Not a dogfood run. | dogfood lane |
| `coding-hermes-fast-build-loop` | Use when a board or initiative must become working code fast: the CoS frames and reviews, a managed foreman loop rips rows end-to-end, and every landing is verified in the tree — not scheduler pacing. | A board or initiative must become working code fast: CoS frames/reviews, foreman rips rows end-to-end. | Not a fast build push. | cos/foreman |
| `coding-hermes-foreman` | Full SDLC project delivery loop. Per-project foreman that self-heals, scans tasks, analyzes impact, loads memory, spawns workers, verifies quality, commits, learns, and scans external signals. Loaded by every coding-hermes foreman cron job. Follows the fleet architecture. | Full SDLC delivery loop — load on every foreman tick (self-heal, scan, dispatch, verify, close). | Never skipped; it is the core foreman loop. | foreman |
| `coding-hermes-foreman-imposter` | Use when this session must act as the coding-Hermes foreman. | This conversation must act as the foreman itself (direct-contact mode, no coordinator handoff). | A scheduled foreman already owns the task, or no coordination is needed. | foreman |
| `coding-hermes-hardening-loop` | Use when hardening an existing system end-to-end in a self-sustaining loop — one row per worker, coordinator-verified proof, deploy as the test, quorum between waves. | Hardening an existing system end-to-end in a self-sustaining loop (one row per worker, deploy-as-test). | Greenfield work, or not a hardening pass. | foreman |
| `coding-hermes-jsonl-board-append` | Append events to foreman JSONL boards — appender usage. | Appending events/rows to a foreman JSONL board with the appender. | No board append needed. | foreman/worker |
| `coding-hermes-kanban` | Use when creating or wiring Coding Hermes Kanban cards. Four layers and their defaults. | Creating or wiring Coding Hermes Kanban cards (four layers, defaults, dependency law). | No card creation/wiring in scope. | cos/pm |
| `coding-hermes-map` | Skill map for all coding-hermes skills. Shows what each skill does, when to use it, and why. Included in every coding-hermes skill so agents always know the full toolbox. | This map — load at the start of any coding-hermes session, or whenever you need the full toolbox and which skill to pull. | Never skipped; it is the navigation surface. | all/foundation |
| `coding-hermes-middle-out` | Middle-out development — build from the engine outward. Every package must be wired to CLI/HTTP/gRPC before "done." Catches the "all tests pass, nothing usable" failure mode. | Building from the engine outward so every package is wired to CLI/HTTP/gRPC before “done”. | Not building a system where wiring matters. | worker/foreman |
| `coding-hermes-model-router` | Task decomposition and model routing — break projects into independently executable tasks, score by priority/complexity/capability, route each to the least expensive model that can complete it reliably | Decomposing a project into independently executable tasks and routing each to a model by priority/complexity/capability. | A single already-scoped task needs no decomposition. | foreman/cos |
| `coding-hermes-nasa-spec` | Full design spec method: Rumsfeld, flows, contracts, quorum. | A system needs a full design spec before code exists (Rumsfeld → flows → contracts → quorum). | The change is one bounded fix with no design surface. | foreman/cos |
| `coding-hermes-never-done` | Foreman self-improvement loop — empty board means find more work, not stop. 14-point audit covering specs, docs, tests, deps, pitfalls, performance, endpoints, CI, DuckBrain, code quality, middle-out wiring, usability, E2E testing, and GitReins judge. See references/doc-coverage-checklist.md for the complete 9-file doc checklist. | Foreman self-improvement: an empty board means find more work, not stop (14-point audit). | Never skipped; it is the perpetual anti-self-disable guard. | foreman |
| `coding-hermes-north-star` | ⚠ frontmatter missing/broken — skill may not load; fix before relying on it | Need the north-star architecture — what coding-hermes is, why, and how the pieces fit. | Implementation detail; not big-picture orientation. | fleet/foundation |
| `coding-hermes-ops` | Use when a lane must cover OPERATIONS — containers, orchestration, metrics, alerts, supervision, backup, deploy paths — or when new work is being deployed to the fleet and its ops surface would otherwise go unwatched. | Operations lane: containers, orchestration, metrics, alerts, supervision, backup, deploy paths. | Not an ops task. | ops lane |
| `coding-hermes-perf` | Use when profiling or speeding up any project — measure first, profile where the numbers point, change ONE thing, re-measure; PERF-* rows on the owning board. | Profiling or speeding up a project — measure, profile, change ONE thing, re-measure (perf lane). | Not a performance task. | perf lane |
| `coding-hermes-plus-ultra` | PLUS ULTRA: finish ALL tasks, then improve the system. | PLUS ULTRA mode: finish ALL tasks, then improve the system. | Normal bounded work. | fleet |
| `coding-hermes-prd-to-contracts` | Use when rebuilding a failed system or kicking off a greenfield project — owner-interview PRD with multi-round agent-panel consensus, then specs/contracts by the same panel. | Rebuilding a failed system or kicking off greenfield: owner-interview PRD + agent-panel consensus → specs/contracts. | Not a rebuild or greenfield kickoff. | cos/foreman |
| `coding-hermes-project-manager` | The Project Manager layer of the Stand-In gap-pusher. Coordinates gap-hunting across the fleet like a PM: spawns parallel subagents per cycle so many gaps get found at once, runs a PRE-ADD GATE before any task is written (will the scheduler actually fix it? — format valid, project enabled, foreman woken), and keeps a tracking ledger of every item from prior runs: added → picked up → complete → VERIFIED (fix actually landed). Each cycle re-checks last run's items, verifies the fixes with real commands, updates statuses, and escalates stale items. Owns the fleet board as its project list, reports to the user as its stakeholder, and leaves a decision trail in DuckBrain. | Project Manager layer — coordinate gap-hunting across the fleet like a PM (ch-pm / -pm lane). | Not PM work. | pm |
| `coding-hermes-quorum` | Use when Bane says quorum — convene judge seats to decide. | Bane says quorum, or a decision must be made by convening judge seats. | No quorum/judge decision needed. | fleet/review |
| `coding-hermes-readme` | Use when auditing a project's README for staleness and accuracy, or when a weekly README-health lane runs. Files findings as rows for the owning foreman; never edits the README itself. | Auditing a project's README for staleness/accuracy, or the weekly README-health lane (readme lane). | Not a README task. | readme lane |
| `coding-hermes-releng` | Use when deciding, cutting, or auditing a fleet release. | Deciding, cutting, or auditing a fleet release (releng lane). | Not a release task. | releng lane |
| `coding-hermes-remote-bunker` | Working on a REMOTE bunker agent from your own machine — choosing between the SSHFS mount, the socket-served toolsd surface, and plain remote exec, and why that choice decides which credentials can reach GitHub and other SSH resources. | Working on a REMOTE bunker agent from your own machine (SSHFS / toolsd socket / remote exec). | Local work; no remote bunker involved. | ops/foreman |
| `coding-hermes-retrospective-self-improvement` | Use when the owner says the agent is being stupid about work, is flailing/guessing, or says plan it / subgoals / verify — the full chain: problem → quorum → goal → subgoals → per-subgoal verify → quorum verify. | The owner says the agent is being stupid/flailing, or asks to plan it / subgoals / verify. | Not flagged by the owner. | foreman/cos |
| `coding-hermes-scheduler` | How to operate the coding-hermes weight-budget scheduler. Covers project management via HTTP API, monitoring tick outcomes, debugging stuck ticks, tuning budget/concurrency/cooldown, and the verify test suite. | Operating the weight-budget scheduler: HTTP API, monitoring ticks, debugging stuck ticks, tuning. | Not touching the scheduler. | fleet/ops |
| `coding-hermes-self-heal` | Self-healing protocol for coding-hermes foremen. Before touching any tasks, enforce git identity, resolve co-author from ~/.hermes/.env, pull --rebase, handle dirty workdir (stash/commit completed work), clean GitReins state, check CI health, and verify the environment. Extracted from coding-hermes-foreman Step 0. Self-contained — no foreman loop dependency. | Self-healing protocol — load at the start of every tick before touching tasks (identity, co-author, pull, cleanup). | Never skipped; it precedes all task work. | foreman/worker |
| `coding-hermes-skill-authoring` | How fleet skills should look — portable decision-frameworks that teach an agent HOW to find and choose (projects, models, lanes, targets), never the answer itself. Structural conventions, the Portability Law, and the decision-framework template every fleet skill should follow. | Authoring or editing a fleet skill — portable decision-frameworks, not answers. | Not authoring a skill. | tool |
| `coding-hermes-specs` | Write implementation-ready specs for coding-hermes workers. Exact Go interfaces, DDL, error paths, wiring, edge cases. A worker reading the spec must produce correct code with zero clarifying questions. | Writing implementation-ready specs/briefs for workers (exact interfaces, DDL, error paths, wiring). | No worker spec/brief needed. | foreman |
| `coding-hermes-stuck-lane-triage` | Diagnose a fleet lane that keeps firing without finishing work. Separates the three independent facts — why it fires so often (admission mode), why ticks come back empty (outcome mix), and what is actually blocking it (the barrier). Includes the coverage-proof gate that makes residue deletion safe, and the reporting shape an owner can act on. | Diagnosing a fleet lane that keeps firing without finishing work (admission vs cadence vs output). | The lane is healthy. | ops/foreman |
| `coding-hermes-supervisor` | Fleet-level maintenance cron — monitors and balances all coding-hermes projects. Heals broken foremen, audits fleet health, rebalances models and schedules, detects orphans, and produces HTML reports. Runs every 4h. | Fleet-level maintenance cron: heal broken foremen, audit fleet health, rebalance models/scheduling. | Single-project work; not fleet maintenance. | fleet/ops |
| `coding-hermes-testing` | Front-to-Back / Back-to-Front comprehensive testing — wire verification, structural validation, negative testing, visual rendering, encryption-key correctness. Goes beyond basic unit/integration into real system validation. | Front-to-Back / Back-to-Front comprehensive testing: wiring, structural, negative, visual, key-corruption. | Not designing/running comprehensive tests. | worker/qa |
| `coding-hermes-tools-usage` | Use when editing code by hand — pick the toolsd verb. | Editing code by hand — pick the right toolsd verb. | No hand edit in scope. | worker/tool |
| `coding-hermes-trailblazer` | Proactively probe adjacent systems before changes ship. | Probing adjacent systems and release assumptions before a risky cross-system or multi-step change ships. | Routine isolated change; general backlog discovery. | foreman |
| `coding-hermes-worker` | Worker rules for coding-hermes fleet — write code, don't plan. Capability-based model selection. | Worker rules — write code, don't plan; capability-based model selection (ch-worker). | Not implementing an assigned task. | worker |
| `coding-hermes-worker-model` | Worker model selection guide — analyze task requirements, match to model capabilities via DuckBrain benchmarks, pick the right provider, avoid anti-patterns. Extracted from coding-hermes-foreman. | Picking a model for a task by matching requirements to capabilities via DuckBrain benchmarks. | Mechanical or foreman-direct tasks. | foreman/worker |
| `coding-hermes-writing` | Use when writing or editing ANY file in the coding-hermes/skills repo — SKILL.md frontmatter, body structure, section style, references/, the normative manifest, or dispatch classes. This is the single writing authority: rules, formats, style. GitReins guard on this repo enforces the mechanical subset; the rest is review. | Writing or editing ANY file in the coding-hermes/skills repo (frontmatter, body, references, style). | Not editing the skills repo. | tool |
| `evidence-backed-reporting` | Use for evidence-backed reports: run first, write second. Every number in a report is a placeholder until a real execution produces it — no un-executed claims in a commit. | Producing an evidence-backed report: run first, write second; every number comes from a real execution. | No report to produce. | all |
| `fleet-daily-report` | Hybrid fleet report — narrative analysis for decisions + deep project data for context. Read the story to know what to fix, expand the details to know exactly what's happening before jumping into a chat. | Hybrid fleet report — narrative analysis for decisions plus deep project data for context. | Not producing a fleet report. | fleet/ops |
| `fleet-retrospective` | 90-day / year-in-review retrospectives for any fleet project — collect raw data from git, scheduler DB, boards, and CI; distill a facts digest; run 3 parallel analyst agents; synthesize a dark mobile-first HTML report; feed the top gaps back as board tasks. | 90-day / year-in-review retrospectives for any fleet project (git, scheduler DB, boards, CI). | Not a retrospective. | fleet/cos |
| `github-app-auth` | Use when a host needs GitHub auth. Mint scoped App tokens. | A host needs GitHub auth — mint scoped App tokens. | GitHub auth is already configured. | ops/tool |
| `gitreins-config-watchdog` | Daily cron that catches GitReins guard-config downgrades — agents weakening secrets/tests/hooks to make commits go through. | Daily cron that catches GitReins guard-config downgrades (weakened secrets/tests/hooks). | Not the watchdog cron. | ops/fleet |
| `model-current-reference` | Use when picking a model or refreshing the models list. | Picking a model or refreshing the models list. | The model is already known and current. | tool |
| `outcome-strategist-noncausal` | Experimental seminar twin of causal-outcome-strategist: identical decision discipline but prediction/association-based — no causal claims. Ranks outcomes, builds temporal sequence chains and co-occurrence webs from observed history, identifies tracking variables, and acts by repeating what historically preceded good outcomes at the times they preceded them. | Experimental non-causal twin of causal-outcome-strategist — prediction/association-based ranking, no causal claims. | Causal analysis is wanted (use causal-outcome-strategist). | analysis |
| `update-patch` | Use when running or maintaining the weekly update-and-patch lane that injects UPD-* dep-audit rows onto fleet boards. Covers the deterministic cron, the board-append rules, and how foremen execute the injected tasks. | Running/maintaining the weekly update-and-patch lane that injects UPD-* dep-audit rows onto fleet boards. | Not that lane. | ops/fleet |

### Real skills that are NOT in the shipped manifest

The 51-skill manifest is what the GitOps contract pins and ships. These real, loadable
skills are outside it, so they are not pinned/shipped yet — add them to
`skills-manifest.json` and regenerate the lock before relying on them in a distribution:

- **In the upstream repo but not manifested:** `coding-hermes-autoshuffle`
- **Local-only (not in the upstream repo):** `coding-hermes-kanban`
- **Nested in the repo but not manifested:** `development/spec-rating`, `development/spec-writing`, `skills/coding-hermes-broth`, `skills/coding-hermes-config`, `skills/coding-hermes-cron-schema`, `skills/coding-hermes-star`, `skills/guided-spec-review`, `software-development/doc-writer-weekly`, `software-development/releases`

(`skills/coding-hermes-config` also shadows the top-level `coding-hermes-config`;
resolve the duplicate before shipping the nested copy.)

## Where learnings are documented (and where they are NOT)

| Kind of learning | Goes to | Never to |
|---|---|---|
| Project fact, decision, pitfall (only true for this project) | DuckBrain `<project>` namespace | the skill files |
| Lesson that generalizes to every future tick of this skill | skills repo `references/<topic>.md` **via PR**, linked from the skill | local `~/.hermes/skills` |
| Whole new procedure the fleet repeats | a new/extended skill in the skills repo **via PR** | local `~/.hermes/skills` |
| Raw evidence, receipts, logs | the tick receipt / board row | skill files, DuckBrain payloads |

## Skills are deployed, not edited (skill lock)

`~/.hermes/skills` is a **deploy target, not a workspace**. The hourly enforcer
(`~/.hermes/scripts/skill-lock-enforce.sh`) reverts LOCKED core skills
(`coding-hermes-foreman`, `-worker`, `-boardctl`, `-scheduler`, `-bankai`, `-broker`,
`-config`) to the repo copy — any local edit is silently undone within the hour, by
design. The only write path is: edit in **the repo** → commit → land on `origin/main`
→ run the enforcer → verify the live copy by grep. Logs: `~/.hermes/logs/skill-lock.log`.
(`coding-hermes-map` is NOT in the locked list, but the same repo-first rule applies:
edit here, not in `~/.hermes/skills`.)

## Execution goals (what "correct" measures)

- Wave floor is 1; wave_size=0 must cite a concrete active hazard, never arithmetic.
- A dirty board is not automatically a whole-tick stop: attribute each changed path and
  check the ownership gate before calling a checkout clean or committing inherited residue.
- Foreman dry target **< 10%, ideally < 1%** — dry ticks must be true empty-board receipts.
- Every closed row carries evidence (hashes, CI, test output); "done" is proven, not claimed.

## Task routing by type

| Task type | Skills to load |
|-----------|----------------|
| Go code (complex) | worker-model, worker |
| Go code (mechanical) | worker-model, worker |
| Python/TypeScript | worker-model, worker |
| Shell/CLI | worker-model, worker |
| Docs/Specs | coding-hermes-specs (+ docs/readme lane skills) — foreman-direct |
| Dependencies | foreman-direct (+ update-patch lane) |
| Benchmarks | worker-model, worker |
| Architecture design | coding-hermes-nasa-spec, worker-model, worker |
| Multi-step release / cross-system change | coding-hermes-trailblazer + relevant implementation/QA/release skills |
| Direct-contact goal / worker wave | coding-hermes-foreman-imposter + this map |

## Skill Health — frontmatter corruption

**A skill with missing or corrupted YAML frontmatter silently disappears** — `skill_view`
returns "unsupported on this platform", which LOOKS like a platform/readiness issue but
is actually a parse failure. Verify any suspect skill with:

```bash
python3 -c "import yaml; fm=yaml.safe_load(open('SKILL.md').read().split('---',2)[1]); print(fm.get('name'))"
```

Fleet-wide sweep for broken frontmatter:

```bash
for f in ~/.hermes/skills/*/SKILL.md ~/.hermes/skills/*/*/SKILL.md; do
  python3 -c "import yaml; yaml.safe_load(open('$f').read().split('---',2)[1])" 2>/dev/null || echo "BROKEN: $f"
done
```

**Live example found while rebuilding this map:** `coding-hermes-north-star/SKILL.md`
has NO frontmatter block (it opens with `# coding-hermes-north-star`), so it is in the
manifest but cannot be loaded by the runtime. Fix its frontmatter before relying on it.

## Reference files (this skill)

- `references/blackout-slowdown.md` — peak-pricing cost control via blackout windows.
- `references/scheduler-api-pitfalls.md` — real bugs across foreman ticks (cooldown silent-failure, reversion patterns).
- `references/project-onboarding.md` — greenfield project onboarding recipe.
- `references/client-catalog-upload.md` — receiving client vendor catalogs.
- `scripts/upload-server.py` — reusable single-file HTTP upload server.

*Map rebuilt to cover the full shipped denominator with verbatim descriptions and
curated load/skip/role routing. Version 2.0.0.*
