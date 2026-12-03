import SwiftUI
import XCTest
@testable import MacAwake

/// Draws the panel in each demo state. These catch crashes and layout that collapses; how it looks
/// is still checked with the `--demo` snapshots.
@MainActor
final class PanelViewTests: XCTestCase {
    private let demos = ["calendar", "always", "timer", "off", "apps", "run", "hold", "lid", "battery"]

    private func panelSize(_ choice: String, settings: Bool) -> CGSize {
        let demo = makeDemo(self, choice)
        demo.defaults.set(settings, forKey: "panel.showSettings")
        return render(PanelView(controller: demo.controller), defaults: demo.defaults)
    }

    func testEveryDemoStateDraws() {
        for choice in demos {
            let size = panelSize(choice, settings: false)
            XCTAssertEqual(size.width, 340, choice)
            XCTAssertGreaterThan(size.height, 200, choice)
        }
    }

    func testOpeningSettingsMakesThePanelTaller() {
        for choice in demos {
            XCTAssertGreaterThan(panelSize(choice, settings: true).height,
                                 panelSize(choice, settings: false).height + 100, choice)
        }
    }
}
