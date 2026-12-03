# END MATTER

## List of Abbreviations

| S.No | Term | Expanded Form |
|------|------|---------------|
| 1 | API | Application Programming Interface (also Android API level) |
| 2 | ASAR | Atom Shell Archive (Electron application archive) |
| 3 | BAL | Background Activity Launch (Android restriction) |
| 4 | CI | Continuous Integration |
| 5 | DND | Do Not Disturb |
| 6 | FGS | Foreground Service (Android) |
| 7 | GPL | GNU General Public License |
| 8 | HTML | HyperText Markup Language |
| 9 | IPC | Inter-Process Communication |
| 10 | JSON | JavaScript Object Notation |
| 11 | OEM | Original Equipment Manufacturer (device maker) |
| 12 | OS | Operating System |
| 13 | PRD | Product Requirements Document |
| 14 | QS | Quick Settings (Android) |
| 15 | UI | User Interface |
| 16 | UX | User Experience |
| 17 | WAV | Waveform Audio File Format |
| 18 | WOFF2 | Web Open Font Format 2 |

---

## List of Tables

| S.No | Table No. | Description |
|------|-----------|-------------|
| 1 | Table 1.1 | Feature Inventory |
| 2 | Table 1.2 | Technology Stack |
| 3 | Table 2.1 | Architectural Layers |
| 4 | Table 2.2 | Main Process Modules |
| 5 | Table 2.3 | Window Inventory |
| 6 | Table 2.4 | Timers in the System |
| 7 | Table 3.1 | Boot Sequence on `app.ready` |
| 8 | Table 3.2 | Lifecycle Events and Responses |
| 9 | Table 4.1 | Scheduler State |
| 10 | Table 4.2 | Away Behaviour |
| 11 | Table 4.3 | Popup Phases |
| 12 | Table 4.4 | Resets of `lastCompletedBreakTime` |
| 13 | Table 5.1 | Invoke Channels |
| 14 | Table 5.2 | Broadcast Channels |
| 15 | Table 5.3 | Store Keys |
| 16 | Table 5.4 | Schema Migrations |
| 17 | Table 6.1 | Settings Tabs and Cards |
| 18 | Table 6.2 | Controls, Labels and Enablement Rules |
| 19 | Table 6.3 | Strip Geometry |
| 20 | Table 6.4 | Strip Content |
| 21 | Table 6.5 | Break Card Content |
| 22 | Table 6.6 | Break Phase Window Geometry |
| 23 | Table 6.7 | Tray Menu Items |
| 24 | Table 6.8 | Sound Events |
| 25 | Table 7.1 | Scheduler Edge Cases |
| 26 | Table 7.2 | Disable and Settings Edge Cases |
| 27 | Table 7.3 | Working-Hours Edge Cases |
| 28 | Table 7.4 | User-Interface Defects |
| 29 | Table 7.5 | Drift and Dead Code |
| 30 | Table 7.6 | Platform Differences on Desktop |
| 31 | Table 8.1 | Existing Test Cases |
| 32 | Table 8.2 | CI Pipeline |

---

## List of Diagrams

| S.No | File | Type | Shows |
|------|------|------|-------|
| 1 | `diagram-system-architecture.mmd` | flowchart | Processes, modules, bridge, OS services |
| 2 | `diagram-main-process-layer.mmd` | flowchart | Main process modules and their functions |
| 3 | `diagram-renderer-layer.mmd` | flowchart | Pages, tabs, cards, break components |
| 4 | `diagram-boot-lifecycle.mmd` | sequence | Login to steady state |
| 5 | `diagram-timer-state-machine.mmd` | state | Abstract scheduler states and transitions |
| 6 | `diagram-tick-decision-flow.mmd` | flowchart | Exact 1 s tick algorithm |
| 7 | `diagram-popup-break-orchestration.mmd` | sequence | Multi-display popup break |
| 8 | `diagram-ipc-data-flow.mmd` | flowchart | Invoke and broadcast channels |
| 9 | `diagram-persistence-model.mmd` | class | Store schema, enums, runtime state |
| 10 | `diagram-tray-menu.mmd` | flowchart | Tray items, visibility and effects |
| 11 | `diagram-android-target-architecture.mmd` | flowchart | Target Android architecture (PRD) |
| 12 | `diagram-android-service-lifecycle.mmd` | sequence | Foreground service lifecycle (PRD) |
| 13 | `diagram-android-permission-flow.mmd` | flowchart | Onboarding and permission flow (PRD) |
