---
name: coding-hermes-autoshuffle
description: >-
  Use when goals drive release-to-code Kanban hardening.
version: 1.0.0
author: coding-hermes
license: MIT
metadata:
  hermes:
    tags: [coding-hermes, kanban, goals, hardening, releases]
    related_skills: [coding-hermes-config, coding-hermes-hardening-loop, coding-hermes-foreman, hermes-kanban-goals]
---

# Autoshuffle: goal-driven release hardening

Autoshuffle is an operating procedure, not a new scheduler or a guarantee of autonomous execution. Combine the standing goal's continuation with Coding Hermes hardening, foreman, worker, QA and release practices. Maintain an evidence-backed, dependency-aware Kanban graph from the intended release down to implementation; continuously turn verified gaps into work, execute, verify and reconcile. Do not replace an existing working board, goal or project process merely to adopt this skill.

## When to Use

Use when an owner wants a standing goal to manage and harden a project through a hierarchy of release, feature, story and implementation cards.

## Boundaries and prerequisites

1. Load `coding-hermes-config`, `coding-hermes-hardening-loop`, `hermes-kanban-goals`, and relevant foreman, worker, QA and release skills. Follow their current procedures; inspect installed CLI help and authoritative Hermes documentation if semantics differ.
2. Resolve the user's objective, project identities, repositories, board, active goal, cards, claims, worktrees and ownership from the current thread and authoritative stores. Read relevant project memory and fresh source evidence. Do not infer a project or create a parallel board if the correct one is uncertain. Preserve accepted decisions and release stages.
3. Establish permitted scope, environments, budget and stop conditions. A goal is not blanket authorization to publish, push, release, restart a shared gateway, change scheduler or fleet capacity, touch another profile, or perform destructive operations. Obtain explicit authorization for each shared/public action. If blocked, continue safe independent work and report the exact gate.
4. A session `/goal` does not create or manage cards by itself. Goal mode applies to the individual card worker, not its children. Confirm the actual goal, worker session, dispatcher and continuation independently; do not reset, replace or resume an active goal without authorization. A skill is not a daemon and does not promise liveness.

## Four levels, one evidence chain

- **Release / checkpoint (dogfood):** POC, MVP, alpha, beta, numbered release or feature release. Define the user-visible shippability outcome, target environment, verification, exclusions and separate publication approval. The release waits on necessary features and independent release checks.
- **Feature / fix (PM or chief of staff):** Describe the capability or correction for that release, acceptance and non-goals. Link relevant user stories and release prerequisites.
- **User story (QA and foreman):** Specify actor, action, outcome, positive and negative proof and test environment. Stories wait for implementation and supporting proof; they are not merely labels.
- **Functionality / implementation (worker and foreman):** Give each independently executable task its owner/repo, scope, current evidence, testable acceptance criteria, dependencies and expected artifacts. Nest additional implementation cards as needed. Isolate risky changes in separate worktrees; avoid simultaneous ownership.

Most cards should use goal mode, including roll-ups, with an explicit finite per-card turn budget sized to the job; a short deterministic task may be one-shot. Do not hardcode models, profiles, budgets or capacity: resolve suitable available roles, descriptions, skills, access and actual runtime. Routing labels are not proof of a served seat. If goal-mode creation or conversion is unsupported, do not pretend a prompt or comment enables it. Preserve existing cards and report the gap or safely prepare a successor.

Each card includes its level, purpose and scope, measurable acceptance and negative checks, repository/environment, evidence, dependencies, owner or role, approval boundary and handoff. Link existing implementation-board rows instead of duplicating work. Every roll-up requires proof at its own altitude; an implementation test alone cannot establish release readiness.

## Decomposition and dependencies

- Auto-decompose the requested outcome where supported and useful; reconcile with existing cards and source before creating anything. Never assume generated cards have safe bodies, workspaces, assignees, goal settings or dependencies. Inspect and correct before release. If safe generation or reconciliation cannot be established, use bounded, verified manual decomposition; do not claim automation worked.
- Dependency links express **completion order**, not visual containment: a prerequisite points to the thing waiting for it. The normal chain is implementation -> story -> feature -> release. Link additional real prerequisites wherever needed. Read back every edge, verify acyclicity and confirm a legitimate root can run. Do not make the release a prerequisite of its own work.
- Create and verify the graph, workspace, assignee and mode before assignment or dispatch; an assigned ready card may start immediately. Use a verified non-runnable fence while preparing. Check board defaults and dispatcher behavior: an empty assignee alone may not fence. Reconcile unknown outcomes rather than blindly retrying. Idempotency keys alone do not prove concurrent exactly-once creation.
- When a dependency fails, verify the failure and create or link the missing task at the correct level. Preserve the blocked card, evidence, graph and ownership; do not repeatedly dispatch unchanged work against the same blocker. If running work has an obsolete contract, fence unsafe activity and obtain worker acknowledgment of corrections.

## Repeat the shuffle

1. **Observe:** Read goal status, exact board cards and edges, claims/runs, repository state, release requirements and proof. Distinguish historical evidence from live state; running status alone is not activity.
2. **Decide:** Identify the highest-value missing capability or bottleneck and independently executable work. Check capacity and scope. Do not count a blocked item as runnable, or an external dependency as solved by a comment.
3. **Shape:** Reconcile existing work; decompose and link missing release, feature, story and functionality cards. Include release preparation, QA, documentation and operations as needed. Preflight workspace and profile; inspect the graph before dispatch.
4. **Execute and watch:** Use the configured dispatcher and Coding Hermes workflow; one owner per task, bounded waves, no duplicate dispatcher. Verify the actual worker, workspace, run events and activity. Track continuation and budget rather than assuming a flag creates durable progress.
5. **Verify independently:** Check actual artifacts, tests with meaningful negative controls, deployed behavior where in scope, and evidence for every criterion. A worker report, green suite, merged commit or goal judge verdict is not live-system proof. If judgment is unavailable or fails, preserve uncertainty and require independent proof; never treat fail-open completion as approval.
6. **Reconcile:** Attach durable evidence and record outcomes, exact revisions and remaining blockers on owning cards; the authorized coordinator performs and reads back transitions. If verification fails, keep work open and create linked follow-up work. Evaluate each roll-up against its own criteria, not child counts alone.
7. **Continue or stop honestly:** Rescan for gaps after each wave until the bounded goal's acceptance criteria are met, a budget/authorization gate is reached, or the goal is explicitly paused. A release card can finish while ongoing maintenance remains separate. Report what works, what is verified, blockers and the next safe action. Never invent a wakeup, completion or deployment.

## Acceptance exercise

Before claiming this workflow operates on an installation, use a disposable or explicitly authorized board and the installed CLI/API: create a fenced four-level graph with a deliberately failing implementation criterion; read back every card, goal setting, role, workspace and edge from the authoritative store. Prove the failure prevents release acceptance, add and link a corrective task at the right level, then verify the actual correction and resulting transitions. Independently observe a real goal continuation and worker run if claiming either. Distinguish a simulation or documentation review from this live exercise; do not modify a production board merely to test the skill.
