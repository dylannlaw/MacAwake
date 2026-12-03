<p align="center"><img src="Branding/AppIcon-1024.png" width="128" alt="MacAwake icon"></p>

<h1 align="center">MacAwake</h1>

<p align="center">
  <b>Your Mac stays awake while the work is happening, then sleeps.</b><br>
  📅 During your <b>calendar events</b> · 🤖 While your <b>AI agents</b> work · 🖥️ While your <b>apps are open or busy</b><br>
  Claude Code, Codex and other coding agents can ask MacAwake themselves, and it lets your Mac sleep the moment they're done.<br>
  <a href="#get-started"><b>⬇︎ Install MacAwake</b></a>
  · Free · Works on any Mac with macOS 14 or later
</p>

<p align="center">
  <a href="https://github.com/dylannlaw/MacAwake/releases/latest"><img src="https://img.shields.io/github/downloads/dylannlaw/MacAwake/total?color=666666&labelColor=444444" alt="Downloads"></a>
  <a href="https://github.com/dylannlaw/MacAwake/releases/latest"><img src="https://img.shields.io/github/v/release/dylannlaw/MacAwake?color=666666&labelColor=444444" alt="Latest release"></a>
  <a href="https://github.com/dylannlaw/MacAwake"><img src="https://img.shields.io/github/stars/dylannlaw/MacAwake?style=social" alt="Stars"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-666666?labelColor=444444" alt="macOS 14+">
  <a href="https://codecov.io/gh/dylannlaw/MacAwake"><img src="https://codecov.io/gh/dylannlaw/MacAwake/branch/main/graph/badge.svg" alt="Test coverage on the main branch"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-666666?labelColor=444444" alt="MIT license"></a>
</p>

<p align="center">
  <img src="docs/screenshots/calendar.png" width="340" alt="The MacAwake panel in Calendar mode, keeping the Mac awake during an event and listing the next ones">
</p>

## Contents

- [Why MacAwake?](#why-macawake)
- [What it can do](#what-it-can-do)
- [Get started](#get-started)
- [Using MacAwake](#using-macawake)
- [Good to know](#good-to-know)
- [Contributing and technical details](#contributing-and-technical-details)

## Why MacAwake?

You give an AI agent a big task and walk away. Twenty minutes later your Mac goes to sleep, and the agent stops halfway through.

Most keep-awake apps only give you an on/off switch, so you either remember to flip it or leave your Mac awake all night. MacAwake keeps it awake only while something is actually happening: an agent is working, a calendar event is on, or an app you chose is open or busy.

## What it can do

Click a feature to read how it works and when to use it.

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>🧠 <a href="docs/features/ai-agents.md">Let your AI agent keep the Mac awake</a></h3>
      Claude Code, Codex and other coding agents keep your Mac awake while they work on a long task, and let it sleep as soon as they're done. Set it up once, or just ask your agent.<br><br>
      <a href="docs/features/ai-agents.md"><img src="docs/screenshots/hold.png" width="260" alt="'Awake on a timer: while claude runs, then Calendar', with a countdown: an AI agent asked MacAwake to keep the Mac awake"></a>
    </td>
    <td width="50%" valign="top">
      <h3>📅 <a href="docs/features/calendar.md">Follow your calendar</a></h3>
      Your Mac stays awake during calendar events and sleeps normally the rest of the time. Block an hour for a long AI task and your Mac stays awake for that hour.<br><br>
      <a href="docs/features/calendar.md"><img src="docs/screenshots/calendar.png" width="260" alt="Calendar mode: awake for an ongoing event, with the next events listed below"></a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>🤖 <a href="docs/features/watched-apps.md">Stay awake while your apps are working</a></h3>
      Pick the apps or tools to watch, such as an AI coding agent. Your Mac stays awake while they're busy and sleeps a few minutes after they finish.<br><br>
      <a href="docs/features/watched-apps.md"><img src="docs/screenshots/apps.png" width="260" alt="The 'Stay awake while apps are working' setting listing claude (busy, with a green dot), codex and xcodebuild, each set to 'While working'"></a>
    </td>
    <td width="50%" valign="top">
      <h3>🏃 <a href="docs/features/run-a-job.md">Stay awake while a job runs</a></h3>
      Start a long task from the Terminal or Shortcuts, and MacAwake keeps your Mac awake until it finishes, then goes back to what it was doing.<br><br>
      <a href="docs/features/run-a-job.md"><img src="docs/screenshots/run.png" width="260" alt="'Awake for a command: while claude runs, then as before', with the mode still set to Off"></a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>⏳ <a href="docs/features/timer.md">Stay awake for a set time</a></h3>
      Choose anything from 30 minutes to 12 hours, and add more time if you need it. When the time is up, or you press Stop, MacAwake turns off.<br><br>
      <a href="docs/features/timer.md"><img src="docs/screenshots/timer.png" width="260" alt="Timer mode: a ring counting down, with +30m, +1h and Stop buttons"></a>
    </td>
    <td width="50%" valign="top">
      <h3>☕ <a href="docs/features/always-on.md">Stay awake until you say stop</a></h3>
      For when you just want your Mac to stay on, with no timer and no calendar.<br><br>
      <a href="docs/features/always-on.md"><img src="docs/screenshots/always.png" width="260" alt="Always mode: 'Staying awake until you change the mode'"></a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>🌙 <a href="docs/features/off.md">Off</a></h3>
      Your Mac sleeps as usual. MacAwake waits in the menu bar until you need it again.<br><br>
      <a href="docs/features/off.md"><img src="docs/screenshots/off.png" width="260" alt="Off: 'Sleeping normally. Your Mac sleeps as usual.'"></a>
    </td>
    <td width="50%" valign="top">
      <h3>⏰ <a href="docs/features/wake-from-sleep.md">Wake your Mac for your next event</a></h3>
      If your Mac has gone to sleep, MacAwake wakes it up just before your next event, and checks now and then for events you added while it slept.<br><br>
      <a href="docs/features/wake-from-sleep.md"><img src="docs/screenshots/wake.png" width="260" alt="The 'Wake Mac from sleep for events' and 'Check for new events' settings"></a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>💻 <a href="docs/features/lid-closed.md">Keep running with the lid closed</a></h3>
      On a MacBook, close the lid and walk away while MacAwake keeps your Mac awake, even on battery. Your AI agent or long job keeps going.<br><br>
      <a href="docs/features/lid-closed.md"><img src="docs/screenshots/lid.png" width="260" alt="The top of the panel, awake for an event, with 'Lid can be closed'"></a>
    </td>
    <td width="50%" valign="top">
      <h3>🔋 <a href="docs/features/battery.md">Protect your battery</a></h3>
      On a MacBook, MacAwake pauses when the battery runs low, or whenever you're unplugged if you prefer, and carries on when you plug in.<br><br>
      <a href="docs/features/battery.md"><img src="docs/screenshots/battery.png" width="260" alt="'Paused: battery low. Battery at 8%. Plug in to keep your Mac awake.'"></a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>⚙️ <a href="docs/features/settings.md">Settings and the menu bar</a></h3>
      Keep the screen on or let it dim, start early or finish late, choose which calendars count, and read the menu bar icon at a glance.<br><br>
      <a href="docs/features/settings.md"><img src="docs/screenshots/settings.png" width="260" alt="The panel with Settings open"></a>
    </td>
    <td width="50%" valign="top">
      <h3>⬇️ <a href="docs/features/updates.md">Update with one click</a></h3>
      When a new version is out, the panel tells you. Click <b>Update</b> and MacAwake installs it and restarts, with no Terminal and no security prompts.<br><br>
      <a href="docs/features/updates.md"><img src="docs/screenshots/update.png" width="260" alt="A card in the panel: 'MacAwake 1.0.53 is out', with Later and Update buttons"></a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>🔔 <a href="docs/features/notifications.md">Get a heads-up</a></h3>
      Notifications tell you before an event keeps your Mac awake, when a timer is about to end (with buttons to add time), when the battery runs low, and more.<br><br>
      <a href="docs/features/notifications.md"><img src="docs/screenshots/notification.png" width="260" alt="A MacAwake notification: 'Timer ends in 5 min. Your Mac can sleep again after 17:03. Add time to keep it awake.'"></a>
    </td>
    <td width="50%" valign="top">
    </td>
  </tr>
</table>

## Get started

1. Open **Terminal** (press ⌘ Space, type "Terminal" and press Return).
2. Copy this line, paste it into Terminal and press Return:

   ```
   curl -fsSL https://github.com/dylannlaw/MacAwake/releases/latest/download/install.sh | bash
   ```

   It downloads the newest MacAwake, checks that the download is complete and unchanged, puts it in your **Applications** folder and opens it. If it asks for a password, type your Mac password (nothing shows as you type) and press Return.
3. When macOS asks, allow MacAwake to **see your calendars** and to **send notifications**. Notifications are optional: they warn you before things like a timer ending. If you said no, you can turn them on later in **System Settings › Notifications › MacAwake**.

Installing this way means your Mac doesn't block the app, so there's no trip to System Settings to allow it.

MacAwake now lives in the menu bar at the top of your screen; look for the coffee cup ☕. It doesn't appear in the Dock.

**Tip:** in the panel, turn on **Launch at Login** so MacAwake starts every time you turn on your Mac.

## Using MacAwake

Click the coffee cup in the menu bar to open the panel.

- **At the top**, you'll see what MacAwake is doing right now, such as "Awake for an event" and when it ends.
- **Choose a mode:** [Calendar](docs/features/calendar.md), [Always](docs/features/always-on.md), [Timer](docs/features/timer.md) or [Off](docs/features/off.md).
- **Coming up** lists your next few events. The one keeping your Mac awake is marked **Now**.
- **Settings** holds everything else, such as [watched apps](docs/features/watched-apps.md), [waking from sleep](docs/features/wake-from-sleep.md), [battery protection](docs/features/battery.md), [lid-closed mode](docs/features/lid-closed.md) and [notifications](docs/features/notifications.md). You only see the options that fit your Mac. [Every setting is explained here](docs/features/settings.md).

**The menu bar icon:** a filled ☕ means your Mac is being kept awake, an outline ☕ is waiting for your next event, ⏳ is a timer and 🌙 is off.

### Let your AI agent control MacAwake

Claude Code, Codex and other coding agents can keep your Mac awake while they work and let it sleep when they're done. You add MacAwake's skill to your agent once: see [How to set it up](docs/features/ai-agents.md#how-to-set-it-up).

### Control it from Shortcuts or scripts

For automations, you don't need to open the panel. In Shortcuts, add an **Open URLs** action with a MacAwake link: *macawake://start?minutes=90* keeps your Mac awake for 90 minutes, and *macawake://off* turns MacAwake off. From Terminal, you can keep your Mac awake [while a job runs](docs/features/run-a-job.md). All the links and commands are in the [Technical guide](TECHNICAL.md#automation-urls-and-the-macawake-command).

## Good to know

- **Don't put your Mac in a bag or sleeve** while it's awake with the lid closed: it can overheat.
- **Closing a MacBook's lid** puts it to sleep as usual, unless you've turned on [Keep awake with lid closed](docs/features/lid-closed.md).
- **Calendars:** any calendar in Apple's Calendar app works, including Google, Outlook and Exchange. Declined or cancelled events don't count. See [Calendar mode](docs/features/calendar.md).
- **A sleeping Mac** can be woken for your events, but not for your apps, once you've set up Wake from sleep. An event added shortly before it starts might be missed. See [Wake from sleep](docs/features/wake-from-sleep.md).
- **Updating:** when the panel shows a new version, click **Update**. See [Updates](docs/features/updates.md).
- **Quitting MacAwake** lets your Mac sleep normally again.

## Contributing and technical details

Ideas and fixes are welcome: see **[Contributing](CONTRIBUTING.md)**, and report security problems privately as described in **[Security](SECURITY.md)**. How it works, building from source and troubleshooting are in the **[Technical guide](TECHNICAL.md)**.
