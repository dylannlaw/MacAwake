import Foundation

/// A notification MacAwake shows. `id` becomes the Notification Center identifier, so a newer notice
/// with the same id (for example "Timer finished" after "Timer ends in 5 min") replaces the older one
/// instead of piling up.
struct Notice: Equatable {
    var id: String
    var title: String
    var body: String
    /// Buttons on the notification. Only the timer warning has them.
    var actions: [NoticeAction] = []
}

/// Buttons on a notice, and how much time each adds to the timer.
enum NoticeAction: String, CaseIterable {
    case add30, add60
    var title: String { self == .add30 ? "Add 30 Minutes" : "Add 1 Hour" }
    var minutes: Int { self == .add30 ? 30 : 60 }
}

/// The wording of every notice, in one place. When each one is posted is decided in
/// `AwakeController.updateNotices`; the full list is in docs/features/notifications.md.
enum Notices {
    /// An event is about to start (`minutesToStart`) or is already on (nil).
    static func event(title: String, minutesToStart: Int?, when: String, calendar: String?, location: String?,
                      until: String, pausedBy: PauseReason?, key: String) -> Notice {
        var lines = [[when, calendar ?? ""].filter { !$0.isEmpty }.joined(separator: " · ")]
        if let location, !location.isEmpty { lines.append(location) }
        lines.append(pausedBy.map { "MacAwake is paused (\($0.shortLabel)), so your Mac may sleep." }
                     ?? "Your Mac will stay awake until \(until).")
        return Notice(id: "event.\(key)", title: minutesToStart.map { "In \($0) min: \(title)" } ?? "Now: \(title)",
                      body: lines.joined(separator: "\n"))
    }

    static func timerEnding(minutesLeft: Int, at end: String) -> Notice {
        Notice(id: "timer", title: "Timer ends in \(minutesLeft) min",
               body: "Your Mac can sleep again after \(end). Add time to keep it awake.",
               actions: NoticeAction.allCases)
    }

    static let timerFinished = Notice(id: "timer", title: "Timer finished",
                                      body: "MacAwake is off. Your Mac sleeps normally again.")

    /// An agent's hold reached its limit and Calendar mode, on before it, is back.
    static let timerFinishedToCalendar = Notice(id: "timer", title: "Timer finished",
                                                body: "MacAwake is following your calendar again.")

    /// A little above the "Stop below" limit, while MacAwake is keeping the Mac awake on battery or UPS.
    static func batteryLow(percent: Int, stopBelow: Int, ups: Bool) -> Notice {
        Notice(id: "battery", title: "\(ups ? "UPS" : "Battery") at \(percent)%",
               body: "MacAwake stops keeping your Mac awake below \(stopBelow)%."
                   + (ups ? "" : " Plug in to keep it awake."))
    }

    /// A battery safeguard has stopped MacAwake keeping the Mac awake.
    static func paused(_ reason: PauseReason, ups: Bool) -> Notice {
        let power = ups ? "UPS" : "Battery"
        let fix = ups ? "Your Mac can sleep until mains power is back." : "Your Mac can sleep. Plug in to keep it awake."
        let body: String
        switch reason {
        case .batteryLow(let pct): body = (pct.map { "\(power) at \($0)%. " } ?? "\(power) is low. ") + fix
        case .onBattery: body = (ups ? "On UPS power. " : "On battery. ") + fix
        case .lowPowerMode: body = "Low Power Mode is on. Your Mac can sleep. Plug in to keep it awake."
        }
        return Notice(id: "battery", title: "MacAwake paused", body: body)
    }

    static func lidPaused(hot: Bool) -> Notice {
        Notice(id: "lid", title: "Lid-closed mode paused",
               body: hot ? "Your Mac is too hot. It will sleep if the lid is closed. Let it cool down in the open."
                         : "Battery at \(lidBatteryFloor)% or less. Your Mac will sleep if the lid is closed. Plug in to resume.")
    }

    /// A watched app or command stopped working; the grace period has started.
    static func appsFinished(_ who: String, sleepsAfter: String) -> Notice {
        Notice(id: "apps", title: "\(who) finished",
               body: "Your Mac stays awake until \(sleepsAfter), then can sleep, unless it starts working again.")
    }
}
