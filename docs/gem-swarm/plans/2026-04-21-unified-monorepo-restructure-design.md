---
title: "unified-monorepo-restructure"
created: "2026-04-21T00:00:00Z"
status: "approved"
authors: ["TechLead", "User"]
type: "design"
design_depth: "deep"
task_complexity: "complex"
---

# Unified Monorepo Restructure Design Document

## Problem Statement

The Janarym AI 3 project has grown into a multi-platform ecosystem containing an iOS application (`Janarym/`), ESP32 camera firmware (`firmware/JanarymCam/`), Firebase cloud functions (`functions/`), Cloudflare workers (`workers/`), and an intricate `.agent` orchestration directory. Despite this breadth, the repository lacks a standardized top-level structure, making it difficult for both the 3+ human development team and automated AI agents to seamlessly onboard, discover context, and execute tasks autonomously. Currently, files like `firebase.json` clutter the root, while the primary iOS application code sits in a generically named folder that doesn't immediately communicate its domain. Furthermore, cross-platform build coordination relies on scattered tools rather than a unified orchestration layer.

To solve this, the repository must be restructured into a highly intuitive, domain-driven monorepo. This restructuring will establish clear domain boundaries (`/mobile`, `/firmware`, `/backend`), push domain-specific configurations down into their respective directories, and unify cross-project operations through centralized Python scripts in `.agent/scripts`. Ultimately, this structural overhaul is required to transform the repository into a state where both human developers and Maestro subagents can easily comprehend the codebase, locate relevant instructions via domain-specific `CODEBASE.md` files, and safely execute builds or deployments without breaking inter-domain dependencies.

## Requirements

### Functional Requirements

1. **REQ-1 (Domain Reorganization)**: Relocate `Janarym/` to `mobile/`, `firmware/JanarymCam/` to `firmware/`, and `functions/` + `workers/` to `backend/`.
2. **REQ-2 (Script Consolidation)**: Expand `.agent/scripts` (e.g. `checklist.py`, `deploy.py`, `env_check.py`) to manage builds and deployments natively across the three domains.
3. **REQ-3 (Configuration Confinement)**: Push deployment and service configs (`firebase.json`, `.firebaserc`, `.eslintrc.js`) down into `backend/`.
4. **REQ-4 (Documentation Hierarchy)**: Generate domain-specific `CODEBASE.md` guides inside `/mobile`, `/firmware`, and `/backend`.

### Non-Functional Requirements

1. **REQ-5 (Agent Comprehension)**: The layout and naming must allow Maestro subagents to instantly deduce boundaries without human input.
2. **REQ-6 (Developer Experience)**: 3+ developers must be able to execute unified build/deploy commands locally without a cluttered root directory.

### Constraints

- **CON-1 (iOS Exclusivity)**: The `mobile/` directory will focus purely on Xcode/SwiftUI configurations; no Android scaffolding is required.
- **CON-2 (Minimalism)**: Heavy build orchestrators (Bazel, Nx) are prohibited.
- **CON-3 (Legacy Rules)**: `.agent/rules/GEMINI.md` must remain the absolute global rulebook for AI subagents.

## Approach

### Selected Approach

**Unified Domain Monorepo**
We will restructure the repository using a domain-driven layout (`/mobile`, `/firmware`, `/backend`) while relying on lightweight Python scripts (`.agent/scripts`) for orchestration.

**Key Decisions:**
- **Domain Root Restructuring**: We will rename `Janarym/` to `mobile/` and merge `functions/` and `workers/` into `backend/`. `Traces To: REQ-1` — *[Chosen because flat, domain-oriented naming is the most intuitive structure for both agents and a growing human team.]* *(considered: Standard Monorepo (`apps/ios`) — rejected because it adds unnecessary nesting; Facade (no moves) — rejected because it leaves the root directory cluttered and confusing).*
- **Configuration Isolation**: Firebase configs (`firebase.json`, `.firebaserc`) will be moved into `/backend/`. `Traces To: REQ-3` — *[Chosen to ensure deployment tools operate within their bounded context without polluting the root workspace.]*
- **Python-Driven Orchestration**: We will utilize the existing `.agent/scripts` (e.g., `checklist.py`, `deploy.py`) as the exclusive interface for builds and deployments. `Traces To: REQ-2, REQ-6, CON-2` — *[Chosen to avoid the steep learning curve of heavy tools like Bazel while standardizing commands for all 3 developers.]* *(considered: Polyglot Workspace (Bazel) — rejected because it is disproportionate to the team size and violates CON-2).*
- **Context Localization**: Each domain will receive a localized `CODEBASE.md`. `Traces To: REQ-4, REQ-5` — *[Chosen to provide agents with hyper-focused instructions specific to their assigned domain without rewriting the global `GEMINI.md` rules.]*

### Alternatives Considered

#### Agent-First Facade (Pragmatic Stopgap)
- **Description**: Leave folders as-is (`Janarym/`, `functions/`). Create heavy root documentation (`CODEBASE.md`) to guide agents virtually without moving code.
- **Pros**: Zero risk of breaking Xcode or firmware builds.
- **Cons**: Messy root folder. Humans still face cognitive load.
- **Rejected Because**: Does not solve the core issue for human developers and leaves root cluttered.

#### Polyglot Workspace (Over-investment)
- **Description**: Introduce Bazel or Nx to strictly manage Swift, C++, and JS dependencies in a true monorepo toolchain.
- **Pros**: Flawless caching and dependency tracking.
- **Cons**: Massive learning curve. Disproportionate for 3 devs.
- **Rejected Because**: Violates CON-2 constraint against heavy build orchestrators.

### Decision Matrix

| Criterion | Weight | Domain Monorepo | Agent-First Facade | Polyglot Workspace |
|-----------|--------|-----------------|--------------------|--------------------|
| **Ease of Onboarding** | 40% | **5**: Very clear | **3**: Messy root | **2**: Steep curve |
| **Build Stability** | 20% | **3**: Needs fixes | **5**: Untouched | **4**: Rigid |
| **Agent Autonomy** | 30% | **5**: Isolated | **3**: Confusing | **3**: Too complex |
| **Deploy Simplicity**| 10% | **4**: Scripts | **3**: Manual | **2**: Tool-heavy |
| **Weighted Total** | | **4.50** | **3.40** | **2.60** |

## Architecture

### Component Diagram

```
/
├── mobile/            # iOS SwiftUI App (Traces To: REQ-1)
├── firmware/          # ESP32 C++ Code (Traces To: REQ-1)
├── backend/           # Firebase/Workers (Traces To: REQ-1, REQ-3)
├── .agent/
│   ├── rules/         # GEMINI.md (Traces To: CON-3)
│   └── scripts/       # env_check.py, deploy.py (Traces To: REQ-2, REQ-6)
└── docs/              # Root routing docs
```

### Data Flow

- Developer/Agent executes `python .agent/scripts/deploy.py` -> Script triggers `env_check.py` to verify dependencies -> Script routes to domain-specific build tool (e.g., `xcodebuild` in `/mobile`, `firebase deploy` in `/backend`).

### Key Interfaces

```python
# .agent/scripts/env_check.py
def verify_dependencies(domain: str) -> bool:
    # Verifies Xcode for mobile, PlatformIO for firmware, Firebase CLI for backend
```

## Agent Team

| Phase | Agent(s) | Parallel | Deliverables |
|-------|----------|----------|--------------|
| 1 | `project_planner` | No | Structural move commands mapped |
| 2 | `backend_specialist` | Yes | Firebase configs moved to `/backend` |
| 2 | `mobile_developer` | Yes | Xcode paths fixed in `/mobile` |
| 3 | `devops_engineer` | No | Scripts updated in `.agent/scripts` |
| 4 | `documentation_writer` | No | Domain `CODEBASE.md` files generated |

## Risk Assessment

| Risk | Severity | Likelihood | Mitigation |
|------|----------|------------|------------|
| Xcode Path Corruption | HIGH | HIGH | `mobile_developer` to perform targeted search/replace on `.pbxproj` and `generate_xcodeproj.py` before building. (Traces To: REQ-1) |
| Firebase Deploy Failures | MEDIUM | MEDIUM | `devops_engineer` to update `deploy.py` to `cd backend` before invoking `firebase deploy`. (Traces To: REQ-3) |
| Unintended Firmware Deps | LOW | LOW | `project_planner` to verify `include/` paths during the move. (Traces To: REQ-1) |

## Success Criteria

1. **Clean Root Hierarchy**: The root directory contains only `/mobile`, `/firmware`, `/backend`, `/.agent`, `/docs`, and essential root files. No domain-specific config files exist at the root. (Traces To: REQ-1, REQ-3)
2. **Context Delivery**: A domain-specific `CODEBASE.md` exists within `/mobile`, `/firmware`, and `/backend`. (Traces To: REQ-4)
3. **Unified Script Execution**: Running `python .agent/scripts/env_check.py` successfully verifies dependencies. (Traces To: REQ-2, REQ-6)
4. **Successful Build Verification**: Following restructuring, running a full build command successfully triggers the iOS build, firmware compilation, and Firebase checks without failing. (Traces To: CON-1)