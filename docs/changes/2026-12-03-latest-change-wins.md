# The latest change wins

## Summary

`macawake hold` (what AI agents use) now switches MacAwake to Timer, replacing the current mode. When the hold ends, MacAwake returns to Calendar if that was on, otherwise Off. Any later mode change, from the panel or a command, drops all holds.

## Why

With MacAwake on **Always**, an agent was asked to keep the Mac awake until its session ended. It ran `macawake hold 1440`. Nothing changed: holds never changed the mode, and in Always the panel didn't show them at all, so the Mac would also have stayed awake after the session. This was by design ([agent skill](2026-12-02-agent-skill.md)), but not what the user expected. The request: whatever was changed last, in the UI or by command, takes priority.

## Design

- **A hold with `minutes` is a timer.** `startHoldTimer()` sets `mode = .timed` and `holdReturnMode`. `refresh()` keeps `timedUntil` at the latest limit of the timed holds and switches to `holdReturnMode` when none are left (release, process exit or limit).
- **Where it ends** was the user's choice: Calendar if it was on, so an agent task doesn't leave calendar following switched off; Off from anything else, so the Mac can sleep.
- **Later changes win.** `mode.didSet`, `startTimed` and `extendTimed` drop every hold. MacAwake's own transitions go through `switchMode`, which keeps them.
- **`macawake run` is unchanged** (no limit, mode untouched), except that a later mode change now drops it too.
- **Calendar behind an agent's timer:** wakes and check-ins stay scheduled when the timer will return to Calendar.
- **Relaunch:** holds are in memory, so a saved hold timer goes straight to its return mode.
- **Panel:** the subtitle reads "While claude runs, until HH:MM at most. Then Calendar." (or "off").

**Bringing back a return mode.** [Timer ends in Off](2026-11-24-timer-ends-off.md) removed the timer's return mode and rejected two different endings for one timer. A hold's timer now has its own ending. The new reason: it isn't a one-off timer the user chose. An agent starts it for its own task, so ending in Off would silently turn off calendar following. The user chose this when asked. A timer the user starts, and **Stop** on either kind, still end in Off.

**Options considered and not picked** (offered to the user)
- *Always end in Off:* simplest, but an agent task would leave Calendar mode off.
- *Restore whatever was on before:* from Always, the Mac would stay awake after the agent finished.
- *Keep the mode and only show the hold:* doesn't give the latest change priority.

This reverses "holds never change the mode" from [Automation](2026-11-24-automation.md) and [the agent skill](2026-12-02-agent-skill.md) for timed holds. The new reason: a request the user makes through their agent should be visible and should take effect.

**Trade-offs**
- An agent's `hold` replaces a longer manual timer or Always.
- An agent that extends after the user changed the mode overrides them again. The skill tells it to check `macawake status` first.
- With two agents, one mode change drops both.
- Adding time to an agent's timer (the panel or the 5-minute notification) makes it the user's own timer, which ends in Off even if Calendar was on.
- An agent's default one-hour hold now gets the timer's 5-minute notification.

## Files

- `AwakeController.swift`: `holdReturnMode`, `startHoldTimer`, `switchMode`, `dropHolds`, `timerLine`, `--demo hold`.
- `ProcessHolds.swift`: timed holds, `timedEnd(after:)`, `removeAll()`.
- `macawake status` says `timer for a hold … then calendar|off`, so an agent can tell its timer from the user's.
- `MacAwakeApp.swift`, `Notices.swift`, `Helper/macawake-cli.sh`, `skills/macawake/SKILL.md`.
- `scripts/screenshots.sh`, `docs/screenshots/` (new `hold.png`), README, feature pages, `TECHNICAL.md`.
- Tests: takeover and return, several holds, later changes, limit reached, relaunch, event wakes, demo.

## Verified / not verified

- ✅ `./build.sh` builds with no errors.
- ✅ `./scripts/coverage.sh`: 211 tests pass (after merging the view tests from `main`), app logic 95.4%.
- ✅ Screenshots retaken with `./scripts/screenshots.sh`.
- ✅ End to end, on a copy of the built app with its own bundle ID and settings (`--preview-panel`, no calendar access), driven by the bundled `macawake` CLI with `status` and `pmset -g assertions`, 18 checks:
  - `hold` from Always and from Calendar, then `release`
  - `always`, `start`, `extend` and `stop` overriding a hold, and a later `release` doing nothing
  - the holding program exiting, and a one-minute limit being reached
  - `run` leaving the mode alone, and `off` dropping it
  - a relaunch during a hold
- ❌ Not checked: the installed app in `/Applications`, calendar events during an agent's timer in the running app (unit tests only), a hold that outlasts a sleep, and the notifications on screen.
- ❌ The updated skill hasn't been installed or followed by a real agent.

## Follow-ups

- Existing users need `npx skills update` to get the new skill text.
