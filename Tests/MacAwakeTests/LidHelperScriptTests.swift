import XCTest

/// Runs the real `Helper/lid-helper.sh` against a fake `pmset` (through `MACAWAKE_PMSET`) in a scratch
/// folder, with a scratch lease and state file. Nothing runs as root and the real power settings and
/// `/var/db` are never touched.
final class LidHelperScriptTests: XCTestCase {
    private var dir: URL!
    private var lease: URL { dir.appendingPathComponent("lease") }
    private var state: URL { dir.appendingPathComponent("state") }
    private var calls: [String] {
        ((try? String(contentsOf: dir.appendingPathComponent("calls"), encoding: .utf8)) ?? "")
            .split(separator: "\n").map(String.init)
    }

    private static let script = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Helper/lid-helper.sh")

    /// The fake logs every call, answers `-g batt` from the `batt` file and `-g` from the `sd` file,
    /// and records `-a disablesleep N` in `sd`.
    private static let fakePmset = """
    #!/bin/sh
    D="$(dirname "$0")"
    echo "$*" >> "$D/calls"
    case "$1 $2" in
        "-g batt") cat "$D/batt" ;;
        "-g ") [ "$(cat "$D/sd")" = 1 ] && printf ' SleepDisabled\\t\\t1\\n' ;;
        "-a disablesleep") echo "$3" > "$D/sd" ;;
    esac
    exit 0
    """

    override func setUpWithError() throws {
        dir = makeTempDir(self)
        let fake = dir.appendingPathComponent("pmset")
        try Self.fakePmset.write(to: fake, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fake.path)
        try sleepDisabled(false)
        try power(ac: true)
    }

    private func sleepDisabled(_ on: Bool) throws {
        try (on ? "1\n" : "0\n").write(to: dir.appendingPathComponent("sd"), atomically: true, encoding: .utf8)
    }

    private func power(ac: Bool = false, battery percent: String? = nil) throws {
        var text = ac ? "Now drawing from 'AC Power'\n" : "Now drawing from 'Battery Power'\n"
        if let percent {
            text += " -InternalBattery-0 (id=1234567)\t\(percent); discharging; 4:31 remaining present: true\n"
        }
        try text.write(to: dir.appendingPathComponent("batt"), atomically: true, encoding: .utf8)
    }

    private func validLease() throws {
        try "\(Int(Date().timeIntervalSince1970) + 120)\n".write(to: lease, atomically: true, encoding: .utf8)
    }

    /// Runs the helper once and returns what it printed.
    @discardableResult
    private func runHelper() throws -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = [Self.script.path, lease.path, state.path]
        p.environment = ["PATH": "/usr/bin:/bin", "MACAWAKE_PMSET": dir.appendingPathComponent("pmset").path]
        let out = Pipe()
        p.standardOutput = out
        try p.run()
        p.waitUntilExit()
        XCTAssertEqual(p.terminationStatus, 0)
        return String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    }

    private var owned: Bool { FileManager.default.fileExists(atPath: state.path) }

    func testOnACAValidLeaseTurnsTheHoldOn() throws {
        try validLease()
        try runHelper()
        XCTAssertTrue(calls.contains("-a disablesleep 1"))
        XCTAssertTrue(owned)
    }

    func testOnBatteryAboveTheFloorTurnsTheHoldOn() throws {
        try power(battery: "21%")
        try validLease()
        try runHelper()
        XCTAssertTrue(calls.contains("-a disablesleep 1"))
        XCTAssertTrue(owned)
    }

    func testOnBatteryAtTheFloorAValidLeaseIsRefused() throws {
        try power(battery: "20%")
        try validLease()
        try runHelper()
        XCTAssertFalse(calls.contains("-a disablesleep 1"))
        XCTAssertFalse(owned)
    }

    func testOnBatteryWithAnUnreadableChargeAValidLeaseIsRefused() throws {
        try power(battery: nil)
        try validLease()
        try runHelper()
        XCTAssertFalse(calls.contains("-a disablesleep 1"))
        XCTAssertFalse(owned)
    }

    func testAHoldItOwnsIsReleasedWhenTheBatteryDropsEvenWithAValidLease() throws {
        try validLease()
        try runHelper()
        XCTAssertTrue(owned)

        try sleepDisabled(true)
        try power(battery: "15%")
        let out = try runHelper()
        XCTAssertTrue(calls.contains("-a disablesleep 0"))
        XCTAssertFalse(owned)
        XCTAssertTrue(out.contains("battery at 20% or less"), out)
    }

    func testABatteryHoldSetBySomethingElseIsLeftAlone() throws {
        try sleepDisabled(true)   // not ours: no state file
        try power(battery: "10%")
        try validLease()
        try runHelper()
        XCTAssertFalse(calls.contains("-a disablesleep 0"))
    }

    func testTheBatteryIsOnlyReadWhenALeaseAsksForTheHold() throws {
        try "".write(to: lease, atomically: true, encoding: .utf8)
        try runHelper()
        XCTAssertFalse(calls.contains("-g batt"))
    }
}
