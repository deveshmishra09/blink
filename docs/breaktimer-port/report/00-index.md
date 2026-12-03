# ARCHITECTURE STUDY — BreakTimer 2.1.0

### *Reverse-Engineering a Background Break Enforcer for a 1:1 Android Port*

**A complete architectural study of the Electron desktop application `breaktimer-app`, written as the reference specification for its Flutter (Android-first) counterpart in `Projects/blink`.**

Scope: every file under `app/` (main process, renderer, preload, shared types), the build and packaging configuration, the test suite and the repository documentation, as present on 2026-12-03. No source file in `breaktimer-app` was changed to produce this study.

---

## Table of Contents

| Section | Title |
|---------|-------|
| — | Abstract |
| Chapter 1 | Introduction and Feature Inventory |
| Chapter 2 | System Architecture and Layer Boundaries |
| Chapter 3 | Background Execution Lifecycle and OS Integration |
| Chapter 4 | The Break Scheduler State Machine |
| Chapter 5 | Inter-Process Communication and Persistence |
| Chapter 6 | User Interface and Interaction Flows |
| Chapter 7 | Edge Cases, Quirks and Verified Defects |
| Chapter 8 | Testing, Build and Quality Gates |
| — | List of Abbreviations and List of Tables |

---

## Report Files

| File | Content |
|------|---------|
| `00-abstract.md` | Abstract (single page) |
| `01-introduction.md` | Chapter 1 — Introduction and Feature Inventory |
| `02-system-architecture.md` | Chapter 2 — System Architecture and Layer Boundaries |
| `03-background-lifecycle.md` | Chapter 3 — Background Execution Lifecycle and OS Integration |
| `04-timer-state-machine.md` | Chapter 4 — The Break Scheduler State Machine |
| `05-ipc-and-persistence.md` | Chapter 5 — Inter-Process Communication and Persistence |
| `06-ui-ux-flows.md` | Chapter 6 — User Interface and Interaction Flows |
| `07-edge-cases-and-quirks.md` | Chapter 7 — Edge Cases, Quirks and Verified Defects |
| `08-testing-and-quality.md` | Chapter 8 — Testing, Build and Quality Gates |
| `09-end-matter.md` | List of Abbreviations and List of Tables |

> **Supporting diagrams** (Mermaid `.mmd`) are in `/docs`:
> `diagram-system-architecture.mmd`, `diagram-main-process-layer.mmd`, `diagram-renderer-layer.mmd`,
> `diagram-boot-lifecycle.mmd`, `diagram-timer-state-machine.mmd`, `diagram-tick-decision-flow.mmd`,
> `diagram-popup-break-orchestration.mmd`, `diagram-ipc-data-flow.mmd`, `diagram-persistence-model.mmd`,
> `diagram-tray-menu.mmd`.
>
> **Android target diagrams** used by the PRD:
> `diagram-android-target-architecture.mmd`, `diagram-android-service-lifecycle.mmd`,
> `diagram-android-permission-flow.mmd`.

> **Migration PRD** is in `/docs/prd` (start at `prd/00-index.md`).

---

## Reading Order

1. Chapters 1 and 2 give the shape of the system.
2. Chapter 4 is the normative behaviour specification; the PRD's break engine (`prd/05-break-engine-spec.md`) is a port of it.
3. Chapter 7 lists what must **not** be copied blindly: defects and dead code found during the audit.
