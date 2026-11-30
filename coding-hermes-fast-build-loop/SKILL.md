---
name: coding-hermes-fast-build-loop
description: >-
  Use when a board or initiative must become working code fast: the CoS frames and
  reviews, a managed foreman loop rips rows end-to-end, and every landing is verified
  in the tree — not scheduler pacing.
version: 0.4.0
author: Bane + Hermes
platforms: [linux]
metadata:
  hermes:
    tags: [coding-hermes, foreman, build-loop, delivery, initiatives]
    related_skills:
      - coding-hermes-foreman
      - coding-hermes-cos
      - coding-hermes-worker
      - coding-hermes-hardening-loop
      - coding-hermes-writing
---

# 一気通貫 FAST-BUILD LOOP — The Rip

You are running the delivery mode that takes a small, dispatchable board to working
code in one sitting: a Chief of Staff (CoS) frames the initiative and reviews the
foreman's plan, a managed bash loop drives foreman ticks back-to-back, and every
claimed landing is verified in the tree. It replaces scheduler pacing for the
duration of the rip — one loop, one board prefix, one owner of the outcome.

## When to use, and when not

Use when the owner says rip it / build it end-to-end / get it done today: a board of
roughly ≤ 20 dispatchable rows with acceptance criteria already written, or a
project whose scheduler lane would pace the work slower than the work needs.

Do not use for ongoing fleet maintenance (that is the scheduler's cadence), for
adversarial hardening of an existing system (`coding-hermes-hardening-loop`
consumes defects; this consumes rows), or for a board whose rows lack acceptance
criteria — repair dispatchability first, then arm the loop.

## The three seats

| Seat | Owns | Never |
|---|---|---|
| CoS (`coding-hermes-cos`) | initiative goal + ACs, plan review (`PLAN:` → `RUN IT`), acceptance push | spawns workers; closes on a green flag |
| Foreman loop (this skill) | dispatch, landing verification, driver edits, lane swaps | trusts board status as evidence; idles on provider errors |
| Workers (`coding-hermes-worker`) | one row per dispatch: brief → diff → evidence | commits outside the row's scope |

## Doctrine

Clauses are citable; each names its violation signature.

1. **Rip, don't pace.** (Owner directive, Bane 2026-11-29, standing.) The loop drives
   back-to-back foreman ticks until the board is clear; scheduler cadence is bypassed
   for the duration. Violation: loop.log shows tick gaps aligned to lane cadence.
2. **The board is the state; the driver is the brain.** The loop re-reads DRIVER every
   iteration — live edits apply from the next tick, no restart. A driver MUST define:
   board path + row selector (match prefix, or an explicit row list via
   `scripts/build-loop-rows.sh` when the rip's rows share no id prefix),
   dispatch model/provider, the landing definition
   (clause 3), worker-brief rules, and the stop rule (zero open rows = exit cleanly).
3. **Landings, not claims.** Every report names commits, judge verdicts, and test runs
   verified IN THE TREE. Board status and worker "done" are inputs, never evidence.
   Violation: any reported landing without a resolvable hash or run dir.
4. **Reject zero-diff; swap dead lanes.** A worker producing no diff is rejected and
   re-dispatched with named findings (≤ 5). A provider refusal/429 is a lane fault:
   swap model/lane in the driver and keep ticking. Idling is the failure mode.
5. **One loop, one prefix.** Two loops matching the same board prefix double-dispatch
   (the sibling-tick collision class). Before arming: sweep for a live `build-loop`
   on the same board and a live scheduler lane on the same workdir; own it or stand down.
   Identify a running loop's REAL selector from its environment, not its name:
   `pgrep -af build-loop`, then `tr '\0' '\n' < /proc/<pid>/environ | grep -E '^(BOARD|MATCH|DRIVER)='`
   — argv alone hides env-passed scope and can fake a collision or miss a real one.
6. **Bounded assault.** MAX_ITERS (default 14) bounds a runaway or stuck board. On a
   guard trip, diagnose from LOG, fix the DRIVER, re-arm the SAME command — the board
   carries all state forward; nothing is lost between loops.
7. **CoS gate at both ends.** Before the first tick, the foreman posts `PLAN:` on the
   initiative card and the CoS answers `RUN IT` (or `request-changes`). After the last,
   acceptance closes only when every AC has its artifact — implementation done is not
   accepted (CoS Pass 3b / Pass 4).
8. **Lanes are owner-granted; the loop is provider-agnostic.** Lane selection is
   per-rip configuration, never a baked-in provider: `LANES='model@provider,...'`
   rotates lanes (swap after FAILS_BEFORE_SWAP consecutive failed ticks),
   `MODEL`/`PROVIDER` pins one lane, and no lane config runs the Hermes default
   chain. Pick lanes from the owner's grant list — any provider the owner granted,
   including direct CLI providers (`hermes chat -q ... --provider <p>` bypasses the
   gateway concurrent ceiling); never self-grant a lane because it is fast.
9. **What the rip pauses, the rip restores.** (Owner directive, Bane 2026-11-30,
   standing.) A scheduler lane paused at Arm is re-enabled when the rip ends —
   BOARD CLEAR, MAX_ITERS guard, abort, or an early error exit — by the loop's
   EXIT trap, never by memory. Arm records the pause in `PAUSE_MARKER` (default:
   `build-loop-paused-lanes.json` next to the DRIVER) with the lane's PRIOR state;
   only lanes the rip itself paused are re-enabled, and a lane already disabled
   before the rip stays disabled. Close is not done until the LOG shows
   `lane restore complete` with read-back `enabled=true`, or the restore failure
   and marker path are reported. Violation: an end banner with an unrestored
   marker and no restore line.

## Procedure

1. **Frame.** CoS writes the initiative (goal + ACs); foreman writes the DRIVER
   (start from `templates/driver.md`) and confirms rows are dispatchable.
   Done when: `PLAN:` answered `RUN IT` on the initiative card.
2. **Arm.** Pre-arm actions, in order:   (a) sweep for a live loop + live scheduler lane
   on the same workdir/prefix (clause 5) — pause the scheduler lane BEFORE pushing
   any newly filed rows: a pending dispatchable row fires a tasks-admission foreman
   lane within its elapsed cooldown (observed: minutes), so pause-after-push leaves
   a window for a duplicate claim. Mechanics: `python3 <skill_dir>/scripts/scheduler-lane.py
   pause <snake_case_project> "$PAUSE_MARKER"` — the helper GETs the project, flips
   `enabled` to false, PUTs the full object back to `/api/v1/projects/<snake_case_name>`
   with `X-Operator-Token` from `SCHEDULER_OPERATOR_TOKEN` (env, else the daemon's
   `/proc/<pid>/environ`), reads back `enabled:false`, and records the lane's PRIOR
   state in the marker (already-disabled lanes are recorded but never re-enabled,
   clause 9). PATCH is refused 405. An in-flight tick row with no state.db session
   row and no process whose cwd is the worktree never spawned — do not kill a phantom.
   The loop's EXIT trap re-enables the lane at rip close (clause 9); (b) record
   `PLAN:` (scope, lanes, the pause) on the initiative card together with the owner's
   `RUN IT`; (c) write the DRIVER into the project workdir (not scratch) and
   commit+push it together with any board rows the rip files — the loop must open
   against a clean tree, and a dirty canonical checkout blocks the foreman's first
   tick. Then run detached:
   `DRIVER=<driver.md> BOARD=<tasks.jsonl> MATCH='<prefix>' LOG=<loop.log> [LANES='<model>@<provider>,...'] bash <skill_dir>/scripts/build-loop.sh`
   (rows sharing no prefix: `ROWS='<ID1,ID2>' bash <skill_dir>/scripts/build-loop-rows.sh`)
   — lane selection is provider-agnostic (clause 8): a `LANES` rotation, a single
   `MODEL`/`PROVIDER` pin, or nothing for the Hermes default chain. Run in
   background with persist_on_release + heartbeat (15 min). Done when: the LOG's
   first line is the start banner and the first tick's `open=N` line follows AND a
   live tick process exists under the loop pid (`ps --ppid <loop_pid>`).
3. **Steer.** Edit DRIVER live for course changes; every heartbeat must name landings
   (clause 3). A heartbeat with no landing and no `open=N` change is a stall: read
   LOG, swap lane per clause 4, re-arm if the guard tripped (clause 6).
4. **Close the rip.** The loop exits on `BOARD CLEAR` or the MAX_ITERS guard; its
   EXIT trap re-enables every lane the rip paused (clause 9). Done when: LOG carries
   `BOARD CLEAR`, the tree carries the commits, AND LOG shows `lane restore complete`
   (or no marker exists = the rip never paused anything). If restore failed or the
   loop was killed: run `python3 <skill_dir>/scripts/scheduler-lane.py restore
   "$PAUSE_MARKER"` and read back `enabled:true` before reporting done — a rip that
   ends with a lane still paused is not done.
5. **Accept.** CoS pushes acceptance: every AC → artifact (hashes, run dirs, CI).
   Done when: acceptance is recorded on the card with evidence links, initiative archived.

## Pitfalls

- **Survey the entire open MATCH/ROWS set before writing the rip scope.** A prefix
  selects every open row under it, not just the ids in your brief; enumerate the ids,
  their priorities, and their acceptance criteria first, then write the dispatch order.
  If the intended rows do not share an exclusive prefix, use `build-loop-rows.sh`
  rather than silently expanding the rip or increasing its iteration count.
- **Inspect operator-API response shapes before verifying a mutation.** A project GET
  may wrap its fields (for example under `project`); a missing top-level `enabled` is
  a shape mismatch in the verifier, not proof the PUT failed. Read the returned object
  and confirm the intended nested field before retrying a state-changing write.
- **A `kill -9` loop cannot run its EXIT trap.** The pause marker survives in the
  project workdir: any later session finishes the close with `scheduler-lane.py
  restore <marker>` — fully restored markers are a no-op, so re-running is always
  safe. Never delete an unrestored marker; it is the only record of what to re-enable.
- **Board claim ≠ landing.** memory-fabric ticks 47–49 (2026-11-29) logged MFP-008
  directive fires as progress lines; the landing was the battery 8/8 re-proof at
  f2114f6. Grep the tree, not the tick text.
- **Scratch decay mid-rip.** Scratch copies are pruned after 24h idle. Keep DRIVER and
  BOARD in the project workdir; only the LOG may live in scratch.
- **Silent seat drift.** A provider hiccup can serve a fallback model under the
  requested name. Verify the seat from state.db session_model_usage, never from
  reply text, before crediting a landing to a lane.
- **`pgrep 'hermes chat'` proves nothing.** The CLI launches as a bare `python3 -c`
  interpreter whose argv shows only the prompt text, so grepping process names for
  'chat' finds nothing while a tick is running. Verify tick liveness by the loop
  pid's children (`ps --ppid <loop_pid>`) or a process whose cwd is the workdir.
- **Quiet ≠ progressing.** The heartbeat only reports landings, so a dry loop looks
  silent. Watch the `open=N` trend in LOG at every heartbeat.
- **Unlimited ≠ infinite.** Owner-granted lanes still carry concurrent caps; keep a
  rotation list — `LANES` for the foreman tick's own lane, the DRIVER's rotation
  law (clause 4) for worker lanes — instead of a single lane.
- **An owner directive naming this skill and its projects IS the `RUN IT`.** Record the
  PLAN anyway — on the initiative card when its interface is known; otherwise in the
  DRIVER file plus the scheduler pause marker, with the card skip disclosed in the arm
  report. Do not burn the rip's first hour hunting card tooling: recorded-plan + disclosure
  beats unrecorded stalling, and card backfill can happen while the loop ticks.
- **First-tick `session.create` races are not lane deaths.** Early iterations can fail
  with "Gateway did not answer session.create" while the lane itself is healthy —
  gateway startup contention, not the provider. Discriminator before swapping: run one
  tiny probe (`hermes chat -q 'reply with OK' -m <model> --provider <lane>` from /tmp,
  a few minutes' timeout); if the probe answers, let the loop ride — the races clear
  within a few iterations and swapping discards a working lane. Swap lanes only when
  the probe also fails.

## Provenance

- Proven end-to-end on memory-fabric, 2026-11-29: 18 MFP rows on the board, 15
  complete the same day, 80 commits in the plugin repo, acceptance battery 8/8 PASS
  (gitreins run 7dd75952), suite 411 + ruff clean re-proven at f2114f6 (board commits
  6a18310, 3a925a6, 60170d6).
- Extracted from the memory-fabric project skill ("Managed foreman loop" section,
  which persists the original loop script) into this portable skill, 2026-11-30.

## Changelog

- 0.4.0 (2026-11-30): pause/restore contract (owner directive: if it pauses a lane
  it unpauses the lane when done). New `scripts/scheduler-lane.py`
  (pause/restore/status + marker with prior-state tracking); both loop scripts
  restore paused lanes via an EXIT trap on every exit path; clause 9, Close-step
  restore verification, kill -9 recovery pitfall.
- 0.2.0 (2026-11-30): arming order (pause lane before pushing filed rows),
  scheduler-API disable mechanics, clean-tree preflight, tick-liveness via loop-pid
  children, `scripts/build-loop-rows.sh` for rips whose rows share no prefix.
- 0.3.0 (2026-11-30): provider-agnostic lane selection in both loop scripts —
  `LANES='model@provider,...'` rotation (auto-swap after FAILS_BEFORE_SWAP,
  default 2, consecutive failed ticks), `MODEL`/`PROVIDER` single pin, or
  unpinned = Hermes default chain; hardcoded morph defaults removed; clause 8
  rewritten provider-agnostic.
- 0.1.0 (2026-11-30): initial. Loop script in `scripts/build-loop.sh`, driver
  skeleton in `templates/driver.md`.
