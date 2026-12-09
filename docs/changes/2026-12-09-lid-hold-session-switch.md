# Lid-closed mode turns off while your session is switched out

## Summary

When this user's session is switched out (fast user switching), MacAwake now releases the lid-closed lease at once. It asks for the lease again when the session comes back. The ordinary keep-awake (power assertions) is unchanged.

## Why

This fixes lead B of the 2026-12-09 security audit (the audit record is added in `docs/research/2026-12-09-security-audit.md` by PR #38).

- The root lid daemon is machine-wide, but it reads only the lease of the account that installed it.
- That account's MacAwake released the lease only on quit.
- So an app left running in a switched-out session kept renewing its lease, and `SleepDisabled` stayed on while another account was at the console.
- That other account might have lid-closed mode off, and a standard account had no way to clear the hold.

## Design

- `AwakeController` observes `NSWorkspace.sessionDidResignActiveNotification` and `sessionDidBecomeActiveNotification` and calls `setSessionActive(_:)`.
- `updateLid` now requires `sessionActive` as well as the existing conditions, so `refresh()` (still the one place that decides) writes an empty lease straight away and shows the lid status as off. Becoming active again refreshes and renews the lease.
- Only the lid hold is given back. The account's own events, timers and jobs still keep the Mac awake through power assertions, as before. Those don't stop a closed lid from sleeping the Mac, and they are per-process.

Options considered and not picked:

- **The helper honours only the console user's lease** (the owner of `/dev/console`). That is root-side and stronger, but it changes the root script in a second PR alongside #38. It's a follow-up if this app-side fix turns out not to be enough.
- **Per-account status, or re-binding the daemon when a second account sets it up.** That is a bigger UI and install change. For now it's documented as a known limit.

## Files

- `Sources/MacAwake/AwakeController.swift`: `sessionActive`, `setSessionActive(_:)`, the two session observers, and the lid decision and status.
- `Tests/MacAwakeTests/AwakeControllerTests.swift`: the lease is released when the session is switched out and comes back when it's active again; the posted notifications reach the controller.
- `TECHNICAL.md`: lease release on session switch, and a "More than one account" paragraph.
- `docs/features/lid-closed.md`: two lines under "Good to know".
- `docs/README.md`: index line.

## Docs updated

`TECHNICAL.md` and the lid-closed feature page. The README is unchanged. No screenshots changed: the panel looks the same, and nobody sees it while the session is switched out.

## Verified / not verified

- ✅ `./build.sh` passes.
- ✅ `./scripts/coverage.sh` passes, with coverage of 95% or more.
- ✅ The new tests pass. They check that the lease is emptied at once when the session is switched out, the status shows off, the Mac stays awake through assertions, and the lease is renewed when the session is active again. The real session notifications posted on `NSWorkspace.shared.notificationCenter` reach the controller.
- ❌ A real fast-user-switch on a MacBook with two accounts, with the lid helper installed. I couldn't run it on this desktop Mac. Owner check: with A's hold on, switch to B, then run `pmset -g | grep SleepDisabled`. It should clear within about a minute (the helper's next run, sooner through `WatchPaths`).

## Follow-ups

- Have the helper honour only the console user's lease.
- Show per-account lid status, or offer to re-bind the helper when a second account turns the setting on.
