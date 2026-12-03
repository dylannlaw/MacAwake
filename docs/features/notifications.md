# 🔔 Notifications

[← Back to the README](../../README.md#what-it-can-do)

MacAwake can tell you what it's about to do, even when the panel is closed. A notification appears in the top-right corner of your screen, the same way as messages from other apps, and stays in Notification Center afterwards.

<p align="center">
  <img src="../screenshots/notification.png" width="343" alt="A MacAwake notification: 'Timer ends in 5 min. Your Mac can sleep again after 17:03. Add time to keep it awake.'">
</p>

The first time MacAwake starts with this feature, macOS asks whether MacAwake may send notifications. Click **Allow**. If you clicked **Don't Allow**, you can change it later in **System Settings › Notifications › MacAwake**.

## Every notification MacAwake can show

| When | What it says | Setting |
|---|---|---|
| **A calendar event is about to start.** About 5 minutes before MacAwake starts keeping your Mac awake for it (that is, 5 minutes before the event plus your **Wake before** time). | The event's name and how soon it starts, for example "In 7 min: Team standup". Below that: its time, its calendar, its location (or meeting link) if it has one, and "Your Mac will stay awake until 9:15 AM". | Calendar events coming up |
| **A calendar event has already started** and you weren't told yet. For example, your Mac was asleep and woke up for it, the event was added at the last minute, or you switched to Calendar mode during it. | "Now: Team standup", with the same details. | Calendar events coming up |
| **An event is coming up but MacAwake is paused** by a battery setting. | The same event notification, ending with "MacAwake is paused (battery low), so your Mac may sleep." | Calendar events coming up |
| **A timer has 5 minutes left.** | "Timer ends in 5 min. Your Mac can sleep again after 3:42 PM." It has two buttons, **Add 30 Minutes** and **Add 1 Hour**, so you can keep going without opening the panel. | Timer about to end |
| **A timer has finished.** | "Timer finished. MacAwake is off. Your Mac sleeps normally again." If an AI agent's timer ran out and you had Calendar on before: "MacAwake is following your calendar again." An agent saying it's done doesn't notify you. | Timer about to end |
| **The battery is getting low** while MacAwake is keeping your Mac awake on battery. It appears at 5% above your **Stop below** limit (at 15% with the usual 10%), once each time you're on battery. | "Battery at 15%. MacAwake stops keeping your Mac awake below 10%. Plug in to keep it awake." | Battery and lid warnings |
| **MacAwake has paused** because of a battery setting: the battery is below your limit, you're unplugged with **Only when plugged in** on, or Low Power Mode is on with **Pause in Low Power Mode** on. | "MacAwake paused", with the reason and what to do, for example "Battery at 9%. Your Mac can sleep. Plug in to keep it awake." | Battery and lid warnings |
| **Lid-closed mode has paused** because the Mac is too hot or the battery is at 20% or less. | "Lid-closed mode paused", with the reason. Your Mac will sleep if the lid is closed. | Battery and lid warnings |
| **A watched app has finished.** An app or tool you chose under **Stay awake while apps are working** stopped working, and the few minutes of extra awake time have started. | "claude finished. Your Mac stays awake until 3:47 PM, then can sleep, unless it starts working again." | Watched apps finished |

On a desktop Mac connected to a UPS (a battery backup), the battery notifications talk about the UPS and mains power instead.

## The settings

Open the panel, click **Settings**, then click **Notifications** to choose which ones you get:

| Setting | Covers | Starts as |
|---|---|---|
| **Calendar events coming up** | Events about to start, or already started | On |
| **Timer about to end** | 5 minutes left, and finished | On |
| **Battery and lid warnings** | Low battery, paused, lid-closed mode paused | On |
| **Watched apps finished** | A watched app or tool stopped working | Off, because an AI agent can stop and start many times during one task |

## Good to know

- **Each notification appears once.** You get one for each event, one warning for each timer end time, and one for each reason MacAwake pauses. Adding time to a timer means you're warned again 5 minutes before the new end.
- **Calendar notifications only come in Calendar mode**, because that's the only mode where events keep your Mac awake.
- **Times are about right, not to the second.** MacAwake checks every 30 seconds, so a "5 minutes" warning can arrive up to half a minute late.
- **If MacAwake restarts during an event**, you'll be told about that event again.
- **A Focus can hide them.** With Do Not Disturb, Reduce Interruptions or another Focus on, a notification may go straight to Notification Center without appearing on screen. To see them anyway, add MacAwake to that Focus's allowed apps in **System Settings › Focus**.
- **The banner goes away after a few seconds.** If you want it to stay until you act on it, such as the one with the add-time buttons, choose the persistent (alerts) style in **System Settings › Notifications › MacAwake**.
- **No sound.** The notifications are silent banners, so they don't interrupt a call.
- **A timer that's 5 minutes or shorter** doesn't get the 5-minute warning. A timer that ended while your Mac was asleep doesn't get "Timer finished" when it wakes.
- To turn notifications off completely, turn all four settings off, or turn MacAwake off in **System Settings › Notifications**. The notification style (banners or alerts) is also chosen there.

## Related

- [Follow your calendar](calendar.md) · [Timer](timer.md) · [Protect your battery](battery.md) · [Keep running with the lid closed](lid-closed.md) · [Stay awake while apps are working](watched-apps.md) · [Settings](settings.md)
- The [Technical guide](../../TECHNICAL.md#notifications) explains how they're decided.
