# Chapter 11
## PROJECT TRACKING ON GITHUB

### 11.1 Where Work Is Tracked

| Item | Value |
|------|-------|
| Repository | `deveshmishra09/blink` |
| Branch | `feat/breaktimer-android-v1` (from `main`) |
| Project board | https://github.com/users/mantavyam/projects/15 (public, owned by `mantavyam`) |
| Status field | `Todo`, `In Progress`, `Done` |
| Phases | Repository milestones `M0` to `M8` (PRD Table 8.1) |
| Labels | `breaktimer-port` on every task; one `area:*` label (setup, domain, application, android, ui, release, qa) |
| Task naming | Issue title `[Tn.m] <title>`; the task ID is the key used by the status script |

A user-owned GitHub Project can only be created by its owner, so the board belongs to `mantavyam` and holds issues from `deveshmishra09/blink`. To let the repository owner edit the board, add them as a project collaborator (Project settings, Manage access).

### 11.2 Status Protocol for Agents

1. Before starting a task: `scripts/project-status.sh <task-id> in-progress`.
2. Work on `feat/breaktimer-android-v1`; reference the issue in commit bodies (`Refs #<n>`), never `Closes` (closing keywords only fire on merge to `main`).
3. When every acceptance box in the issue is satisfied and the quality gate passes: `scripts/project-status.sh <task-id> done "<commit sha>"`. This moves the card to Done and closes the issue with a comment.
4. If a task must be reopened: `scripts/project-status.sh <task-id> in-progress "<reason>"`.
5. Only one task per agent is In Progress at a time; tasks within a milestone run in table order unless their dependencies say otherwise.

The script is `docs/prd/scripts/project-status.sh`; task T0.7 copies it to `blink/scripts/`. It needs `gh` with the `project` and `repo` scopes, and `jq`.

### 11.3 Task Map


**M0 Branch and baseline**

| Task | Issue | Title | Area |
|------|-------|-------|------|
| T0.1 | [#1](https://github.com/deveshmishra09/blink/issues/1) | Create branch feat/breaktimer-android-v1 from main | `area:setup` |
| T0.2 | [#2](https://github.com/deveshmishra09/blink/issues/2) | Add GPL-3.0-or-later LICENSE and NOTICE with BreakTimer attribution | `area:setup` |
| T0.3 | [#3](https://github.com/deveshmishra09/blink/issues/3) | Set application id com.devzshx.blink and SDK levels | `area:setup` |
| T0.4 | [#4](https://github.com/deveshmishra09/blink/issues/4) | Remove prototype code on the branch | `area:setup` |
| T0.5 | [#5](https://github.com/deveshmishra09/blink/issues/5) | Package skeleton, strict analysis and CI | `area:setup` |
| T0.6 | [#6](https://github.com/deveshmishra09/blink/issues/6) | Bundle Inter font and the ten BreakTimer WAV files | `area:setup` |
| T0.7 | [#7](https://github.com/deveshmishra09/blink/issues/7) | Import study, PRD and project status script into blink/docs | `area:setup` |
| T0.8 | [#8](https://github.com/deveshmishra09/blink/issues/8) | Confirm open questions Q2, Q4, Q6, Q7, Q8 | `area:setup` |

**M1 Domain engine**

| Task | Issue | Title | Area |
|------|-------|-------|------|
| T1.1 | [#9](https://github.com/deveshmishra09/blink/issues/9) | Settings model, enums, defaults and validation | `area:domain` |
| T1.2 | [#10](https://github.com/deveshmishra09/blink/issues/10) | Working-hours evaluator | `area:domain` |
| T1.3 | [#11](https://github.com/deveshmishra09/blink/issues/11) | BreakState, EngineInput and Effect types | `area:domain` |
| T1.4 | [#12](https://github.com/deveshmishra09/blink/issues/12) | Tick reducer steps 1 to 7 with checkIdle side effects | `area:domain` |
| T1.5 | [#13](https://github.com/deveshmishra09/blink/issues/13) | scheduleNextBreak and idle reset | `area:domain` |
| T1.6 | [#14](https://github.com/deveshmishra09/blink/issues/14) | doBreak, strip phases, snooze, skip and start | `area:domain` |
| T1.7 | [#15](https://github.com/deveshmishra09/blink/issues/15) | endPopupBreak and 50 percent completion rule | `area:domain` |
| T1.8 | [#16](https://github.com/deveshmishra09/blink/issues/16) | Settings saved, enable and timed disable (fix E18) | `area:domain` |
| T1.9 | [#17](https://github.com/deveshmishra09/blink/issues/17) | Lock deferral and call-handling rules | `area:domain` |
| T1.10 | [#18](https://github.com/deveshmishra09/blink/issues/18) | Formatting functions | `area:domain` |
| T1.11 | [#19](https://github.com/deveshmishra09/blink/issues/19) | Schema migrations v1 and v2 | `area:domain` |
| T1.12 | [#20](https://github.com/deveshmishra09/blink/issues/20) | Side-effect-free status computation (fix E15) | `area:domain` |

**M2 Engine driver and persistence**

| Task | Issue | Title | Area |
|------|-------|-------|------|
| T2.1 | [#21](https://github.com/deveshmishra09/blink/issues/21) | Settings repository with atomic JSON writes | `area:application` |
| T2.2 | [#22](https://github.com/deveshmishra09/blink/issues/22) | Runtime snapshot save and restore | `area:application` |
| T2.3 | [#23](https://github.com/deveshmishra09/blink/issues/23) | Engine driver: serial input queue and effect ordering | `area:application` |
| T2.4 | [#24](https://github.com/deveshmishra09/blink/issues/24) | Rolling file logger with desktop context strings | `area:application` |

**M3 Service, hub and Pigeon**

| Task | Issue | Title | Area |
|------|-------|-------|------|
| T3.1 | [#25](https://github.com/deveshmishra09/blink/issues/25) | Pigeon API definitions and generated code | `area:android` |
| T3.2 | [#26](https://github.com/deveshmishra09/blink/issues/26) | BlinkApplication, FlutterEngineGroup and headless engine | `area:android` |
| T3.3 | [#27](https://github.com/deveshmishra09/blink/issues/27) | BreakService foreground service of type specialUse | `area:android` |
| T3.4 | [#28](https://github.com/deveshmishra09/blink/issues/28) | EngineHub routing and ready queue | `area:android` |
| T3.5 | [#29](https://github.com/deveshmishra09/blink/issues/29) | Screen, time and call-state monitors | `area:android` |
| T3.6 | [#30](https://github.com/deveshmishra09/blink/issues/30) | Notification channels and status notification | `area:android` |
| T3.7 | [#31](https://github.com/deveshmishra09/blink/issues/31) | BootReceiver for BOOT_COMPLETED and MY_PACKAGE_REPLACED | `area:android` |
| T3.8 | [#32](https://github.com/deveshmishra09/blink/issues/32) | Watchdog worker and service-stopped notice | `area:android` |
| T3.9 | [#33](https://github.com/deveshmishra09/blink/issues/33) | Quit and Task Manager stop semantics | `area:android` |

**M4 Settings UI and onboarding**

| Task | Issue | Title | Area |
|------|-------|-------|------|
| T4.1 | [#34](https://github.com/deveshmishra09/blink/issues/34) | Theme: Inter, light and dark, design tokens | `area:ui` |
| T4.2 | [#35](https://github.com/deveshmishra09/blink/issues/35) | Settings shell: tabs, draft, dirty check, Save | `area:ui` |
| T4.3 | [#36](https://github.com/deveshmishra09/blink/issues/36) | General tab: Breaks, Smart Breaks, Snooze, Skip, Advanced cards | `area:ui` |
| T4.4 | [#37](https://github.com/deveshmishra09/blink/issues/37) | TimeInput widget | `area:ui` |
| T4.5 | [#38](https://github.com/deveshmishra09/blink/issues/38) | Working Hours tab editor | `area:ui` |
| T4.6 | [#39](https://github.com/deveshmishra09/blink/issues/39) | Customization tab: Theme, Audio, Backdrop | `area:ui` |
| T4.7 | [#40](https://github.com/deveshmishra09/blink/issues/40) | System tab: Start at boot, Status Text, Permissions, Background | `area:ui` |
| T4.8 | [#41](https://github.com/deveshmishra09/blink/issues/41) | Onboarding and permission flow | `area:ui` |
| T4.9 | [#42](https://github.com/deveshmishra09/blink/issues/42) | Home screen with full tray menu | `area:ui` |
| T4.10 | [#43](https://github.com/deveshmishra09/blink/issues/43) | About screen | `area:ui` |
| T4.11 | [#44](https://github.com/deveshmishra09/blink/issues/44) | Golden tests for every card and screen | `area:qa` |

**M5 Overlay, notifications and sound**

| Task | Issue | Title | Area |
|------|-------|-------|------|
| T5.1 | [#45](https://github.com/deveshmishra09/blink/issues/45) | OverlayController and overlay engine host | `area:android` |
| T5.2 | [#46](https://github.com/deveshmishra09/blink/issues/46) | Strip overlay UI and window flags | `area:ui` |
| T5.3 | [#47](https://github.com/deveshmishra09/blink/issues/47) | Break card, backdrop and resize modes | `area:ui` |
| T5.4 | [#48](https://github.com/deveshmishra09/blink/issues/48) | Animation parity and closing sequence | `area:ui` |
| T5.5 | [#49](https://github.com/deveshmishra09/blink/issues/49) | Fallback heads-up notification and BreakActivity | `area:android` |
| T5.6 | [#50](https://github.com/deveshmishra09/blink/issues/50) | Notification-mode break and natural-break notice | `area:android` |
| T5.7 | [#51](https://github.com/deveshmishra09/blink/issues/51) | SoundPool player with silenced-mode rules | `area:android` |
| T5.8 | [#52](https://github.com/deveshmishra09/blink/issues/52) | Device verification: calls and lock screen | `area:qa` |

**M6 Quick actions**

| Task | Issue | Title | Area |
|------|-------|-------|------|
| T6.1 | [#53](https://github.com/deveshmishra09/blink/issues/53) | Quick Settings tile Breaks | `area:android` |
| T6.2 | [#54](https://github.com/deveshmishra09/blink/issues/54) | App shortcuts and protected control intents | `area:android` |
| T6.3 | [#55](https://github.com/deveshmishra09/blink/issues/55) | Status notification actions | `area:android` |
| T6.4 | [#56](https://github.com/deveshmishra09/blink/issues/56) | Import and export settings including desktop config.json | `area:application` |

**M7 Hardening and Play release prep**

| Task | Issue | Title | Area |
|------|-------|-------|------|
| T7.1 | [#57](https://github.com/deveshmishra09/blink/issues/57) | 72-hour soak test | `area:qa` |
| T7.2 | [#58](https://github.com/deveshmishra09/blink/issues/58) | Battery, memory and start-up measurements | `area:qa` |
| T7.3 | [#59](https://github.com/deveshmishra09/blink/issues/59) | Reference device matrix verification | `area:qa` |
| T7.4 | [#60](https://github.com/deveshmishra09/blink/issues/60) | Release signing, R8 rules and AAB build | `area:release` |
| T7.5 | [#61](https://github.com/deveshmishra09/blink/issues/61) | Play Console policy declarations | `area:release` |
| T7.6 | [#62](https://github.com/deveshmishra09/blink/issues/62) | Store listing and GPL source link | `area:release` |
| T7.7 | [#63](https://github.com/deveshmishra09/blink/issues/63) | Full parity checklist sweep | `area:qa` |

**M8 Merge and release**

| Task | Issue | Title | Area |
|------|-------|-------|------|
| T8.1 | [#64](https://github.com/deveshmishra09/blink/issues/64) | Pull request feat/breaktimer-android-v1 to main | `area:release` |
| T8.2 | [#65](https://github.com/deveshmishra09/blink/issues/65) | Internal testing, closed testing and production rollout | `area:release` |

Total: 65 tasks, created 2026-12-03, all starting in `Todo`.
