# Notifications

## Summary

MacAwake now shows macOS notifications when something is about to happen, even with the panel closed:
- a heads-up before a calendar event keeps the Mac awake, with the event's time, calendar and location
- 5 minutes before a timer ends, with **Add 30 Minutes** / **Add 1 Hour** buttons, and when it finishes
- a low-battery warning near the **Stop below** limit, and when a battery safeguard pauses MacAwake
- when lid-closed mode pauses for heat or battery
- (opt-in) when a watched app finishes.

**Settings › Notifications** turns each group on or off.

## Why

The request was for a pop-up when a scheduled calendar event is about to happen, saying the Mac will stay awake and showing the appointment's details; a pop-up when the timer has 5 minutes left; and pop-ups for other events such as low battery, with all of them listed in the documentation.

Notifications were already on the list: "tell the user when awake mode starts or ends" under Future improvements in [IMPLEMENTATION_PLAN.md](../IMPLEMENTATION_PLAN.md), and "a notification when MacAwake pauses for low battery" in the follow-ups of [Battery safeguards](2026-11-24-battery-safeguards.md). Neither was rejected before.

## Design

- **One decision point.** `AwakeController.updateNotices(now:events:wantsAwake:)` runs at the end of `refresh()`, after the battery rules and the lid have been decided. The timer's "finished" notice is posted in `refresh()`'s existing expiry branch. There's no new timer: the 30-second refresh and the existing triggers are the clock (AGENTS.md: new behaviour hangs off `refresh()`).
- **Each notice once.** Events and timer warnings are remembered in a `noticesSent` set, keyed by event occurrence and by `timedUntil`. State-change notices compare with what the last refresh saw (`lastPause` by kind, `lastLidStatus`, `wasInGrace`). The battery warning is latched per spell on battery. All of it is in memory only.
- **Event timing.** The heads-up comes when the keep-awake window (start − **Wake before**) begins within 5 minutes, so with the default 2-minute lead it says "In 7 min: …". If the first time MacAwake sees the event it's already on (the Mac woke for it, it was added late, Calendar mode was just chosen), it says "Now: …". If a battery safeguard is blocking, the body says the Mac may sleep instead of promising it will stay awake.
- **Timer.** The warning needs `0 < left ≤ 5 min` and a timer longer than 5 minutes. Extending the timer changes `timedUntil`, so the next end gets its own warning. "Timer finished" is posted only within 2 minutes of the end, so waking long after it, or pressing **Stop**, says nothing. The buttons call `handleNoticeAction`, which is `extendTimed`: after the timer has ended that starts a new one, which is what "Add 30 Minutes" means on a finished timer.
- **Battery.** Warns at limit + 5 % (15 % with the default 10 %) while the mode wants the Mac awake and nothing blocks yet. A pause notice is posted when the reason changes kind; the low-battery reason carries the percentage, so it's compared by `shortLabel` to avoid a notice for every percent. Desktops on a UPS get UPS wording, as the panel does.
- **Ids** (`event.<key>`, `timer`, `battery`, `lid`, `apps`) are the Notification Center identifiers, so "Timer finished" replaces "Timer ends in 5 min" and a pause replaces the warning.
- **Delivery.** `SystemNotifier` wraps `UNUserNotificationCenter`: it asks for permission at launch (alerts only, no sound), shows banners even while the panel is open (`willPresent`), and passes button clicks back. Only the installed app creates it. Tests, demos and `--preview-panel` copies never post. Tests receive notices through a new `TestHooks.notify`.
- **Wording** lives in `Notices.swift` as plain functions, so it's covered by tests.
- **Coverage.** `UNUserNotificationCenter.current()` crashes without an app bundle, so `SystemNotifier.swift` can't run under XCTest. It's kept to a thin wrapper with no decisions, and `scripts/coverage.sh` leaves it out, the same way as the SwiftUI views. Coverage was 95.5 % before this change, which leaves room for about 10 uncovered lines; the wrapper is about 30.
- **Settings:** `notifyEvents`, `notifyTimer`, `notifyBattery` (on) and `notifyApps` (off), saved like every other setting. The UI is a collapsed **Notifications** group after **Check for updates**, so the existing screenshot crops above it don't move.

**Considered and not picked**
- *A separate timer for exact notice times:* against "`refresh()` is the one place". Half a minute late doesn't matter for a 5-minute warning.
- *Scheduling notifications ahead with `UNTimeIntervalNotificationTrigger`:* they would go stale when an event moves, a timer is extended or a battery pauses, and would need cancelling on every change. Posting at the moment, from fresh state, is simpler and always right.
- *Persisting "already notified" across relaunches:* more saved state for a rare repeat after a relaunch mid-event.
- *Watched apps finished on by default:* an agent can stop and start several times in one task, and every stop starts a grace period. Off by default; documented.
- *Notifications for Always on / Off, update available, `macawake run` holds ending and events ending:* you either did it yourself, the panel already shows it, or it's the command's own exit. Listed in TECHNICAL.md as not notified, on purpose.
- *Sounds:* a banner shouldn't interrupt the call the event is for.
- *The deprecated `NSUserNotification`:* replaced by `UserNotifications` since macOS 11.

## Files

- `Sources/MacAwake/Notices.swift` (new): `Notice`, `NoticeAction` and the wording of every notice.
- `Sources/MacAwake/SystemNotifier.swift` (new): the Notification Center wrapper.
- `Sources/MacAwake/AwakeController.swift`: the four settings, `TestHooks.notify`, creating the notifier, `updateNotices`, `handleNoticeAction`, the timer-finished notice; `finishedWho` shared with `watchedFinishedLine`.
- `Sources/MacAwake/MacAwakeApp.swift`: **Notifications** group in Settings.
- `Tests/MacAwakeTests/NotificationTests.swift` (new), `TestSupport.swift` (collects notices), `DemoAndSystemTests.swift` (demos never notify).
- `scripts/coverage.sh`: leaves `SystemNotifier.swift` out, with the reason.
- `docs/features/notifications.md` (new): every notification, in plain language. `README.md`: feature cell and a line under "Using MacAwake". `docs/features/settings.md`, `calendar.md`, `timer.md`, `battery.md`, `lid-closed.md`, `watched-apps.md`: links and short notes. `TECHNICAL.md`: Notifications section, settings reference, troubleshooting, coverage note, project layout.

## Verified / not verified

This change was written in a Linux container with no Mac attached, and checked on a Mac afterwards.

- ✅ The Tests workflow, run by hand on this branch on `macos-15`, compiled the whole app (including the SwiftUI settings and `SystemNotifier`) with no warnings and passed all 188 tests, 18 of them new. Coverage of the app logic: 95.1 % (2449/2574 lines; `Notices.swift` 100 %, `AwakeController.swift` 95.4 %). That's close to the 95 % bar: most of the uncovered new lines are the notifier set-up in `init`, which only the real app runs.
- ✅ The tests cover: event heads-up timing and details, "Now:" for an event already on, each overlapping event, all-day events, no notices outside Calendar mode or with the setting off, the paused wording; the timer warning once, with buttons, again after extending, none for a short timer or too early; "Timer finished" only right after the end, not after sleeping through it or **Stop**; the buttons extending or starting a timer; the battery warning once per spell on battery; a pause once per kind of reason; lid-closed paused for heat and battery; watched apps finished only when turned on; every wording; demos never notifying.
- ✅ On a Mac (Apple silicon, 3 December 2026): `./build.sh` succeeded and `./scripts/coverage.sh` passed all 188 tests with 95.0 % coverage (2445/2574 lines), exactly at the minimum.
- ✅ Installed ad-hoc signed build: macOS showed the permission prompt, and once notifications were allowed the "Timer ends in 5 min" banner appeared one minute into a 6-minute timer, and "Timer finished" was presented at the end.
- ✅ Screenshots retaken with `./scripts/screenshots.sh`; `settings.png` shows the **Notifications** row. `notification.png` is a real banner, cropped by hand.
- ⚠️ The first run recorded the permission as Denied, so the warning was posted but never shown until notifications were turned on in System Settings. Why it was denied wasn't established.
- ⚠️ A Focus (it silenced by "intelligent breakthrough", as Reduce Interruptions does) sent the banner straight to Notification Center. Now noted on the feature page.
- ❌ Not checked: the **Add 30 Minutes** / **Add 1 Hour** buttons, banners while the panel is open, and the event, battery, lid and watched-app notices on a real Mac.
- ❌ Not checked: a heads-up for an event the Mac wakes for (it should say "Now: …" after the wake).

## Follow-ups

- On a Mac: click **Add 30 Minutes** and **Add 1 Hour** on a real timer warning and check the new end time.
- More coverage headroom: tests for the existing uncovered paths in `Updater.swift` and `PowerSource.swift` would lift the figure back above 95.5 %.
- Clicking a notification could open the panel. `MenuBarExtra` has no public way to open it from code.
- Show in the panel when notifications are turned off in System Settings.
- A per-event notice time (instead of the fixed 5 minutes), if people ask for it.
