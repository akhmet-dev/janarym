---
title: "unified-monorepo-restructure Implementation Plan"
design_ref: "docs/gem-swarm/plans/2026-04-21-unified-monorepo-restructure-design.md"
created: "2026-04-21T00:00:00Z"
status: "approved"
total_phases: 5
estimated_files: 10
task_complexity: "complex"
---

# Unified Monorepo Restructure Implementation Plan

## Plan Overview

- **Total phases**: 5
- **Agents involved**: `devops_engineer`, `backend_specialist`, `mobile_developer`, `documentation_writer`
- **Estimated effort**: Structural root directory migration followed by parallel reconfiguration of Xcode paths, Firebase deployment manifests, orchestration scripts, and domain-specific documentation.

## Dependency Graph

```text
[Phase 1] Structural Moves (Foundation)
   ├───> [Phase 2] Firebase Config Migration
   ├───> [Phase 3] Xcode Path Updates
   ├───> [Phase 4] Orchestration Scripts
   └───> [Phase 5] Documentation Generation
```

## Execution Strategy

| Stage | Phases | Execution | Agent Count | Notes |
|-------|--------|-----------|-------------|-------|
| 1     | Phase 1 | Sequential | 1 | Foundation move commands |
| 2     | Phases 2-5 | Parallel | 4 | Concurrent domain configuration updates |

## Phase 1: Structural Moves

### Objective
Execute the physical directory restructuring to establish the new domain roots.

### Agent: `devops_engineer`
### Parallel: No

### Files to Modify
- `Janarym/` -> `mobile/`
- `firmware/JanarymCam/` -> `firmware/`
- `functions/`, `workers/` -> `backend/functions/`, `backend/workers/`

### Implementation Details
Create the `/mobile`, `/firmware`, and `/backend` directories. Move the existing code into these domain roots.

### Validation
- Confirm the new directory structure exists and contents were successfully moved.

### Dependencies
- Blocked by: None
- Blocks: [2, 3, 4, 5]

---

## Phase 2: Firebase Config Migration

### Objective
Isolate deployment configs into the backend domain.

### Agent: `backend_specialist`
### Parallel: Yes

### Files to Modify
- `firebase.json` -> `backend/firebase.json`
- `.firebaserc` -> `backend/.firebaserc`

### Implementation Details
Move the root Firebase configurations into `/backend`. Ensure internal relative paths in `firebase.json` are accurate (e.g., pointing to `functions/` instead of `./functions`).

### Validation
- Verify `backend/firebase.json` exists.

### Dependencies
- Blocked by: [1]
- Blocks: None

---

## Phase 3: Xcode Path Updates

### Objective
Fix broken paths caused by the `Janarym/` to `mobile/` move.

### Agent: `mobile_developer`
### Parallel: Yes

### Files to Modify
- `generate_xcodeproj.py`
- `mobile/App/JanarymApp.swift` (if needed)

### Implementation Details
Update `generate_xcodeproj.py` to point to `/mobile` instead of `Janarym/`.

### Validation
- Run `python generate_xcodeproj.py` (if possible) or visually verify path changes.

### Dependencies
- Blocked by: [1]
- Blocks: None

---

## Phase 4: Orchestration Scripts

### Objective
Consolidate cross-platform build/deploy commands into Python orchestrators.

### Agent: `devops_engineer`
### Parallel: Yes

### Files to Create
- `.agent/scripts/env_check.py`
- `.agent/scripts/deploy.py`

### Files to Modify
- `.agent/scripts/checklist.py`

### Implementation Details
Create `env_check.py` to verify dependencies. Update `checklist.py` and create `deploy.py` to CD into specific domains before invoking native tools.

### Validation
- Run `python .agent/scripts/env_check.py` to ensure successful parsing.

### Dependencies
- Blocked by: [1]
- Blocks: None

---

## Phase 5: Documentation Generation

### Objective
Create domain-specific guidelines for human and AI agents.

### Agent: `documentation_writer`
### Parallel: Yes

### Files to Create
- `mobile/CODEBASE.md`
- `firmware/CODEBASE.md`
- `backend/CODEBASE.md`

### Files to Modify
- `README.md`

### Implementation Details
Write localized guidelines for each domain. Update root `README.md` to act as an index pointing to the domains.

### Validation
- Verify markdown files exist.

### Dependencies
- Blocked by: [1]
- Blocks: None

---

## File Inventory

| # | File | Phase | Purpose |
|---|------|-------|---------|
| 1 | `Janarym/` | 1 | Structural move |
| 2 | `firmware/JanarymCam/` | 1 | Structural move |
| 3 | `functions/`, `workers/` | 1 | Structural move |
| 4 | `firebase.json` | 2 | Config move |
| 5 | `.firebaserc` | 2 | Config move |
| 6 | `generate_xcodeproj.py` | 3 | Fix paths |
| 7 | `.agent/scripts/env_check.py` | 4 | Dependency verification |
| 8 | `.agent/scripts/deploy.py` | 4 | Deployment orchestrator |
| 9 | `.agent/scripts/checklist.py` | 4 | Update orchestration paths |
| 10 | `*/CODEBASE.md`, `README.md` | 5 | Documentation |

## Risk Classification

| Phase | Risk | Rationale |
|-------|------|-----------|
| 1 | LOW | Purely structural; easily reversible via git. |
| 2 | LOW | Standard config moves. |
| 3 | HIGH | Xcode paths are notoriously brittle and require precise regex updates. |
| 4 | MEDIUM | Python scripts can fail if underlying toolchains are missing locally. |
| 5 | LOW | Markdown documentation only. |

## Execution Profile

```
Execution Profile:
- Total phases: 5
- Parallelizable phases: 4 (in 1 batch)
- Sequential-only phases: 1
- Estimated parallel wall time: Low
- Estimated sequential wall time: Medium

Note: Native parallel execution currently runs agents in autonomous mode.
All tool calls are auto-approved without user confirmation.
```