/// Equivalent of Electron's `powerMonitor.getSystemIdleState` result.
///
/// On Android the platform reports [active] or [locked] while the screen is
/// interactive; [idle] is never reported in the first release (PRD FR-BG-11)
/// but the engine keeps the desktop semantics for it.
enum IdleState { active, idle, locked, unknown }
