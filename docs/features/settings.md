# ⚙️ Settings and the menu bar

[← Back to the README](../../README.md#what-it-can-do)

Everything in MacAwake lives in one panel. Click the coffee cup ☕ in the menu bar to open it, and click **Settings** to see the options.

<p align="center">
  <img src="../screenshots/settings.png" width="300" alt="The panel with Settings open, showing Keep display on, Count all-day events, Ignore events marked Free, Wake before, Stay awake after, the battery settings Stop below, Only when plugged in and Pause in Low Power Mode, Stay awake while apps are working, Wake Mac from sleep for events, Check for new events, Keep awake with lid closed, Check for updates, Notifications and Calendars, with Launch at Login at the bottom.">
</p>

## All settings

| Setting | What it does | Starts as |
|---|---|---|
| **Keep display on** | Keeps the screen on too. Turn it off to let the screen dim and sleep while the Mac itself stays awake. | On |
| **Count all-day events** | Lets all-day events, like holidays, keep your Mac awake. | Off |
| **Ignore events marked Free** | Skips events you've set to show as "Free". | Off |
| **Wake before** | Starts keeping your Mac awake a few minutes before each event. | 2 min |
| **Stay awake after** | Keeps your Mac awake a few minutes after each event ends. | At end |
| **Stay awake while apps are working** | Also keeps your Mac awake while apps or tools you pick, such as an AI coding agent, are busy. Click **Add** to choose one, then pick **While working** or **While open** and how long to stay awake after it finishes. Works in Calendar mode while the Mac is awake; it can't wake a sleeping Mac. See [Stay awake while apps are working](watched-apps.md). | Off |
| **Wake Mac from sleep for events** | Wakes a sleeping Mac before your next event. Needs a one-time **Set Up…**. See [Wake from sleep](wake-from-sleep.md). | On, after setup |
| **Check for new events** | How often a sleeping Mac briefly wakes to look for new events. | Every 15 min |
| **Stop below** | MacBooks, and desktop Macs on a UPS. On battery, stops keeping your Mac awake once the charge drops below this, until you plug in. The panel shows **Paused** while it applies. See [Protect your battery](battery.md). | 10% |
| **Only when plugged in** | MacBooks, and desktop Macs on a UPS (where it's called **Only on mains power**). Keeps your Mac awake only while it's on the power adapter. | Off |
| **Pause in Low Power Mode** | MacBooks, and desktop Macs on a UPS. Pauses keeping awake while Low Power Mode is on and the Mac is on battery. | Off |
| **Keep awake with lid closed** | MacBooks only. Lets your Mac keep running with the lid closed, even on battery, while MacAwake is keeping it awake. Needs a one-time **Set Up…** with your Mac password. Pauses if the Mac gets too hot or the battery drops to 20%. Don't put the Mac in a bag while it's on. See [Keep running with the lid closed](lid-closed.md). | Off |
| **Check for updates** | Checks for a newer MacAwake when it starts and once a day, and shows a card in the panel when there is one. You choose when to install it. See [Updates](updates.md). | On |
| **Notifications** | Click to choose which notifications you get: **Calendar events coming up** (on), **Timer about to end** (on), **Battery and lid warnings** (on) and **Watched apps finished** (off). See [Notifications](notifications.md) for every notification and when it appears. | See left |
| **Calendars** | Click to choose which calendars count. | All |

MacAwake recognises whether your Mac is a MacBook or a desktop (Mac mini, Mac Studio, iMac or Mac Pro) and only shows the settings that fit. A MacBook always gets the battery settings and **Keep awake with lid closed**. A desktop hides them, unless it's connected to a UPS (a battery backup that macOS can see): then the battery settings appear, labelled for the UPS, and apply only during a power cut.

The calendar settings only matter in [Calendar mode](calendar.md). **Keep display on** applies whenever MacAwake is keeping your Mac awake.

## At the bottom of the panel

- **Launch at Login:** start MacAwake every time you turn on your Mac. Recommended.
- **⋯:** shows which version you have and **Check for Updates…**. Once Wake from sleep or lid-closed keep-awake is set up, it also has options to remove their helpers.
- **↻:** check your calendar again now.
- **Quit:** close MacAwake. Your Mac sleeps normally again and any planned wake-up is cancelled.

## The menu bar icon

The icon tells you what MacAwake is doing without opening the panel:

| Icon | Meaning |
|---|---|
| ☕ filled | Keeping your Mac awake |
| ☕ outline | Calendar mode, waiting for the next event |
| ⏳ | A [Timer](timer.md) is running |
| 🌙 | [Off](off.md): your Mac sleeps as usual |

## Related

- [Calendar mode](calendar.md) · [Timer](timer.md) · [Always on](always-on.md) · [Off](off.md) · [Wake from sleep](wake-from-sleep.md) · [Updates](updates.md)
- [Stay awake while apps are working](watched-apps.md) · [Stay awake while a job runs](run-a-job.md) · [Keep running with the lid closed](lid-closed.md) · [Protect your battery](battery.md) · [Notifications](notifications.md)
- The [Technical guide](../../TECHNICAL.md) lists the same settings with their internal names.
