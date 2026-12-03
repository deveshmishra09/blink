# PRODUCT REQUIREMENTS DOCUMENT — BreakTimer for Android (Flutter)

### *A 1:1 Port of BreakTimer 2.1.0 into `Projects/blink`*

| Field | Value |
|-------|-------|
| Document | PRD, Flutter (Android-first) migration of `breaktimer-app` |
| Version | 1.0.0 |
| Date | 2026-12-03 |
| Source of truth for behaviour | `breaktimer-app` 2.1.0 and the study in `/docs/report` |
| Target repository | `Projects/blink` (GitHub `deveshmishra09/blink`) |
| Application id | `com.devzshx.blink` |
| Licence | GPL-3.0-or-later, as a derivative work of BreakTimer (user decision, 2026-12-03) |
| Release target | Production build ready for Google Play |
| Target branch | `feat/breaktimer-android-v1`, created from `main` (implementation phase only; this document changes nothing in `blink`) |
| Status | Ready for implementation planning |

---

## Table of Contents

| Chapter | Title | File |
|---------|-------|------|
| 1 | Overview, Goals and Ground Rules | `01-overview-and-goals.md` |
| 2 | Platform Mapping: Electron to Android | `02-platform-mapping.md` |
| 3 | Target Architecture | `03-target-architecture.md` |
| 4 | Background Execution, Boot and Idle Detection | `04-background-execution.md` |
| 5 | Break Engine Specification | `05-break-engine-spec.md` |
| 6 | User Interface Specification | `06-ui-spec.md` |
| 7 | Permissions and Android Version Matrix | `07-permissions-and-os-versions.md` |
| 8 | Phased Engineering Milestones | `08-milestones.md` |
| 9 | Parity Verification Checklist | `09-parity-checklist.md` |
| 10 | Risks, Decisions and Open Questions | `10-risks-and-open-questions.md` |
| 11 | Project Tracking on GitHub | `11-project-tracking.md` |

> **Diagrams** (in `/docs`): `diagram-android-target-architecture.mmd`, `diagram-android-service-lifecycle.mmd`, `diagram-android-permission-flow.mmd`; the desktop behaviour being ported is drawn in `diagram-timer-state-machine.mmd`, `diagram-tick-decision-flow.mmd` and `diagram-popup-break-orchestration.mmd`.

> **Cross-references** of the form "Study 4.4" point to `/docs/report/04-timer-state-machine.md`, section 4.4. Defect and edge-case IDs (E1 to E30, D1 to D6, X1 to X10) are defined in Study Chapter 7.

---

## How to Read this PRD

- Chapters 2 and 5 are the contract: every desktop primitive has a row in Chapter 2, and every scheduler rule has a requirement in Chapter 5.
- Requirements are numbered `FR-<area>-<n>` (functional) and `NFR-<n>` (non-functional). "Must" is mandatory for parity; "should" is recommended; "may" is optional.
- Chapter 9 is the acceptance gate: the port is done when every row passes.
