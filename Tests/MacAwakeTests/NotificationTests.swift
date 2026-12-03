import EventKit
import XCTest
@testable import MacAwake

@MainActor
final class NotificationTests: XCTestCase {
    private let minute = 60.0
    private func notices(_ r: Rig) -> [Notice] { r.state.value.notices }
    private func ids(_ r: Rig) -> [String] { notices(r).map(\.id) }

    private func event(_ title: String, inMinutes from: Double, lasting: Double = 30, location: String? = nil) -> EKEvent {
        let now = Date()
        let e = makeEvent(title, start: now.addingTimeInterval(from * minute), end: now.addingTimeInterval((from + lasting) * minute))
        e.location = location
        return e
    }

    // MARK: Settings

    func testDefaultsAndPersistence() {
        let r = makeRig(self)
        let c = r.controller
        XCTAssertTrue(c.notifyEvents)
        XCTAssertTrue(c.notifyTimer)
        XCTAssertTrue(c.notifyBattery)
        XCTAssertFalse(c.notifyApps)
        c.notifyEvents = false
        c.notifyTimer = false
        c.notifyBattery = false
        c.notifyApps = true
        let again = AwakeController(defaults: r.defaults, waker: r.waker, lid: r.lid, hooks: .init())
        XCTAssertFalse(again.notifyEvents)
        XCTAssertFalse(again.notifyTimer)
        XCTAssertFalse(again.notifyBattery)
        XCTAssertTrue(again.notifyApps)
    }

    // MARK: Calendar

    func testEventHeadsUpOnceWithDetails() {
        let r = makeRig(self)
        r.state.value.events = [event("Standup", inMinutes: 8, location: "Room 4")]   // keep-awake starts in 6 min
        r.controller.refresh()
        XCTAssertEqual(notices(r), [])
        r.state.value.events = [event("Standup", inMinutes: 6, location: "Room 4")]   // keep-awake starts in 4 min
        r.controller.refresh()
        XCTAssertEqual(notices(r).count, 1)
        let n = notices(r)[0]
        XCTAssertTrue(n.id.hasPrefix("event."))
        XCTAssertEqual(n.title, "In 6 min: Standup")
        let lines = n.body.components(separatedBy: "\n")
        XCTAssertEqual(lines.count, 3)
        XCTAssertTrue(lines[0].contains(" – ") && lines[0].hasSuffix(" · Test"))
        XCTAssertEqual(lines[1], "Room 4")
        XCTAssertTrue(lines[2].hasPrefix("Your Mac will stay awake until "))
        XCTAssertEqual(n.actions, [])
        // Same event: never again.
        r.controller.refresh()
        r.controller.refresh()
        XCTAssertEqual(notices(r).count, 1)
    }

    func testEventAlreadyOnIsAnnouncedAsNow() {
        let r = makeRig(self)
        r.state.value.events = [event("Import", inMinutes: -10, lasting: 60), event("Later", inMinutes: 120)]
        r.controller.refresh()
        XCTAssertEqual(notices(r).map(\.title), ["Now: Import"])
        XCTAssertFalse(notices(r)[0].body.contains("\n\n"))   // no location: no empty line
    }

    func testEachOverlappingEventGetsItsOwnNotice() {
        let r = makeRig(self)
        r.state.value.events = [event("A", inMinutes: -5), event("B", inMinutes: 3)]
        r.controller.refresh()
        XCTAssertEqual(Set(notices(r).map(\.title)), ["Now: A", "In 3 min: B"])
        XCTAssertEqual(Set(ids(r)).count, 2)
    }

    func testAllDayEvent() {
        let r = makeRig(self)
        r.controller.includeAllDay = true
        let start = Calendar.current.startOfDay(for: Date())
        r.state.value.events = [makeEvent("Holiday", start: start, end: start.addingTimeInterval(86400), allDay: true)]
        r.controller.refresh()
        XCTAssertTrue(notices(r).first?.body.hasPrefix("All day · Test") ?? false)
    }

    func testNoEventNoticesWhenOffOrNotInCalendarMode() {
        let r = makeRig(self)
        r.state.value.events = [event("Standup", inMinutes: 1)]
        r.controller.notifyEvents = false
        r.controller.mode = .alwaysOn
        r.controller.notifyEvents = true
        XCTAssertEqual(notices(r), [])
        // Back in Calendar mode with notices on: posted now.
        r.controller.mode = .auto
        XCTAssertEqual(notices(r).map(\.title), ["In 1 min: Standup"])
    }

    func testEventNoticeSaysWhenPaused() {
        let r = makeRig(self)
        r.controller.notifyBattery = false
        r.state.value.power = PowerState(onBattery: true, percent: 5, hasBattery: true)
        r.state.value.events = [event("Standup", inMinutes: 2)]
        r.controller.refresh()
        XCTAssertTrue(notices(r).first?.body.hasSuffix("MacAwake is paused (battery low), so your Mac may sleep.") ?? false)
    }

    // MARK: Timer

    private func timerRig(startedMinutesAgo: Double, endsInMinutes: Double) -> Rig {
        makeRig(self, seed: { d in
            let now = Date().timeIntervalSince1970
            d.set(Mode.timed.rawValue, forKey: "mode")
            d.set(now - startedMinutesAgo * 60, forKey: "timedStart")
            d.set(now + endsInMinutes * 60, forKey: "timedUntil")
        })
    }

    func testTimerWarningOnceWithButtons() {
        let r = timerRig(startedMinutesAgo: 25, endsInMinutes: 4)
        r.controller.refresh()
        XCTAssertEqual(notices(r).count, 1)
        let n = notices(r)[0]
        XCTAssertEqual(n.id, "timer")
        XCTAssertEqual(n.title, "Timer ends in 4 min")
        XCTAssertTrue(n.body.hasPrefix("Your Mac can sleep again after "))
        XCTAssertEqual(n.actions, [.add30, .add60])
        r.controller.refresh()
        XCTAssertEqual(notices(r).count, 1)
        // Extended: warned again before the new end, not now.
        r.controller.handleNoticeAction(.add30)
        XCTAssertEqual(notices(r).count, 1)
        XCTAssertEqual(r.controller.mode, .timed)
        XCTAssertGreaterThan(r.controller.timedUntil!.timeIntervalSinceNow, 33 * minute)
    }

    func testNoTimerWarningTooEarlyOrForAShortTimer() {
        let early = timerRig(startedMinutesAgo: 1, endsInMinutes: 20)
        early.controller.refresh()
        XCTAssertEqual(notices(early), [])
        let short = timerRig(startedMinutesAgo: 1, endsInMinutes: 3)   // 4 minutes long in all
        short.controller.refresh()
        XCTAssertEqual(notices(short), [])
        let off = timerRig(startedMinutesAgo: 25, endsInMinutes: 4)
        off.controller.notifyTimer = false
        XCTAssertEqual(notices(off), [])
    }

    func testTimerFinished() {
        let r = timerRig(startedMinutesAgo: 30, endsInMinutes: -0.1)
        r.controller.refresh()
        XCTAssertEqual(r.controller.mode, .off)
        XCTAssertEqual(notices(r), [Notices.timerFinished])
        // Slept through the end long ago, or stopped by hand: nothing to say.
        let old = timerRig(startedMinutesAgo: 120, endsInMinutes: -60)
        old.controller.refresh()
        XCTAssertEqual(old.controller.mode, .off)
        XCTAssertEqual(notices(old), [])
        let stopped = timerRig(startedMinutesAgo: 5, endsInMinutes: 25)
        stopped.controller.stopTimed()
        XCTAssertEqual(notices(stopped), [])
    }

    func testAddTimeAfterTheTimerEndedStartsOne() {
        let r = makeRig(self)
        r.controller.mode = .off
        r.controller.handleNoticeAction(.add60)
        XCTAssertEqual(r.controller.mode, .timed)
        XCTAssertEqual(r.controller.timedUntil!.timeIntervalSinceNow, 60 * minute, accuracy: 5)
    }

    // MARK: Battery and lid

    func testBatteryWarningOncePerDischarge() {
        let r = makeRig(self)
        r.controller.mode = .alwaysOn
        r.state.value.power = PowerState(onBattery: true, percent: 16, hasBattery: true)
        r.controller.refresh()
        XCTAssertEqual(notices(r), [])
        r.state.value.power.percent = 15
        r.controller.refresh()
        XCTAssertEqual(notices(r), [Notices.batteryLow(percent: 15, stopBelow: 10, ups: true)])   // the rig is a desktop
        r.state.value.power.percent = 12
        r.controller.refresh()
        XCTAssertEqual(notices(r).count, 1)
        // Plugged in, then unplugged again: a fresh warning.
        r.state.value.power.onBattery = false
        r.controller.refresh()
        r.state.value.power.onBattery = true
        r.controller.refresh()
        XCTAssertEqual(notices(r).count, 2)
    }

    func testNoBatteryWarningWhenNotKeepingAwakeOrNoLimit() {
        let r = makeRig(self)
        r.controller.mode = .off
        r.state.value.power = PowerState(onBattery: true, percent: 12, hasBattery: true)
        r.controller.refresh()   // not keeping awake: nothing to warn about
        r.controller.batteryStopPercent = 0
        r.controller.mode = .alwaysOn   // no limit: nothing to warn about
        r.controller.notifyBattery = false
        r.controller.batteryStopPercent = 10   // warnings turned off
        XCTAssertEqual(notices(r), [])
    }

    func testPausedOncePerReason() {
        let r = makeRig(self)
        r.state.value.power = PowerState(onBattery: true, percent: 8, hasBattery: true)
        r.controller.mode = .alwaysOn
        XCTAssertEqual(notices(r), [Notices.paused(.batteryLow(8), ups: true)])
        r.state.value.power.percent = 7   // same kind of pause, lower charge: no new notice
        r.controller.refresh()
        XCTAssertEqual(notices(r).count, 1)
        // Plugged in (no pause), then "only when plugged in" on battery: a new reason.
        r.state.value.power = PowerState(onBattery: false, percent: 50, hasBattery: true)
        r.controller.refresh()
        r.controller.onlyWhenPluggedIn = true
        r.state.value.power.onBattery = true
        r.controller.refresh()
        XCTAssertEqual(notices(r).last, Notices.paused(.onBattery, ups: true))
        XCTAssertEqual(notices(r).count, 2)
    }

    func testLidPausedNotices() {
        let r = makeRig(self, lidInstalled: true)
        r.state.value.lidBattery = LidBattery(hasBattery: true, onBattery: false, percent: 90)
        r.controller.mode = .alwaysOn
        r.controller.lidClosedAwake = true
        r.state.value.thermal = .serious
        r.controller.refresh()
        r.controller.refresh()
        XCTAssertEqual(notices(r), [Notices.lidPaused(hot: true)])
        r.state.value.thermal = .nominal
        r.controller.batteryStopPercent = 0
        r.state.value.lidBattery = LidBattery(hasBattery: true, onBattery: true, percent: 18)
        r.controller.refresh()
        XCTAssertEqual(notices(r).last, Notices.lidPaused(hot: false))
        XCTAssertEqual(notices(r).count, 2)
    }

    // MARK: Watched apps

    func testAppsFinishedOnlyWhenTurnedOn() {
        let r = makeRig(self)
        _ = spawn(self, "/usr/bin/yes", [])
        r.controller.watchAppsEnabled = true
        r.controller.watchedItems = [.command("yes", rule: .running)]
        r.controller.watchedItems = [.command("nothing-here-at-all", rule: .running)]
        XCTAssertNotNil(r.controller.watchGraceUntil)
        XCTAssertEqual(notices(r), [])

        let on = makeRig(self)
        on.controller.notifyApps = true
        on.controller.watchAppsEnabled = true
        on.controller.watchedItems = [.command("yes", rule: .running)]
        on.controller.watchedItems = [.command("nothing-here-at-all", rule: .running)]
        on.controller.refresh()
        XCTAssertEqual(notices(on).count, 1)
        XCTAssertEqual(notices(on)[0].id, "apps")
        XCTAssertEqual(notices(on)[0].title, "yes finished")
        XCTAssertTrue(notices(on)[0].body.hasPrefix("Your Mac stays awake until "))
    }

    // MARK: Wording

    func testWording() {
        XCTAssertEqual(Notices.event(title: "X", minutesToStart: nil, when: "9:00 – 10:00", calendar: nil, location: "",
                                     until: "10:00", pausedBy: nil, key: "k"),
                       Notice(id: "event.k", title: "Now: X", body: "9:00 – 10:00\nYour Mac will stay awake until 10:00."))
        XCTAssertEqual(Notices.batteryLow(percent: 14, stopBelow: 10, ups: false).body,
                       "MacAwake stops keeping your Mac awake below 10%. Plug in to keep it awake.")
        XCTAssertEqual(Notices.batteryLow(percent: 14, stopBelow: 10, ups: true).title, "UPS at 14%")
        XCTAssertEqual(Notices.paused(.batteryLow(8), ups: false).body, "Battery at 8%. Your Mac can sleep. Plug in to keep it awake.")
        XCTAssertEqual(Notices.paused(.batteryLow(nil), ups: true).body, "UPS is low. Your Mac can sleep until mains power is back.")
        XCTAssertEqual(Notices.paused(.onBattery, ups: false).body, "On battery. Your Mac can sleep. Plug in to keep it awake.")
        XCTAssertEqual(Notices.paused(.onBattery, ups: true).body, "On UPS power. Your Mac can sleep until mains power is back.")
        XCTAssertTrue(Notices.paused(.lowPowerMode, ups: false).body.hasPrefix("Low Power Mode is on."))
        XCTAssertTrue(Notices.lidPaused(hot: false).body.hasPrefix("Battery at 20% or less."))
        XCTAssertEqual(NoticeAction.add30.title, "Add 30 Minutes")
        XCTAssertEqual(NoticeAction.add60.title, "Add 1 Hour")
    }
}
