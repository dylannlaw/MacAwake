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
- [Let your AI agent control MacAwake](#let-your-ai-agent-control-macawake)
- [How MacAwake tells when an app is working](#how-macawake-tells-when-an-app-is-working)
- [Control it from Shortcuts or scripts](#control-it-from-shortcuts-or-scripts)
- [Good to know](#good-to-know)
- [Contributing](#contributing)
- [Technical details](#technical-details)

## Why MacAwake?

You give an AI agent a big task and walk away. Twenty minutes later your Mac goes to sleep, and the agent stops halfway through. You come back to half-finished work.

Most keep-awake apps only give you an on/off switch. You either have to remember to turn it on and off, or you leave your Mac awake all night. MacAwake keeps it awake only while something is actually happening:

- **Agents keep the Mac awake themselves.** Add MacAwake's skill to Claude Code, Codex or another coding agent once. From then on, the agent keeps your Mac awake when it starts a long task and lets it sleep as soon as it's finished. You don't need to guess how long it will take or remember to turn anything off. [How it works](docs/features/ai-agents.md)
- **It follows your calendar.** Block time for a long task or a meeting, and your Mac stays awake for exactly that time. [Calendar mode](docs/features/calendar.md)
- **It watches the apps you choose.** Your Mac stays awake while a chosen app is open, or only while it's actually busy, such as a build, an export or an agent you didn't add the skill to. [How MacAwake tells when an app is working](#how-macawake-tells-when-an-app-is-working)
- **It never stays on by accident.** Agent requests have a time limit and end when the agent's session closes, and an app left open but idle doesn't count as working.
- **And the basics:** a timer, an always-on switch, and keeping a MacBook running with the lid closed.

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
      A notification a few minutes before an event keeps your Mac awake, with the event's time, calendar and location. Also when a timer has 5 minutes left (with buttons to add time), when the battery runs low, and more. <a href="docs/features/notifications.md">See every notification.</a><br><br>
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
3. When asked, allow MacAwake to see your calendars.

Installing this way means your Mac doesn't block the app, so there's no trip to System Settings to allow it.

MacAwake now lives in the menu bar at the top of your screen; look for the coffee cup ☕. It doesn't appear in the Dock.

**Tip:** in the panel, turn on **Launch at Login** so MacAwake starts every time you turn on your Mac.

## Using MacAwake

Click the coffee cup in the menu bar to open the panel.

- **At the top**, you'll see what MacAwake is doing right now. For example: "Awake for an event · until 3:00 PM", or how long the timer has left.
- **Choose a mode** by clicking one of the four tiles: [Calendar](docs/features/calendar.md), [Always](docs/features/always-on.md), [Timer](docs/features/timer.md) or [Off](docs/features/off.md).
- **Coming up** lists your next few events. The one keeping your Mac awake right now is marked **Now**.
- **When a new version is out**, a card above Settings offers to [update](docs/features/updates.md) with one click.
- **Notifications** tell you when an event is about to keep your Mac awake, when a timer is about to end, and when the battery stops MacAwake, even with the panel closed. Allow them when macOS asks. [Every notification](docs/features/notifications.md) is listed, and you choose which ones you get under **Settings › Notifications**.
- **Settings** (click to open) holds the options for calendar events, watched apps and [waking from sleep](docs/features/wake-from-sleep.md). To [watch an app](docs/features/watched-apps.md), click **Add** under **Stay awake while apps are working** and pick an AI agent (like Claude Code or Codex), one of your open apps, or a command by name; choose **While working** or **While open**, and how long to stay awake after it finishes. On a MacBook (or a desktop Mac on a battery backup), you can [protect your battery](docs/features/battery.md) there (stop below a charge level, 10% to start with; keep awake **Only when plugged in**; or **Pause in Low Power Mode**), and, on a MacBook, turn on [Keep awake with lid closed](docs/features/lid-closed.md) (click **Set Up…** and enter your Mac password once). MacAwake can tell a MacBook from a Mac mini, Mac Studio or iMac, and only shows the options that fit your Mac. Every option is explained in [Settings and the menu bar](docs/features/settings.md).

**The menu bar icon** tells you the state at a glance:
- ☕ filled: keeping your Mac awake
- ☕ outline: waiting for your next event
- ⏳: timer running
- 🌙: off

## Let your AI agent control MacAwake

AI coding agents such as Claude Code and Codex can keep your Mac awake by themselves while they work, and let it sleep as soon as they're done. To set it up once:

1. [Install MacAwake](#get-started).
2. Add MacAwake's skill to your agent: open Terminal and paste the one line shown in [How to set it up](docs/features/ai-agents.md#how-to-set-it-up). It works for Claude Code, Codex and most other coding agents.
3. Start a new session of your agent.

From then on, your agent keeps your Mac awake when it starts a long task, such as a big refactor or a long test run, and lets it sleep when it's finished. The panel shows this as a timer, whatever mode you were in. When it ends, MacAwake goes back to Calendar if that's what you had on, and otherwise turns Off. Whatever you or the agent choose last wins. You can also ask it yourself, for example *"keep my Mac awake while you run the tests"* or *"turn MacAwake off"*. Each request has a time limit and ends when the agent's session closes, so it can't stay on by accident. More in [Let your AI agent keep the Mac awake](docs/features/ai-agents.md).

## How MacAwake tells when an app is working

For each app you watch, you choose one of two rules:

- **While open:** your Mac stays awake whenever the app is running, busy or not. Use it for apps like meeting recorders.
- **While working** (the default): your Mac stays awake only while the app is actually doing something. About every 30 seconds, MacAwake checks how much processing power the app uses, together with everything it has started, such as the build steps, tests and scripts an AI agent runs. An app doing real work uses some all the time. An app sitting idle uses almost none, so it doesn't count.

When a watched app stops working, MacAwake waits a few minutes (5 to start with, set by **Keep awake after**) before letting your Mac sleep. That covers short pauses, such as an AI agent waiting for a reply.

A very long pause can still look like the work has finished, for example an agent thinking for a long time without doing anything else. AI agents with [MacAwake's skill](docs/features/ai-agents.md) avoid this: they tell MacAwake when they start and finish, so there's nothing to guess.

MacAwake only looks at how busy your own apps are. It doesn't read their files, windows or anything you type.

## Control it from Shortcuts or scripts

You can start a timer, add time, stop or switch mode without opening the panel. This is handy for automations and for AI tools that run on their own.

- **Shortcuts:** add an **Open URLs** action with a MacAwake link. For example, *macawake://start?minutes=90* keeps your Mac awake for 90 minutes, and *macawake://off* turns MacAwake off. The other links are *extend*, *stop*, *always* and *calendar*.
- **Terminal:** MacAwake includes a small Terminal command. Start a long job through it, such as an AI coding assistant, and your Mac stays awake exactly as long as the job runs. See [Stay awake while a job runs](docs/features/run-a-job.md).
- **AI agents:** Claude Code, Codex and other coding agents can use MacAwake by themselves. See [Let your AI agent control MacAwake](#let-your-ai-agent-control-macawake).

The full list of links and commands, and how to set up the command, are in the [Technical guide](TECHNICAL.md#automation-urls-and-the-macawake-command).

## Good to know

- **Which calendars?** Any calendar that appears in Apple's Calendar app, including Google, Outlook and Exchange. Add the account in **System Settings › Internet Accounts**.
- **Declined or cancelled events** never keep your Mac awake.
- **Watched apps** only count while the Mac is awake: they can't wake a sleeping Mac, and an AI agent left open but idle doesn't keep it awake when set to **While working**. See [how MacAwake tells when an app is working](#how-macawake-tells-when-an-app-is-working).
- **Closing a MacBook's lid** puts it to sleep as usual, unless you've turned on **Keep awake with lid closed**. With that on, the Mac only stays awake with the lid closed while MacAwake is keeping it awake (for example during an event, while a watched app or command is working, in Always mode or while a timer runs). It goes back to normal as soon as MacAwake stops, and if MacAwake quits or crashes, normal sleep comes back by itself within a few minutes.
- **Don't put your Mac in a bag or sleeve** while it's awake with the lid closed: it can overheat. MacAwake pauses lid-closed mode if the Mac gets too hot, or if the battery drops to 20% (it starts again above 25% or when you plug in). While it's on, choosing **Sleep** from the Apple menu won't put the Mac to sleep.
- **New events while your Mac sleeps:** if you add an event from your phone while the Mac is asleep, MacAwake still catches it by briefly checking your calendar every 15 minutes (you can change this). An event added less than 15 minutes before it starts might be missed. See [Wake from sleep](docs/features/wake-from-sleep.md#catching-events-added-while-your-mac-sleeps).
- **Quitting MacAwake** lets your Mac sleep normally again and cancels any planned wake-up.
- **Updating:** when a new version is out, the panel shows it; click **Update** and MacAwake installs it and restarts, keeping your settings. You can also check from the **⋯** menu, or paste the install line into Terminal again. If your events stop showing afterwards, allow calendar access again. See [Updates](docs/features/updates.md).

## Contributing

Ideas and fixes are welcome. See **[Contributing](CONTRIBUTING.md)** for how to suggest a change. If you find a security problem, please report it privately as described in **[Security](SECURITY.md)**.

## Technical details

How it works under the hood, building from source, releases, signing and troubleshooting are all in the **[Technical guide](TECHNICAL.md)**.
