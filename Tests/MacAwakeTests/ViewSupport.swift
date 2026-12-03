import AppKit
import SwiftUI
import XCTest
@testable import MacAwake

/// Lays out and draws a view in a window that is never shown, so its bodies run. `@AppStorage` uses
/// `defaults`, never the real settings. Returns the drawn size.
@MainActor
@discardableResult
func render<V: View>(_ view: V, defaults: UserDefaults, file: StaticString = #filePath, line: UInt = #line) -> CGSize {
    _ = NSApplication.shared
    let host = NSHostingView(rootView: view.defaultAppStorage(defaults))
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 340, height: 100),
                          styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    // Let preference changes, timelines and the window fitting run.
    RunLoop.main.run(until: Date().addingTimeInterval(0.15))
    host.layoutSubtreeIfNeeded()
    let size = host.fittingSize
    window.setContentSize(size)
    host.layoutSubtreeIfNeeded()
    if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
        host.cacheDisplay(in: host.bounds, to: rep)
    } else {
        XCTFail("nothing to draw", file: file, line: line)
    }
    window.contentView = nil
    window.close()
    return size
}

/// A demo controller (the screenshot states), with its own settings and scratch helper folders.
@MainActor
func makeDemo(_ test: XCTestCase, _ choice: String) -> (controller: AwakeController, defaults: UserDefaults) {
    let dir = makeTempDir(test)
    let suite = "macawake-view-tests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    test.addTeardownBlock { defaults.removePersistentDomain(forName: suite) }
    var hooks = AwakeController.TestHooks()
    hooks.demo = choice
    hooks.device = .laptop
    let controller = AwakeController(
        defaults: defaults,
        waker: WakeScheduler(requestDir: dir.appendingPathComponent("w"), daemonPlist: dir.appendingPathComponent("w.plist"),
                             helperPath: "/nope", bundle: .main),
        lid: LidScheduler(leaseDir: dir.appendingPathComponent("l"), daemonPlist: dir.appendingPathComponent("l.plist"),
                          helperPath: "/nope", statePath: "/nope", bundle: .main, readOnly: true),
        hooks: hooks)
    return (controller, defaults)
}
