---
name: coding-hermes-map
description: Skill map for all coding-hermes skills. Shows what each skill does, when to use it, and why. Included in every coding-hermes skill so agents always know the full toolbox.
version: 1.3.0
author: Bane + Hermes
platforms: [linux]
metadata:
  hermes:
    tags: [coding-hermes, map, reference, navigation]
---

# Coding Hermes — Skill Map

Every coding-hermes skill includes this map. Load any one skill, get the full picture.

```mermaid
graph TD
    subgraph "Orchestrator"
        AS[coding-hermes-autoshuffle<br/>Goal-driven release-to-code Kanban<br/>When: a standing goal manages hardening<br/>Why: connects release evidence to implementation work]
        CF[coding-hermes-foreman<br/>Full SDLC delivery loop<br/>When: every foreman tick<br/>Why: orchestrates all steps<br/>Law: work-order dispatch — pass the exact rows+briefs, never "pick from board"; board track runs in parallel with worker product track; Step 0.5 plan review = RULING from a fresh COS Hermes (RUN IT / CHANGES / ESCALATE) before any dispatch]
        FI[coding-hermes-foreman-imposter<br/>Current conversation owns planning and coordination<br/>When: direct foreman mode is requested<br/>Why: no coordinator handoff<br/>Law: call out the direct work; owner-gate does not bleed to ungated siblings]
    end

    subgraph "Phase 0 — Prepare"
        SH[coding-hermes-self-heal<br/>Git identity, co-author, pull, cleanup<br/>When: start of every tick<br/>Why: ensures clean working state]
        BD[coding-hermes-board<br/>Read task board, select task, self-pause<br/>When: after self-heal<br/>Why: decides what to work on or if idle]
    end

    subgraph "Phase 1 — Discover"
        DS[coding-hermes-discovery<br/>Build/vet/test/lint/vulns/endpoints<br/>When: board is empty<br/>Why: finds work that humans missed]
        AU[coding-hermes-audit<br/>NEVER-DONE 11-point audit<br/>When: discovery finds nothing<br/>Why: last-resort gap scan]
    end

    subgraph "Phase 2 — Work"
        WM[coding-hermes-worker-model<br/>Capability-based model selection<br/>When: picking a model for a task<br/>Why: right model at right price]
        WK[coding-hermes-worker<br/>Spawn independent worker session<br/>When: task needs code changes<br/>Why: isolates work from foreman]
    end

    subgraph "Ahead-of-change verification — optional"
        TB[coding-hermes-trailblazer<br/>Probe adjacent systems and release assumptions<br/>When: risky cross-system or multi-step changes<br/>Why: find preventable failures early]
    end

    subgraph "Phase 3 — Verify"
        GD[coding-hermes-guard<br/>GitReins: secrets, build, lint, tests<br/>When: before every commit<br/>Why: blocks broken code]
        GR[gitreins<br/>Guard automation via MCP<br/>When: guard step triggers<br/>Why: enforces quality gates]
    end

    subgraph "Infrastructure"
        CR[coding-hermes-cron<br/>Cron/scheduler context awareness<br/>When: running as cron job<br/>Why: avoids cron-specific pitfalls]
        HI[hilo-usage<br/>Dependency graph analysis<br/>When: need impact analysis<br/>Why: shows what depends on what]
        DB[duckbrain<br/>Persistent fleet memory<br/>When: need context/decisions<br/>Why: remembers across sessions]
        ND[never-done<br/>Anti-self-disable rule<br/>When: foreman considers disabling<br/>Why: prevents self-destruction]
    end

    CF --> SH
    FI --> WK
    FI --> GD
    CF --> BD
    CF --> DS
    CF --> WM
    CF --> WK
    CF --> GD
    BD --> DS
    BD --> AU
    WM --> WK
    CF -. consequential change .-> TB
    TB --> GD
    WK --> GD
    DS --> HI
    CF --> CR
    CF --> GR
    CF --> DB
    CF --> ND
```

## How the agents work together — one tick, end to end

The graph above shows *which skill to load*. This shows *how the agents actually interact* — who
writes what, who is allowed to change what, and where learnings land.

```mermaid
sequenceDiagram
    participant S as Scheduler daemon
    participant F as Foreman (lane session)
    participant W as Workers (worktrees)
    participant G as Guard / GitReins judge
    participant B as Board (JSONL, canonical)
    participant D as DuckBrain (project namespace)
    participant R as Skills repo (references/)

    S->>F: admit tick (board-admitted or cooldown)
    F->>F: self-heal (identity, deps, pull)
    F->>D: READ latest handoff/<project>/foreman/ — honor in-flight waves, blockers + owners (clause 16; age > cadence = crashed session → clause 15)
    F->>B: read board, select block
    Note over F,B: Dirty board is NEVER a tick barrier — commit board residue or cut worktree from a clean commit
    Note over F,B: WORK-ORDER first — named rows from reviews/owner call-outs, converted to briefs with executable acceptance; board-picking is the fallback fill, never the plan
    Note over F,B: Board track and product track run in PARALLEL: after dispatching the wave, the foreman does board work (rescope, evidence-bind, close stale) while workers execute — never idle-wait on a running worker
    F->>W: dispatch wave (1 worktree per worker, brief + ACs)
    W->>W: code + tests in worktree (never the main tree)
    W->>G: guard before commit
    G-->>F: verdict
    F->>F: merge wt branch, reap worktree
    F->>B: closeout rows (evidence, hashes)
    F->>D: WRITE handoff/<project>/foreman/<UTC> as the LAST act (state, wave table, blockers + owners, next action, evidence, session id — clause 16)
    F->>D: write project learnings (keyed facts, decisions, pitfalls)
    F->>R: durable, cross-project lesson → references/*.md via PR
    Note over F,R: NEVER edit ~/.hermes/skills directly
```

### Where learnings are documented (and where they are NOT)

| Kind of learning | Goes to | Never to |
|---|---|---|
| Project fact, decision, pitfall (only true for this project) | DuckBrain `<project>` namespace, `/project/<name>/...` | the skill files |
| Lesson that generalizes to every future tick of this skill | skills repo `references/<topic>.md` **via PR**, linked from the skill's SKILL.md | local `~/.hermes/skills` |
| Whole new procedure the fleet repeats | a new/extended skill in the skills repo **via PR** | local `~/.hermes/skills` |
| Raw evidence, receipts, logs | the tick receipt / board row | skill files, DuckBrain payloads |

### Skills are deployed, not edited (skill lock)

`~/.hermes/skills` is a **deploy target, not a workspace**. The hourly enforcer
(`~/.hermes/scripts/skill-lock-enforce.sh`) reverts LOCKED core skills (foreman, worker,
boardctl, scheduler, bankai, broker, config) to the repo copy — any local edit is silently
undone within the hour, and that is by design. The only write path is:
edit in **this repo** → commit → land on `origin/main` → run the enforcer → verify the live
copy by grep. Logs: `~/.hermes/logs/skill-lock.log`.

### Execution goals (what "correct" measures)

- Wave floor is 1; wave_size=0 must cite a concrete active hazard, never arithmetic.
- A dirty board never produces a dry tick: commit the residue or dispatch from a clean worktree.
- Foreman dry target **< 10%, ideally < 1%** — dry ticks must be true empty-board receipts, not
  barrier burns (measured 2026-11-15: 344/week were; clause 8 of the foreman skill now forbids it).
- Every closed row carries evidence (hashes, CI, test output); "done" is proven, not claimed.

## When to Use Each Skill

| Skill | Load when... | Skip when... | Status |
|-------|-------------|-------------|--------|
| `coding-hermes-foreman` | Every foreman tick | — (always loaded) | EXISTS |
| `coding-hermes-foreman-imposter` | The user wants this conversation to own a multi-step coding goal and coordinate implementation workers | A scheduled foreman already owns the task, the user only needs one bounded change, or no coordination is needed | EXISTS — optional direct-contact mode; implementation workers only |
| `coding-hermes-self-heal` | Start of every tick | — (always needed) | EXISTS |
| `coding-hermes-board` | After self-heal, need task selection | — (always needed) | EXISTS as `coding-hermes-boardctl` (JSONL board ops) |
| `coding-hermes-discovery` | Board is empty, need to find work | Board has actionable tasks | EXISTS |
| `coding-hermes-audit` | Discovery finds nothing, last-resort scan | Discovery found tasks | PLANNED — embedded in NEVER-DONE tasks.md entry |
| `coding-hermes-worker-model` | Choosing a model for a new task | Mechanical/foreman-direct tasks | EXISTS |
| `coding-hermes-worker` | Need to spawn independent work session | Task is foreman-direct (specs, docs, mechanical) | EXISTS |
| `coding-hermes-trailblazer` | A release, migration, rollout, or change crosses system boundaries; probe likely downstream reactions early | Routine isolated changes; general backlog discovery; difficult-question research | EXISTS — optional sidecar; does not replace QA/release gates |
| `coding-hermes-nasa-spec` | A system needs a design spec before code exists (Rumsfeld → facts → flows → modules → contracts → R-table) or a spec set must pass a structural gate before dispatch | The change is one bounded fix with no design surface | EXISTS — composes with `nasa-handbook` (the page), `rumsfeld-matrix` (quadrants), `coding-hermes-specs` (worker briefs), `coding-hermes-quorum` (review) |
| `coding-hermes-guard` | Before every commit | — (always needed) | PLANNED — use GitReins MCP `guard_run` directly |
| `coding-hermes-cron` | Running as a cron/scheduler job | Interactive session | EXISTS — **also serves as foreman workflow reference when foreman skill is absent** |
| `hilo-usage` | Need dependency impact analysis | Simple tasks, single-file changes | EXISTS |
| `gitreins` | Guard step triggers | Guard already green | EXISTS |
| `duckbrain` | Need historical context, decisions, pitfalls | Fresh project, no history | EXISTS (as `mcp__duckbrain__*` tools) |
| `never-done` | Foreman considers disabling self | — (perpetual guard) | EXISTS |

> **Foreman workflow without `coding-hermes-foreman`:** Load `coding-hermes-cron` + this map. The cron skill's `references/foreman-tick-workflow.md` documents the concrete steps: self-heal → board read → audit/dispatch → board update → commit. This is the canonical fallback until the foreman skill is built.

## Task Routing by Type

| Task type | Model needed | Skills to load |
|-----------|-------------|----------------|
| Go code (complex) | Your most capable Go model (>your-provider) / Your best reasoning model (>your-provider) | worker-model, worker |
| Go code (mechanical) | Your fast budget model (>your-provider) | worker-model, worker |
| Python/TypeScript | Your Python/TypeScript model (>your-provider) / Your best reasoning model (>your-provider) | worker-model, worker |
| Shell/CLI | Your fast budget model (>your-provider) | worker-model, worker |
| Docs/Specs | Your fast budget model (>your-provider) | foreman-direct |
| Dependencies | Your fast budget model (>your-provider) | foreman-direct |
| Benchmarks | Your fast budget model (>your-provider) | worker-model, worker |
| Architecture design | Your best reasoning model (>your-provider) / Your architecture model (>your-provider) | worker-model, worker |
| Multi-step release / cross-system change | Project-appropriate | coding-hermes-trailblazer + the relevant implementation, QA, and release skills |
| Direct-contact goal / worker wave | Project-appropriate | coding-hermes-foreman-imposter + this map; load worker and verification skills as needed |

## Skill Size Budget

Skills MUST stay under 15KB. If a skill grows beyond this, split it into focused sub-skills and reference them. Smaller skills = faster loading = less token waste = cheaper ticks.

## Skill Health — YAML Frontmatter Corruption (2026-07-31)

**A skill with corrupted frontmatter silently disappears** — `skill_view` returns
`"unsupported on this platform"`, which LOOKS like a platform/readiness issue but
is actually a YAML parse failure. The `coding-hermes-foreman` skill was dead for
weeks this way; the scheduler foreman's fleet audit found 525 SKILL.md files, one
(coding-hermes-config) missing frontmatter entirely.

**#1 corruption shape:** a section-header line like
`references/ — Supporting documentation for foreman operations` injected INSIDE
the frontmatter (between the `---` delimiters) without a `- ` list prefix. The
YAML parser reads it as a nested mapping key and dies.

**When a skill reports "unsupported on this platform":** suspect frontmatter
corruption BEFORE suspecting the `platforms:` field. Verify:

```bash
python3 -c "
import yaml
parts = open('SKILL.md').read().split('---', 2)
fm = yaml.safe_load(parts[1])
print('YAML OK:', fm.get('name'))
"
```

**Fleet-wide audit (all local skills):**
```bash
for f in ~/.hermes/skills/*/SKILL.md ~/.hermes/skills/*/*/SKILL.md; do
  python3 -c "import yaml; parts=open('$f').read().split('---',2); yaml.safe_load(parts[1])" 2>/dev/null \
    || echo "BROKEN: $f"
done
```

**Fix:** remove the non-YAML lines from inside the frontmatter (restore proper
`- ` list syntax for reference entries). Re-verify with `yaml.safe_load` after.

## Reference Files

- **[coding-hermes-foreman → references/worker-dispatch-pitfalls.md](references/worker-dispatch-pitfalls.md)** — Foreman dispatch rules: interrupt-killed workers (exit 130 → partial uncommitted tree → re-dispatch with an appended NOTE), sequential dispatch for shared-file tasks, board DuckDB `depends_on` is VARCHAR[] (pass a list), interrupted `process wait` ≠ dead worker, verify-then-dispatch cadence.
- **[coding-hermes-foreman → references/duckbrain-embedding-store.md](references/duckbrain-embedding-store.md)** — DuckBrain semantic search architecture (DB-001 resolved 2026-08-02): gitignored `.embeddings/` content-addressed cache, model-agnostic providers, cache-assisted rebuild via git hooks, `duckbrain embeddings` CLI, recall query path, and pitfalls (CLI flag collisions, space-form args, detached-hook cwd).
- **[coding-hermes-foreman → references/sibling-sync-verification-stewardship.md](https://github.com/totalwindupflightsystems/reports)** — Stewardship tick pattern when a SIBLING landed sync/infra code and restarted the daemon between ticks: verify (don't re-implement) — evidence chain = daemon log spool-replay → status API duckbrain block → `sync_spool` empty (table is `sync_spool`, NOT `duckbrain_spool`, no `status` column) → MCP `/fleet/` keys present. HTTP :3000 read-path DUCKDB_CONNECTION_LOST while daemon writes succeed = lock contention, not a regression. Re-verify stale watch-task premises (INFRA-003 style) against live daemon cmdline + packer runningSet guard. Proven: scheduler tick #187 (2026-08-01).
- **[references/blackout-slowdown.md](references/blackout-slowdown.md)** — Peak-pricing cost control: blackout windows with cooldown multipliers for DeepSeek peak hours (01-04, 06-10 UTC). Configure in fleet.toml `[[scheduler.blackout_windows]]`.
- **[references/scheduler-api-pitfalls.md](references/scheduler-api-pitfalls.md)** — Real bugs discovered across 150+ foreman ticks: cooldown silent-failure (camelCase vs snake_case), reversion patterns, autoSlowdown scanner bug. Read this before claiming any scheduler API fix worked.
- **[references/client-catalog-upload.md](references/client-catalog-upload.md)** — Pattern for receiving client vendor catalogs: quick Python HTTP upload server, cloudflared tunnel, permanent project storage (never /tmp), PDF text extraction with pdftotext fallback, real-world catalog challenges (image-heavy design catalogs, multi-language specs, large PDF handling).
- **[references/project-onboarding.md](references/project-onboarding.md)** — Greenfield project onboarding recipe: scaffold → DuckDB board init → GitReins install → scheduler registration at 900s fast cooldown → dual task stores (board + .gitreins) → worker-spawn smoke tests.
- **[scripts/upload-server.py](scripts/upload-server.py)** — Reusable single-file Python HTTP upload server with progress bar, multiple file support, dark-themed UI, and configurable port + upload directory.
