import EventKit
import SwiftUI
import XCTest
@testable import MacAwake

/// Panel states the screenshot demos never show: missing calendar access, updates, helper errors,
/// battery pauses and the different kinds of event.
@MainActor
final class PanelStateViewTests: XCTestCase {
    private let update = AvailableUpdate(version: "9999.0.0", zipURL: URL(string: "https://x/z")!,
                                         checksumURL: URL(string: "https://x/s")!)

    private func height(_ rig: Rig, settings: Bool = false) -> CGFloat {
        rig.defaults.set(settings, forKey: "panel.showSettings")
        let size = render(PanelView(controller: rig.controller), defaults: rig.defaults)
        XCTAssertEqual(size.width, 340)
        return size.height
    }

    private func settle() async throws { try await Task.sleep(nanoseconds: 300_000_000) }

    func testNoCalendarAccess() {
        let r = makeRig(self, calendar: false, authorization: .denied)
        XCTAssertFalse(r.controller.hasAccess)
        XCTAssertGreaterThan(height(r), 200)
    }

    func testAgendaGrowsWithEveryKindOfEvent() {
        let empty = makeRig(self)
        let full = makeRig(self)
        let now = Date()
        let day: TimeInterval = 86_400
        full.state.value.events = [
            makeEvent("Now", start: now.addingTimeInterval(-60), end: now.addingTimeInterval(600)),
            makeEvent("Tomorrow", start: now.addingTimeInterval(day), end: now.addingTimeInterval(day + 600)),
            makeEvent("Later", start: now.addingTimeInterval(3 * day), end: now.addingTimeInterval(3 * day + 600)),
            makeEvent("Holiday", start: now.addingTimeInterval(4 * day), end: now.addingTimeInterval(5 * day), allDay: true),
        ]
        full.controller.includeAllDay = true
        full.controller.refresh()
        XCTAssertEqual(full.controller.agenda.count, 4)
        XCTAssertGreaterThan(height(full), height(empty) + 80)

        // Waiting for the next event, rather than inside one.
        let waiting = makeRig(self)
        waiting.state.value.events = [makeEvent("Soon", start: now.addingTimeInterval(3600), end: now.addingTimeInterval(7200))]
        waiting.controller.refresh()
        XCTAssertNotNil(waiting.controller.nextEvent)
        XCTAssertGreaterThan(height(waiting), 200)
    }

    func testAvailableUpdateAddsACard() async throws {
        let r = makeRig(self, checkLatest: { [update] in update })
        let before = height(r)
        r.controller.checkForUpdatesNow()
        XCTAssertGreaterThan(height(r), before)          // "Checking…"
        try await settle()
        XCTAssertNotNil(r.controller.shownUpdate)
        XCTAssertGreaterThan(height(r), before + 40)
        r.controller.dismissUpdate()
        XCTAssertNil(r.controller.shownUpdate)
    }

    func testUpdateMessages() async throws {
        let upToDate = makeRig(self, checkLatest: { nil })
        let before = height(upToDate)
        upToDate.controller.checkForUpdatesNow()
        try await settle()
        XCTAssertNotNil(upToDate.controller.updateMessage)
        XCTAssertGreaterThan(height(upToDate), before)

        let failed = makeRig(self, checkLatest: { throw UpdateError("no network") })
        failed.controller.checkForUpdatesNow()
        try await settle()
        XCTAssertTrue(failed.controller.updateFailed)
        XCTAssertGreaterThan(height(failed), before)
    }

    func testSettingsWithoutAndWithHelpers() {
        let bundle = makeBundle(self, wakeVersion: 5, lidVersion: 5)
        let none = makeRig(self, bundle: bundle, device: .laptop)
        XCTAssertFalse(none.controller.wakeHelperInstalled)
        let installed = makeRig(self, helperInstalled: true, lidInstalled: true, bundle: bundle, device: .laptop)
        XCTAssertTrue(installed.controller.wakeHelperInstalled)
        XCTAssertTrue(installed.controller.lidHelperInstalled)
        XCTAssertGreaterThan(height(none, settings: true), 400)
        XCTAssertGreaterThan(height(installed, settings: true), 400)
    }

    func testHelperErrorsAreShown() {
        _ = withFakeAdmin(self, succeed: false)
        let r = makeRig(self, bundle: makeBundle(self, wakeVersion: 1, lidVersion: 1), device: .laptop)
        let before = height(r, settings: true)
        r.controller.installWakeHelper()
        r.controller.setUpLidClosed()
        XCTAssertNotNil(r.controller.wakeHelperError)
        XCTAssertNotNil(r.controller.lidHelperError)
        XCTAssertGreaterThan(height(r, settings: true), before)
    }

    func testBatteryPauseWording() {
        let powers = [
            PowerState(onBattery: true, percent: 5, hasBattery: true),
            PowerState(onBattery: true, percent: nil, hasBattery: true),
            PowerState(onBattery: true, percent: 80, hasBattery: true),
            PowerState(onBattery: true, percent: 80, hasBattery: true, lowPowerMode: true),
        ]
        for device in [DeviceKind.laptop, .desktop] {
            for (i, power) in powers.enumerated() {
                let r = makeRig(self, device: device)
                r.state.value.power = power
                r.controller.onlyWhenPluggedIn = i == 2
                r.controller.pauseInLowPowerMode = i == 3
                r.controller.startTimed(minutes: 60)
                XCTAssertGreaterThan(height(r, settings: true), 300, "\(device) \(i)")
            }
        }
    }

    func testWatchedAppsWithNothingChosenYet() {
        let r = makeRig(self)
        let off = height(r, settings: true)
        r.controller.watchAppsEnabled = true
        XCTAssertTrue(r.controller.watchedItems.isEmpty)
        let empty = height(r, settings: true)
        XCTAssertGreaterThan(empty, off)
        r.controller.addWatched([.command("xcodebuild"),
                                 WatchedItem(kind: .app, id: "com.apple.finder", name: "Finder", rule: .running)])
        XCTAssertGreaterThan(height(r, settings: true), empty)
    }
}
