import AppKit
import EventKit
import ServiceManagement
import SwiftUI

enum Mode: String, CaseIterable, Identifiable {
    case auto, alwaysOn, timed, off
    var id: String { rawValue }
    var label: String {
        switch self {
        case .auto: return "Auto — follow calendar and watched apps"
        case .alwaysOn: return "Always awake"
        case .timed: return "Awake for a set time"
        case .off: return "Off"
        }
    }
}

/// What the lid-closed keep-awake is doing, for the panel.
enum LidStatus: Equatable {
    case off            // setting off, or nothing is keeping the Mac awake
    case starting       // asked for, waiting for the helper to act
    case active         // the lid can be closed
    case pausedBattery  // on battery below the safety floor
    case pausedHot      // macOS reports the Mac is too hot
}

/// Lid-closed keep-awake never runs on battery at or below this, whatever other settings say.
let lidBatteryFloor = 20
/// …and after it pauses, waits until the battery is back above this before resuming.
let lidBatteryResume = 25

/// Choices for "Keep awake for", in minutes.
let timedDurations = [30, 60, 120, 180, 240, 360, 480, 720]

func durationLabel(minutes: Int) -> String {
    if minutes < 60 { return "\(minutes) minutes" }
    let h = minutes / 60
    return h == 1 ? "1 hour" : "\(h) hours"
}

@MainActor
final class AwakeController: ObservableObject {
    static let shared = AwakeController()


    // MARK: - Live state

    @Published private(set) var isAwake = false
    @Published private(set) var currentEvent: EKEvent?
    @Published private(set) var awakeUntil: Date?
    @Published private(set) var nextEvent: EKEvent?
    @Published private(set) var hasAccess = false
    @Published private(set) var calendars: [EKCalendar] = []
    @Published private(set) var scheduledWake: Date?
    /// Ongoing and upcoming events (up to 4), for the panel's agenda.
    @Published private(set) var agenda: [EKEvent] = []
    /// When the current timer started, for the progress ring.
    @Published private(set) var timedStart: Date? {
        didSet { defaults.set(timedStart?.timeIntervalSince1970, forKey: "timedStart") }
    }
    /// Watched apps/commands that are active right now.
    @Published private(set) var activeWatched: [WatchedItem] = []
    /// The ones that were active last, shown during the grace period ("claude finished").
    @Published private(set) var recentWatched: [WatchedItem] = []
    /// Set while only the grace period is keeping the Mac awake: when it ends.
    @Published private(set) var watchGraceUntil: Date?
    @Published private(set) var wakeHelperInstalled = false
    /// Set while the running timer belongs to `macawake hold`: the mode to go to when the holds end
    /// (Calendar if that was on, otherwise Off). nil for a timer started in the panel or with `start`.
    @Published private(set) var holdReturnMode: Mode? {
        didSet { defaults.set(holdReturnMode?.rawValue, forKey: "holdReturnMode") }
    }
    /// True when only `macawake run` holds (not the mode) are keeping the Mac awake.
    @Published private(set) var heldAwake = false
    /// Names of the processes `macawake run` is holding awake for.
    @Published private(set) var heldNames: [String] = []
    @Published private(set) var wakeHelperBusy = false
    /// Shown in the panel when setting up or removing the helper didn't work.
    @Published private(set) var wakeHelperError: String?
    /// How the Mac is powered, as of the last refresh.
    @Published private(set) var powerState = PowerState()
    /// Set while the mode wants the Mac awake but a battery safeguard stops it. Drives the "Paused" UI.
    @Published private(set) var pauseReason: PauseReason?
    @Published private(set) var lidHelperInstalled = false
    @Published private(set) var lidHelperBusy = false
    @Published private(set) var lidHelperError: String?
    @Published private(set) var lidStatus: LidStatus = .off
    /// MacBook or desktop Mac, read once at launch. Decides which battery and lid settings are offered.
    let device: DeviceKind
    /// Shows "Keep awake with lid closed": MacBooks only, plus previews of a lid status.
    @Published private(set) var showsLidSetting = false
    /// Which battery settings the panel shows: always on a MacBook, on a desktop only while a UPS is attached.
    var batterySettings: BatterySettingsStyle? { BatterySettingsStyle.for(device, power: powerState) }
    /// An installed helper is older than the one in this app.
    @Published private(set) var helpersNeedUpdate = false
    /// A newer MacAwake on GitHub, from the last check.
    @Published private(set) var availableUpdate: AvailableUpdate?
    /// Checking for, downloading or installing an update.
    @Published private(set) var updateBusy = false
    /// What the update is doing ("Downloading…"), a result ("MacAwake is up to date.") or an error.
    @Published private(set) var updateMessage: String?
    @Published private(set) var updateFailed = false
    /// "Later" hides the notice for this version; a newer one shows it again.
    @Published private(set) var dismissedUpdateVersion: String? {
        didSet { defaults.set(dismissedUpdateVersion, forKey: "dismissedUpdateVersion") }
    }

    // MARK: - Settings (persisted in UserDefaults)

    @Published var mode: Mode {
        didSet {
            // The latest choice wins: unless MacAwake itself is moving the mode along (a timer or hold
            // ending, a hold starting), changing it drops every hold.
            if !keepingHolds { dropHolds() }
            keepingHolds = false
            if mode != .timed { timedUntil = nil; timedStart = nil }
            defaults.set(mode.rawValue, forKey: "mode")
            refresh()
        }
    }
    /// When the timed mode ends. It then switches to Off, or for a hold's timer to `holdReturnMode`.
    @Published private(set) var timedUntil: Date? {
        didSet {
            defaults.set(timedUntil?.timeIntervalSince1970, forKey: "timedUntil")
            scheduleTimedExpiry()
        }
    }
    @Published var keepDisplayOn: Bool {
        didSet { defaults.set(keepDisplayOn, forKey: "keepDisplayOn"); refresh() }
    }
    @Published var includeAllDay: Bool {
        didSet { defaults.set(includeAllDay, forKey: "includeAllDay"); refresh() }
    }
    @Published var ignoreFreeEvents: Bool {
        didSet { defaults.set(ignoreFreeEvents, forKey: "ignoreFreeEvents"); refresh() }
    }
    @Published var leadMinutes: Int {
        didSet { defaults.set(leadMinutes, forKey: "leadMinutes"); refresh() }
    }
    @Published var trailMinutes: Int {
        didSet { defaults.set(trailMinutes, forKey: "trailMinutes"); refresh() }
    }
    @Published var wakeForEvents: Bool {
        didSet { defaults.set(wakeForEvents, forKey: "wakeForEvents"); refresh() }
    }
    /// While asleep, wake briefly this often (minutes) to look for new events. 0 = never.
    @Published var sleepCheckMinutes: Int {
        didSet { defaults.set(sleepCheckMinutes, forKey: "sleepCheckMinutes"); refresh() }
    }
    /// Stop keeping awake on battery below this charge (percent). 0 = never.
    @Published var batteryStopPercent: Int {
        didSet {
            defaults.set(batteryStopPercent, forKey: "batteryStopPercent")
            batteryLatched = false   // a changed limit is judged afresh, not by the old latch
            refresh()
        }
    }
    /// Keep awake only while on the power adapter.
    @Published var onlyWhenPluggedIn: Bool {
        didSet { defaults.set(onlyWhenPluggedIn, forKey: "onlyWhenPluggedIn"); refresh() }
    }
    /// Don't keep awake while Low Power Mode is on (on battery only).
    @Published var pauseInLowPowerMode: Bool {
        didSet { defaults.set(pauseInLowPowerMode, forKey: "pauseInLowPowerMode"); refresh() }
    }
    /// Keep the Mac awake with its lid closed (even on battery) while MacAwake is keeping it awake.
    /// Change it through `setLidClosedAwake(_:)` from the UI, which shows the heat warning first.
    @Published var lidClosedAwake: Bool {
        didSet { defaults.set(lidClosedAwake, forKey: "lidClosedAwake"); refresh() }
    }
    /// In Calendar mode, also stay awake while a watched app or command is working.
    @Published var watchAppsEnabled: Bool {
        didSet { defaults.set(watchAppsEnabled, forKey: "watchAppsEnabled"); refresh() }
    }
    @Published var watchedItems: [WatchedItem] {
        didSet {
            defaults.set(try? JSONEncoder().encode(watchedItems), forKey: "watchedItems")
            refresh()
        }
    }
    /// Stay awake this long after the last watched activity.
    @Published var watchGraceMinutes: Int {
        didSet { defaults.set(watchGraceMinutes, forKey: "watchGraceMinutes"); refresh() }
    }
    @Published var excludedCalendarIDs: Set<String> {
        didSet { defaults.set(Array(excludedCalendarIDs), forKey: "excludedCalendarIDs"); refresh() }
    }
    /// Look for a newer MacAwake on GitHub at launch and once a day.
    @Published var checkForUpdates: Bool {
        didSet { defaults.set(checkForUpdates, forKey: "checkForUpdates"); refresh() }
    }
    /// Notifications, by kind. See `updateNotices` and docs/features/notifications.md.
    @Published var notifyEvents: Bool {
        didSet { defaults.set(notifyEvents, forKey: "notifyEvents"); refresh() }
    }
    @Published var notifyTimer: Bool {
        didSet { defaults.set(notifyTimer, forKey: "notifyTimer"); refresh() }
    }
    /// Battery, UPS and lid-closed warnings.
    @Published var notifyBattery: Bool {
        didSet { defaults.set(notifyBattery, forKey: "notifyBattery"); refresh() }
    }
    /// A watched app or command finished. Off by default: agents can stop and start often.
    @Published var notifyApps: Bool {
        didSet { defaults.set(notifyApps, forKey: "notifyApps"); refresh() }
    }

    // MARK: - Internals

    /// `--preview-panel --demo`: sample events and settings, for screenshots. See `Demo` below.
    static let launchedAsDemo = CommandLine.arguments.contains("--preview-panel") && CommandLine.arguments.contains("--demo")

    // A demo keeps its settings apart, so it never changes the real ones.
    private let defaults: UserDefaults
    let store = EKEventStore()
    private let assertion = SleepAssertion()
    private let waker: WakeScheduler
    private let lid: LidScheduler
    private let hooks: TestHooks?
    /// True for `--preview-panel --demo`; tests can also ask for a demo state through the hooks.
    private let isDemo: Bool
    private let demoChoice: String
    private var powerWatcher: PowerSourceWatcher?
    /// Set when the lid hold paused for a low battery; cleared above `lidBatteryResume` or on power.
    private var lidBatteryLatched = false
    /// False while this user's session is switched out (fast user switching). The lid hold is machine-wide,
    /// so it's given back then: another account may be at the console with lid-closed keep-awake off.
    private(set) var sessionActive = true
    private let watcher = ProcessWatcher()
    private var lastWatchedActivity: Date?
    let holds = ProcessHolds()   // internal so tests can set a very short limit
    /// Set by `switchMode` for the one mode change it makes.
    private var keepingHolds = false
    private var timer: Timer?
    private var expiryTimer: Timer?
    private var power: SystemPower?
    private var checkInTimer: Timer?
    private var powerSource: PowerSource?
    /// What the battery safeguards say right now, whatever the mode. nil = no objection.
    private var safeguard: PauseReason?
    /// On battery the charge only falls, so once it's under the limit stay paused until power is
    /// connected, rather than flapping on noisy readings around the limit.
    private var batteryLatched = false
    private var observers: [NSObjectProtocol] = []
    /// Opts out of App Nap, which could otherwise delay the 30 s check by minutes and start events late.
    /// Idle system sleep stays allowed; the power assertions decide that.
    private var noNap: NSObjectProtocol?
    /// Demo stand-ins for what a real Mac would report: events, busy watched items, `macawake run`
    /// holds and the power source. See `Demo`.
    private var demoEvents: [EKEvent] = []
    /// Last successful update check, and the earliest time to try again after a failed one.
    private var lastUpdateCheck: Date?
    private var nextUpdateAttempt: Date?
    private var updateMessageTimer: Timer?
    /// `--preview-panel` copies (demo or not) never check for or install updates.
    private static let isPreview = CommandLine.arguments.contains("--preview-panel")
    private var demoWorking: [WatchedItem] = []
    /// Shows a notice: Notification Center in the installed app, the test hook under test, nothing in previews.
    private var notify: (Notice) -> Void = { _ in }
    private var systemNotifier: SystemNotifier?
    /// Notices already posted for events and timers, so each is posted once (in memory only).
    private var noticesSent: Set<String> = []
    /// What the last refresh saw, so a notice is posted when it changes rather than on every refresh.
    private var lastPause: PauseReason?
    private var lastLidStatus: LidStatus = .off
    private var wasInGrace = false
    /// The low-battery warning was given during this time on battery.
    private var batteryWarned = false
    private var demoHeld: [String] = []
    private var demoPower = PowerState(onBattery: false, percent: 100, hasBattery: true)

    private let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .none
        f.timeStyle = .short
        return f
    }()
    private let relativeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        f.doesRelativeDateFormatting = true   // "Today, 14:00" / "Tomorrow, 09:30"
        return f
    }()

    /// Stand-ins for the parts of the Mac the unit tests can't (or must not) touch: with them the controller
    /// runs without observers, timers, calendar permission prompts or dialogs. See `Tests/`.
    struct TestHooks {
        /// Calendar events to use. Setting it also counts as having calendar access.
        var events: ((Date) -> [EKEvent])?
        var power: () -> PowerState = { PowerState() }
        var lidBattery: () -> LidBattery = { LidBattery(hasBattery: false, onBattery: false, percent: nil) }
        var thermal: () -> ProcessInfo.ThermalState = { .nominal }
        /// Answer to the lid warning alert (replaces showing it). The alert is built either way.
        var runAlert: ((NSAlert) -> NSApplication.ModalResponse)?
        /// Calendars to read events from, instead of the system's.
        var calendars: [EKCalendar]?
        var openURL: (URL) -> Void = { _ in }
        /// Also register the system observers and timers (for the tests that post notifications).
        var observe = false
        /// Run the real start-up with this calendar permission, instead of the quiet test start.
        var authorization: EKAuthorizationStatus?
        /// Where an update would be installed, instead of the running app.
        var installDest: URL?
        /// What happens once an update is in place (really: relaunch and quit).
        var relaunch: ((URL) -> Void)?
        /// Answer to "is there a newer version?", instead of asking GitHub.
        var checkLatest: (() async throws -> AvailableUpdate?)?
        /// Pretend to be a MacBook or a desktop, instead of reading this Mac.
        var device: DeviceKind?
        /// Answer to the calendar permission request, instead of asking.
        var requestAccess: (() async throws -> Bool)?
        /// Run as the screenshot demo in this state (`calendar`, `always`, `timer`, `off`, `apps`, `run`, `hold`, `lid`, `battery`).
        var demo: String?
        /// Receives the notices, instead of Notification Center.
        var notify: ((Notice) -> Void)?
    }

    init(defaults suite: UserDefaults? = nil, waker: WakeScheduler = WakeScheduler(), lid: LidScheduler = LidScheduler(),
         hooks: TestHooks? = nil) {
        isDemo = Self.launchedAsDemo || hooks?.demo != nil
        device = hooks?.device ?? DeviceKind.current
        demoChoice = hooks?.demo ?? Demo.choice
        self.defaults = suite ?? (Self.launchedAsDemo ? UserDefaults(suiteName: Demo.suite)! : UserDefaults.standard)
        self.waker = waker
        self.lid = lid
        self.hooks = hooks
        if !isDemo, let n = hooks?.notify { notify = n }
        if isDemo { Demo.resetDefaults(choice: demoChoice, in: defaults) }
        var savedMode = Mode(rawValue: defaults.string(forKey: "mode") ?? "") ?? .auto
        // Holds don't survive a relaunch, so neither does their timer: go where it would have ended.
        if savedMode == .timed, let back = defaults.string(forKey: "holdReturnMode") {
            savedMode = back == Mode.auto.rawValue ? .auto : .off
            defaults.set(savedMode.rawValue, forKey: "mode")
        }
        defaults.removeObject(forKey: "holdReturnMode")
        let savedUntil = defaults.double(forKey: "timedUntil")
        let until = savedUntil > 0 ? Date(timeIntervalSince1970: savedUntil) : nil
        defaults.removeObject(forKey: "timedReturnMode")   // no longer used: a timer always ends in Off
        timedUntil = savedMode == .timed ? until : nil
        let savedStart = defaults.double(forKey: "timedStart")
        timedStart = (savedMode == .timed && savedStart > 0) ? Date(timeIntervalSince1970: savedStart) : nil
        // A timer with no end time can't run; turn off. An expired one is handled by refresh().
        mode = (savedMode == .timed && until == nil) ? .off : savedMode
        keepDisplayOn = defaults.object(forKey: "keepDisplayOn") as? Bool ?? true
        includeAllDay = defaults.object(forKey: "includeAllDay") as? Bool ?? false
        ignoreFreeEvents = defaults.object(forKey: "ignoreFreeEvents") as? Bool ?? false
        leadMinutes = defaults.object(forKey: "leadMinutes") as? Int ?? 2
        trailMinutes = defaults.object(forKey: "trailMinutes") as? Int ?? 0
        excludedCalendarIDs = Set(defaults.stringArray(forKey: "excludedCalendarIDs") ?? [])
        wakeForEvents = defaults.object(forKey: "wakeForEvents") as? Bool ?? true
        sleepCheckMinutes = defaults.object(forKey: "sleepCheckMinutes") as? Int ?? 15
        batteryStopPercent = defaults.object(forKey: "batteryStopPercent") as? Int ?? 10
        onlyWhenPluggedIn = defaults.object(forKey: "onlyWhenPluggedIn") as? Bool ?? false
        pauseInLowPowerMode = defaults.object(forKey: "pauseInLowPowerMode") as? Bool ?? false
        lidClosedAwake = defaults.object(forKey: "lidClosedAwake") as? Bool ?? false
        watchAppsEnabled = defaults.object(forKey: "watchAppsEnabled") as? Bool ?? false
        watchedItems = defaults.data(forKey: "watchedItems")
            .flatMap { try? JSONDecoder().decode([WatchedItem].self, from: $0) } ?? []
        watchGraceMinutes = defaults.object(forKey: "watchGraceMinutes") as? Int ?? 5
        checkForUpdates = defaults.object(forKey: "checkForUpdates") as? Bool ?? true
        notifyEvents = defaults.object(forKey: "notifyEvents") as? Bool ?? true
        notifyTimer = defaults.object(forKey: "notifyTimer") as? Bool ?? true
        notifyBattery = defaults.object(forKey: "notifyBattery") as? Bool ?? true
        notifyApps = defaults.object(forKey: "notifyApps") as? Bool ?? false
        dismissedUpdateVersion = defaults.string(forKey: "dismissedUpdateVersion")
        availableUpdate = Self.previewUpdate
        wakeHelperInstalled = waker.isHelperInstalled
        lidHelperInstalled = lid.isHelperInstalled
        // A lid status preview shows the lid setting on desktops too. The demo counts as a MacBook (`DeviceKind`).
        showsLidSetting = device.isLaptop || Self.previewLidStatus != nil
        helpersNeedUpdate = waker.helperNeedsUpdate || lid.helperNeedsUpdate

        // A demo runs beside the real app: no timers, power assertions or wake requests.
        if isDemo { startDemo(); return }
        // Under test: no observers, timers or permission prompts. The test calls `refresh()` itself.
        if let hooks, hooks.authorization == nil {
            hasAccess = hooks.events != nil
            if hooks.observe { startObserving() }
            scheduleTimedExpiry()
            return
        }

        noNap = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiatedAllowingIdleSystemSleep],
            reason: "Watching calendar events and timers"
        )
        startObserving()
        scheduleTimedExpiry()   // didSet doesn't run during init

        // Notification Center needs the real app; a `--preview-panel` copy stays quiet beside it.
        if hooks == nil && !Self.isPreview {
            let n = SystemNotifier { [weak self] action in
                Task { @MainActor in self?.handleNoticeAction(action) }
            }
            systemNotifier = n
            notify = { [weak n] in n?.post($0) }
        }

        switch hooks?.authorization ?? EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess:
            hasAccess = true
            reloadCalendars()
            refresh()
        case .notDetermined:
            requestAccess()
        default:
            hasAccess = false
            refresh()
        }
    }

    /// How often the calendar is looked at, and how long after a check-in wake before looking again.
    /// Variables only so tests needn't wait.
    nonisolated(unsafe) static var pollSeconds: TimeInterval = 30
    nonisolated(unsafe) static var checkInSeconds: TimeInterval = 40

    // MARK: - Calendar access

    func requestAccess() {
        Task {
            do {
                if let ask = hooks?.requestAccess { hasAccess = try await ask() }
                else { hasAccess = try await store.requestFullAccessToEvents() }
            } catch {
                NSLog("MacAwake: calendar access error: \(error)")
                hasAccess = false
            }
            if hasAccess { store.reset() }
            reloadCalendars()
            refresh()
        }
    }

    func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            if let hooks { hooks.openURL(url) } else { NSWorkspace.shared.open(url) }
        }
    }

    private func reloadCalendars() {
        guard hasAccess else { calendars = []; return }
        calendars = (hooks?.calendars ?? store.calendars(for: .event)).sorted { a, b in
            let bySource = (a.source?.title ?? "").localizedCaseInsensitiveCompare(b.source?.title ?? "")
            if bySource != .orderedSame { return bySource == .orderedAscending }
            return a.title.localizedCaseInsensitiveCompare(b.title) == .orderedAscending
        }
    }

    func binding(for cal: EKCalendar) -> Binding<Bool> {
        let id = cal.calendarIdentifier
        return Binding(
            get: { !self.excludedCalendarIDs.contains(id) },
            set: { on in
                if on { self.excludedCalendarIDs.remove(id) } else { self.excludedCalendarIDs.insert(id) }
            }
        )
    }

    // MARK: - Refresh triggers

    private func startObserving() {
        // A held process exited.
        holds.onChange = { [weak self] in self?.refresh() }

        // Poll every 30 s so we catch event start/end boundaries.
        timer = Timer.scheduledTimer(withTimeInterval: Self.pollSeconds, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        timer?.tolerance = 5

        // Calendar edited / synced.
        observers.append(NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged, object: store, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.reloadCalendars(); self?.refresh() }
        })

        // Mac woke from sleep — re-evaluate immediately.
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        })

        // Plugged in / unplugged, charge level, Low Power Mode.
        powerSource = PowerSource { [weak self] in
            Task { @MainActor in self?.refresh() }
        }

        // A watched app opened or quit: no need to wait for the 30 s poll.
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            observers.append(NSWorkspace.shared.notificationCenter.addObserver(
                forName: name, object: nil, queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.watchAppsEnabled, self.watchedItems.contains(where: { $0.kind == .app })
                    else { return }
                    self.refresh()
                }
            })
        }

        // Any wake, including the dark wakes our check-ins cause (which NSWorkspace doesn't report).
        power = SystemPower { [weak self] in
            Task { @MainActor in self?.handlePowerOn() }
        }

        // About to sleep — make sure the next wake is up to date.
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.willSleepNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        })

        // Quitting — don't leave a wake behind that nothing will act on, and give the lid back.
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.waker.request(nil)
                self?.lid.request(false)
            }
        })

        // Another account took the console (fast user switching), or this one came back.
        for (name, active) in [(NSWorkspace.sessionDidResignActiveNotification, false),
                               (NSWorkspace.sessionDidBecomeActiveNotification, true)] {
            observers.append(NSWorkspace.shared.notificationCenter.addObserver(
                forName: name, object: nil, queue: .main
            ) { [weak self] _ in
                Task { @MainActor in self?.setSessionActive(active) }
            })
        }

        // The lid hold pauses when the Mac gets hot or the battery runs low.
        observers.append(NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        })
        powerWatcher = PowerSourceWatcher { [weak self] in
            Task { @MainActor in self?.refresh() }
        }
    }

    /// The Mac just powered on, possibly only in a dark wake for a check-in. Keep it up for a minute,
    /// ask the calendar to sync, and look again once it has had time to. `EKEventStoreChanged` also
    /// refreshes as soon as anything new arrives; `refresh()` then schedules the next wake.
    func handlePowerOn() {
        guard followsCalendar, wakeForEvents, wakeHelperInstalled, hasAccess else { return refresh() }
        assertion.holdForCheckIn(seconds: 60)
        store.refreshSourcesIfNecessary()
        refresh()
        checkInTimer?.invalidate()
        checkInTimer = Timer.scheduledTimer(withTimeInterval: Self.checkInSeconds, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    // MARK: - Timed mode

    /// The user's own timer: keep the Mac awake for `minutes`, then switch to Off.
    func startTimed(minutes: Int) {
        dropHolds()
        timedStart = Date()
        timedUntil = Date().addingTimeInterval(Double(minutes) * 60)
        if mode == .timed { refresh() } else { mode = .timed }
    }

    /// Add time to a running timer.
    func extendTimed(minutes: Int) {
        guard mode == .timed, let until = timedUntil else { return startTimed(minutes: minutes) }
        dropHolds()
        timedUntil = max(until, Date()).addingTimeInterval(Double(minutes) * 60)
        refresh()
    }

    func stopTimed() {
        guard mode == .timed else { return }
        mode = .off
    }

    // MARK: - Holds

    /// Calendar mode is on, or a hold's timer will hand back to it.
    private var followsCalendar: Bool { mode == .auto || holdReturnMode == .auto }

    /// A change of mode MacAwake makes by itself, which leaves the holds alone.
    private func switchMode(_ m: Mode) {
        keepingHolds = true
        mode = m
    }

    private func dropHolds() {
        holds.removeAll()
        holdReturnMode = nil
    }

    /// `macawake hold <minutes>` replaces whatever the mode was with a timer that ends when the holds do.
    private func startHoldTimer() {
        if holdReturnMode == nil { holdReturnMode = mode == .auto ? .auto : .off }
        timedStart = Date()
        timedUntil = holds.timedEnd(after: Date())
        if mode == .timed { refresh() } else { switchMode(.timed) }
    }

    // MARK: - URL commands (macawake://, the CLI, Shortcuts)

    /// Runs a validated `macawake://` command. Mode commands do exactly what the panel's controls do.
    /// A hold with a time limit shows as a timer; one without (`macawake run`) leaves the mode alone.
    /// Whichever came last wins.
    func perform(_ command: URLCommand) {
        switch command {
        case .start(let minutes):
            startTimed(minutes: minutes)
        case .extend(let minutes):
            extendTimed(minutes: minutes)
            // A URL may not push a timer more than 24 h out.
            let cap = Date().addingTimeInterval(Double(URLCommand.maxMinutes) * 60)
            if let until = timedUntil, until > cap { timedUntil = cap; refresh() }
        case .stop:
            stopTimed()
        case .setMode(let m):
            mode = m
        case .hold(let pid, let minutes):
            if !holds.add(pid: pid, lifetime: minutes.map { Double($0) * 60 }) {
                NSLog("MacAwake: refused hold for pid \(pid)")
                refresh()
            } else if minutes != nil {
                startHoldTimer()
            } else {
                refresh()
            }
        case .release(let pid):
            holds.remove(pid: pid)
            refresh()
        }
    }

    private func scheduleTimedExpiry() {
        expiryTimer?.invalidate()
        expiryTimer = nil
        guard let until = timedUntil else { return }
        // Fire just after the end: a timer can fire a hair early, and refresh() would then see time left
        // and wait for the next 30 s poll.
        let t = Timer(fire: until.addingTimeInterval(0.5), interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        t.tolerance = 1
        RunLoop.main.add(t, forMode: .common)
        expiryTimer = t
    }

    // MARK: - Core logic

    func refresh() {
        let now = Date()

        holds.prune(now: now)

        // A hold's timer follows its holds: it ends when they're released, exit or reach their limit.
        if !isDemo, mode == .timed, let back = holdReturnMode {
            if let end = holds.timedEnd(after: now) {
                if end != timedUntil { timedUntil = end }
            } else {
                // Say so only if it ran to its limit; a release or an exit is the agent's own signal.
                if notifyTimer, let until = timedUntil, now >= until, now.timeIntervalSince(until) < 120 {
                    notify(back == .auto ? Notices.timerFinishedToCalendar : Notices.timerFinished)
                }
                holdReturnMode = nil
                switchMode(back)   // didSet refreshes
                return
            }
        }

        // Timer ran out (or we woke after it would have): switch to Off.
        if mode == .timed, timedUntil.map({ now >= $0 }) ?? true {
            // Say so, unless it ran out long ago (the Mac slept through the end).
            if notifyTimer, let until = timedUntil, now.timeIntervalSince(until) < 120 { notify(Notices.timerFinished) }
            switchMode(.off)   // didSet refreshes
            return
        }
        var events: [EKEvent] = []
        var active: [EKEvent] = []
        var upcoming: EKEvent?

        if hasAccess {
            events = isDemo ? demoEvents : relevantEvents(around: now)
            active = events.filter { window(for: $0).contains(now) }
            upcoming = events.first { window(for: $0).start > now }
            agenda = Array(events.filter { $0.endDate > now }.prefix(4))
        } else {
            agenda = []
        }

        // If several events overlap, stay awake until the last one ends.
        let latest = active.max { $0.endDate < $1.endDate }
        currentEvent = latest
        awakeUntil = latest.map { window(for: $0).end }
        nextEvent = upcoming

        // Watched apps and commands (Calendar mode only), with a grace period after the last activity.
        let watching = mode == .auto && watchAppsEnabled && !watchedItems.isEmpty
        let working = watching ? (isDemo ? demoWorking : watcher.active(watchedItems, now: now)) : []
        if !working.isEmpty {
            lastWatchedActivity = now
            if recentWatched != working { recentWatched = working }
        }
        if !watching { lastWatchedActivity = nil }
        let graceEnd = lastWatchedActivity.map { $0.addingTimeInterval(Double(watchGraceMinutes) * 60) }
        let watchedAwake = graceEnd.map { now < $0 } ?? false
        if activeWatched != working { activeWatched = working }
        watchGraceUntil = (watchedAwake && working.isEmpty) ? graceEnd : nil

        let modeAwake: Bool
        let modeReason: String
        switch mode {
        case .auto:
            modeAwake = latest != nil || watchedAwake
            modeReason = latest != nil
                ? "Calendar event: \(latest?.title ?? "")"
                : working.isEmpty
                    ? "MacAwake: \(recentWatched.first?.name ?? "watched app") finished, staying awake briefly"
                    : "MacAwake: \(watchedSummary(working))"
        case .alwaysOn:
            modeAwake = true
            modeReason = "MacAwake: always awake"
        case .timed:
            modeAwake = true
            modeReason = "MacAwake: awake until \(timeFormatter.string(from: timedUntil ?? now))"
        case .off:
            modeAwake = false
            modeReason = ""
        }

        // `macawake run` holds keep the Mac awake whatever the mode.
        heldNames = isDemo ? demoHeld : holds.names
        heldAwake = !modeAwake && !heldNames.isEmpty
        let shouldBeAwake = modeAwake || heldAwake
        let reason = heldAwake ? "MacAwake: while \(heldNames.joined(separator: ", ")) runs" : modeReason

        if isDemo {
            // The real safeguard rule on made-up power; the lid shows on as if its helper had acted.
            // `MACAWAKE_FAKE_POWER` overrides it (e.g. a desktop on a UPS); a desktop demo has no battery by default.
            let power = PowerSource.parseFake(ProcessInfo.processInfo.environment["MACAWAKE_FAKE_POWER"])
                ?? (device.isLaptop ? demoPower : PowerState())
            powerState = power
            pauseReason = shouldBeAwake ? evaluateSafeguards(power) : nil
            isAwake = shouldBeAwake && pauseReason == nil
            scheduledWake = followsCalendar && pauseReason == nil ? upcoming.map { window(for: $0).start } : nil
            lidStatus = lidClosedAwake && lidHelperInstalled && isAwake ? .active : .off
            return
        }

        // Battery safeguards veto keeping awake in every mode; the mode itself is left as it is.
        powerState = hooks?.power() ?? powerSource?.current() ?? PowerState()
        safeguard = evaluateSafeguards(powerState)
        pauseReason = shouldBeAwake ? safeguard : nil
        let holdAwake = shouldBeAwake && safeguard == nil

        if holdAwake {
            // An event just started. If the Mac only half-woke for it (a scheduled "dark" wake),
            // count it as user activity so the display comes on and the Mac doesn't drop back to sleep.
            // Only events do this: a watched app or a `macawake run` hold must never light the screen
            // in a check-in dark wake.
            if !isAwake && followsCalendar && latest != nil { assertion.declareUserActivity(reason: reason) }
            assertion.enable(reason: reason, keepDisplayOn: keepDisplayOn)
        } else {
            assertion.disable()
        }
        isAwake = holdAwake

        // Schedule a hardware wake for the next event, in case the Mac is asleep by then.
        let installed = waker.isHelperInstalled
        if installed != wakeHelperInstalled { wakeHelperInstalled = installed }
        let wakes = followsCalendar && wakeForEvents && wakeHelperInstalled
        let wake = wakes ? upcoming.map { window(for: $0).start } : nil
        // Also wake regularly to look for events added while asleep, if that comes sooner. Not while a
        // battery safeguard blocks: each check-in costs charge and couldn't keep the Mac awake anyway.
        let checkIn = (wakes && hasAccess && safeguard == nil) ? nextCheckIn(after: now) : nil
        waker.request([wake, checkIn].compactMap { $0 }.min())
        scheduledWake = wake

        // A battery safeguard pause releases the lid hold too: the Mac isn't being kept awake.
        updateLid(shouldBeAwake: holdAwake)

        updateNotices(now: now, events: events, wantsAwake: shouldBeAwake)
        checkForUpdatesIfDue(now: now)
    }

    // MARK: - App updates

    /// Shown in the panel: a newer version the user hasn't put off with "Later".
    var shownUpdate: AvailableUpdate? {
        guard let u = availableUpdate, u.version != dismissedUpdateVersion else { return nil }
        return u
    }

    /// Debug: `--preview-update 1.0.99` (with `--preview-panel`) shows that version as available,
    /// for screenshots. Nothing is checked or downloaded.
    private static let previewUpdate: AvailableUpdate? = {
        let a = CommandLine.arguments
        guard isPreview, let i = a.firstIndex(of: "--preview-update"), i + 1 < a.count,
              let none = URL(string: "https://github.com/\(Updater.repo)/releases")
        else { return nil }
        return AvailableUpdate(version: a[i + 1], zipURL: none, checksumURL: none)
    }()

    /// Hangs off `refresh()`: checks once after launch, then once a day. A failed check waits an hour.
    private func checkForUpdatesIfDue(now: Date) {
        guard hooks == nil, checkForUpdates, !Self.isPreview, !updateBusy, !Updater.isDevBuild || Updater.isTesting else { return }
        if let next = nextUpdateAttempt, now < next { return }
        if let last = lastUpdateCheck, now.timeIntervalSince(last) < 24 * 3600 { return }
        checkForUpdatesNow(manual: false)
    }

    /// "Check for Updates…" (manual) shows the result; the automatic check stays quiet unless it finds one.
    func checkForUpdatesNow(manual: Bool = true) {
        guard !Self.isPreview, !updateBusy else { return }
        updateBusy = true
        if manual { dismissedUpdateVersion = nil; showUpdateMessage("Checking for updates…", sticky: true) }
        Task {
            do {
                let found = try await (hooks?.checkLatest ?? Updater.checkLatest)()
                availableUpdate = found
                lastUpdateCheck = Date()
                nextUpdateAttempt = nil
                if manual {
                    showUpdateMessage(found == nil ? "MacAwake \(Updater.currentVersion) is up to date." : nil)
                }
            } catch {
                NSLog("MacAwake: update check failed: \(error.localizedDescription)")
                nextUpdateAttempt = Date().addingTimeInterval(3600)
                if manual { showUpdateMessage("Couldn't check for updates: \(error.localizedDescription)", failed: true) }
            }
            updateBusy = false
        }
    }

    /// "Later": hide the notice until a newer version comes out.
    func dismissUpdate() {
        dismissedUpdateVersion = availableUpdate?.version
        showUpdateMessage(nil)
    }

    /// Downloads, checks and installs the update, then relaunches. Asks for an administrator password
    /// only if the app's folder isn't writable.
    func installUpdate() {
        guard let update = availableUpdate, !Self.isPreview, !updateBusy else { return }
        let dest: URL
        do { dest = try hooks?.installDest ?? Updater.installedLocation() } catch {
            return showUpdateMessage(error.localizedDescription, failed: true)
        }
        updateBusy = true
        showUpdateMessage("Downloading MacAwake \(update.version)…", sticky: true)
        Task {
            var newApp: URL?
            do {
                let app = try await Updater.download(update)
                newApp = app
                showUpdateMessage("Installing…", sticky: true)
                let script = Updater.swapScript(newApp: app, dest: dest)
                let ok: Bool
                if Updater.canWriteWithoutAdmin(dest) {
                    ok = try await Updater.run("/bin/sh", ["-c", script]) == 0
                } else {
                    ok = await withCheckedContinuation { cont in
                        AdminShell.run(script, prompt: "MacAwake wants to install version \(update.version).") {
                            cont.resume(returning: $0)
                        }
                    }
                }
                Updater.cleanUp(app)
                guard ok else { throw UpdateError("Couldn't replace the app. Nothing was changed.") }
                NSLog("MacAwake: installed \(update.version), relaunching")
                if let relaunch = hooks?.relaunch { relaunch(dest) } else {
                    Updater.relaunchAfterExit(dest)
                    NSApp.terminate(nil)
                }
            } catch {
                NSLog("MacAwake: update failed: \(error.localizedDescription)")
                if let newApp { Updater.cleanUp(newApp) }
                updateBusy = false
                showUpdateMessage(error.localizedDescription, failed: true)
            }
        }
    }

    /// Sets the update line. Results clear themselves after a while; progress (sticky) stays.
    private func showUpdateMessage(_ text: String?, failed: Bool = false, sticky: Bool = false) {
        updateMessage = text
        updateFailed = failed
        updateMessageTimer?.invalidate()
        guard text != nil, !sticky else { return }
        updateMessageTimer = Timer.scheduledTimer(withTimeInterval: failed ? 20 : 8, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.updateMessage = nil; self?.updateFailed = false }
        }
    }

    // MARK: - Lid closed

    /// Decides the lid hold. Only while MacAwake is keeping the Mac awake, the setting is on, the helper
    /// is installed, and the battery and temperature allow it. The helper releases it by itself if the
    /// app stops renewing the lease.
    private func updateLid(shouldBeAwake: Bool) {
        let installed = lid.isHelperInstalled
        if installed != lidHelperInstalled { lidHelperInstalled = installed }

        let battery = lidBatteryAllows()
        let cool = thermalAllows()
        let want = sessionActive && lidClosedAwake && shouldBeAwake && installed && battery && cool
        lid.request(want)

        let status: LidStatus
        if !sessionActive || !lidClosedAwake || !shouldBeAwake || !installed { status = .off }
        else if !battery { status = .pausedBattery }
        else if !cool { status = .pausedHot }
        else { status = lid.isHoldActive ? .active : .starting }
        let shown = Self.previewLidStatus ?? status
        if shown != lidStatus { lidStatus = shown }
    }

    /// This user's session was switched out (false) or is at the console again (true). While switched out
    /// the lid lease is released at once, so the machine-wide hold can't outlive this user being here.
    func setSessionActive(_ active: Bool) {
        guard active != sessionActive else { return }
        sessionActive = active
        refresh()
    }

    /// Debug: `--preview-lid-status active|starting|battery|hot` (with `--preview-panel`) shows that
    /// status in the panel, for snapshots. It changes only what's shown, never the lease.
    private static let previewLidStatus: LidStatus? = previewLidStatus(from: CommandLine.arguments)

    static func previewLidStatus(from a: [String]) -> LidStatus? {
        guard a.contains("--preview-panel"), let i = a.firstIndex(of: "--preview-lid-status"), i + 1 < a.count
        else { return nil }
        switch a[i + 1] {
        case "active": return .active
        case "starting": return .starting
        case "battery": return .pausedBattery
        case "hot": return .pausedHot
        default: return nil
        }
    }

    /// The mandatory battery floor for the lid hold. On power: always allowed. On battery: paused at or
    /// below `lidBatteryFloor` %, and resumes only above `lidBatteryResume` %, so it doesn't flap.
    /// Swap point for the battery-safeguards change: also require its shared check here.
    private func lidBatteryAllows() -> Bool {
        let b = hooks?.lidBattery() ?? LidBattery.current()
        guard b.hasBattery, b.onBattery, let pct = b.percent else {
            lidBatteryLatched = false
            return true
        }
        if pct <= lidBatteryFloor { lidBatteryLatched = true }
        else if pct > lidBatteryResume { lidBatteryLatched = false }
        return !lidBatteryLatched
    }

    /// Pauses the lid hold while macOS reports the Mac as seriously hot.
    private func thermalAllows() -> Bool {
        switch hooks?.thermal() ?? ProcessInfo.processInfo.thermalState {
        case .serious, .critical: return false
        default: return true
        }
    }

    /// Turning the setting on shows the heat warning the first time.
    func setLidClosedAwake(_ on: Bool) {
        if on && !confirmLidWarning() { return }
        lidClosedAwake = on
    }

    /// Installs the lid helper (after the warning) and turns the setting on.
    func setUpLidClosed() {
        guard confirmLidWarning() else { return }
        lidHelperBusy = true
        lidHelperError = nil
        lid.install { [weak self] ok in
            guard let self else { return }
            self.lidHelperBusy = false
            self.lidHelperInstalled = self.lid.isHelperInstalled
            self.helpersNeedUpdate = self.waker.helperNeedsUpdate || self.lid.helperNeedsUpdate
            if ok { self.lidClosedAwake = true }
            else { self.lidHelperError = "Setup didn't finish. Try again, or check Console for details." }
            self.refresh()
        }
    }

    func uninstallLidHelper() {
        lidHelperBusy = true
        lidHelperError = nil
        lid.request(false)
        lid.uninstall { [weak self] ok in
            guard let self else { return }
            self.lidHelperBusy = false
            self.lidHelperInstalled = self.lid.isHelperInstalled
            if !ok { self.lidHelperError = "Couldn't remove the lid-closed helper." }
            self.refresh()
        }
    }

    /// Re-installs whichever helpers are older than the copies in this app.
    func updateHelpers() {
        if waker.helperNeedsUpdate { installWakeHelper() }
        if lid.helperNeedsUpdate {
            lidHelperBusy = true
            lid.install { [weak self] ok in
                guard let self else { return }
                self.lidHelperBusy = false
                if !ok { self.lidHelperError = "Couldn't update the lid-closed helper." }
                self.helpersNeedUpdate = self.waker.helperNeedsUpdate || self.lid.helperNeedsUpdate
                self.refresh()
            }
        }
    }

    /// Explains the risk once. Returns false if the user cancels.
    private func confirmLidWarning() -> Bool {
        if defaults.bool(forKey: "lidWarningAcknowledged") { return true }
        if hooks == nil { NSApp.activate(ignoringOtherApps: true) }
        let alert = NSAlert()
        alert.messageText = "Keep your Mac awake with the lid closed?"
        alert.informativeText = """
            While MacAwake is keeping your Mac awake, closing the lid won't put it to sleep, even on battery.

            Don't put your Mac in a bag or sleeve while this is on: it can overheat. MacAwake pauses this if \
            the Mac gets too hot or the battery drops to \(lidBatteryFloor)%, and your Mac sleeps normally \
            again as soon as MacAwake stops keeping it awake.
            """
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Turn On")
        alert.addButton(withTitle: "Cancel")
        guard (hooks?.runAlert ?? { $0.runModal() })(alert) == .alertFirstButtonReturn else { return false }
        defaults.set(true, forKey: "lidWarningAcknowledged")
        return true
    }

    var lidLine: String? {
        switch lidStatus {
        case .off: return nil
        case .starting: return "Turning on lid-closed mode…"
        case .active: return "Lid can be closed"
        case .pausedBattery: return "Lid-closed paused · battery low"
        case .pausedHot: return "Lid-closed paused · Mac is hot"
        }
    }

    // MARK: - Battery safeguards

    /// False when a battery safeguard says the Mac shouldn't be kept awake right now (as of the last
    /// `refresh()`). Closed-lid mode and any other keep-awake path must check this.
    var batteryAllowsAwake: Bool { safeguard == nil }

    private func evaluateSafeguards(_ p: PowerState) -> PauseReason? {
        if !p.onBattery || batteryStopPercent <= 0 {
            batteryLatched = false
        } else if let pct = p.percent, pct < batteryStopPercent {
            batteryLatched = true
        }
        return Self.pauseReason(for: p, stopPercent: batteryStopPercent, onlyPluggedIn: onlyWhenPluggedIn,
                                respectLowPowerMode: pauseInLowPowerMode, latched: batteryLatched)
    }

    /// The safeguard rule on its own, with no state: which safeguard (if any) blocks keeping awake.
    /// Plugged in, nothing blocks. On battery, a low charge (or the latch) comes first, then
    /// "only when plugged in", then Low Power Mode.
    nonisolated static func pauseReason(for p: PowerState, stopPercent: Int, onlyPluggedIn: Bool,
                                        respectLowPowerMode: Bool, latched: Bool) -> PauseReason? {
        guard p.onBattery else { return nil }
        if stopPercent > 0, latched || (p.percent.map { $0 < stopPercent } ?? false) {
            return .batteryLow(p.percent)
        }
        if onlyPluggedIn { return .onBattery }
        if respectLowPowerMode && p.lowPowerMode { return .lowPowerMode }
        return nil
    }

    /// The next check-in time on a fixed clock grid (for 15 min: :00, :15, :30, :45), at least 2 minutes
    /// away. The grid keeps the value the same between 30 s refreshes, so the helper isn't asked to
    /// reschedule every time, and the 2 minutes give it time to act before the Mac sleeps.
    private func nextCheckIn(after now: Date) -> Date? {
        guard sleepCheckMinutes > 0 else { return nil }
        let step = Double(sleepCheckMinutes * 60)
        return Date(timeIntervalSince1970: ceil((now.timeIntervalSince1970 + 120) / step) * step)
    }

    // MARK: - Notifications

    /// How long before an event's keep-awake starts, or a timer ends, to give notice.
    static let noticeLead: TimeInterval = 5 * 60
    /// Warn about the battery this many percent above the "Stop below" limit.
    static let batteryWarnMargin = 5

    /// Hangs off `refresh()`: posts each notice once, when its moment comes. What has been posted is kept
    /// in memory only, so after a relaunch an event that's still on is announced again.
    private func updateNotices(now: Date, events: [EKEvent], wantsAwake: Bool) {
        let ups = !device.isLaptop

        // Calendar: once per event, a few minutes before keeping awake for it starts, or as soon as it's
        // seen if it's already on (for example the Mac just woke for it).
        if mode == .auto && notifyEvents {
            for e in events {
                let w = window(for: e)
                guard w.end > now, w.start.timeIntervalSince(now) <= Self.noticeLead,
                      noticesSent.insert("event:\(eventKey(e))").inserted else { continue }
                notify(eventNotice(e, now: now, until: w.end))
            }
        }

        // Timer: once per end time, a few minutes before it. Not for a timer no longer than the warning.
        if mode == .timed, notifyTimer, let until = timedUntil {
            let left = until.timeIntervalSince(now)
            if left > 0, left <= Self.noticeLead, until.timeIntervalSince(timedStart ?? .distantPast) > Self.noticeLead,
               noticesSent.insert("timer:\(until.timeIntervalSince1970)").inserted {
                notify(Notices.timerEnding(minutesLeft: Int(ceil(left / 60)), at: timeFormatter.string(from: until)))
            }
        }

        // Battery: a warning a little above the limit, once each time on battery; then the pause itself.
        if !powerState.onBattery {
            batteryWarned = false
        } else if notifyBattery, wantsAwake, safeguard == nil, !batteryWarned, batteryStopPercent > 0,
                  let pct = powerState.percent, pct <= batteryStopPercent + Self.batteryWarnMargin {
            batteryWarned = true
            notify(Notices.batteryLow(percent: pct, stopBelow: batteryStopPercent, ups: ups))
        }
        // Compared by kind: the low-battery reason carries the percentage, which changes as it drains.
        if notifyBattery, let r = pauseReason, r.shortLabel != lastPause?.shortLabel { notify(Notices.paused(r, ups: ups)) }
        lastPause = pauseReason

        if notifyBattery, lidStatus != lastLidStatus, lidStatus == .pausedHot || lidStatus == .pausedBattery {
            notify(Notices.lidPaused(hot: lidStatus == .pausedHot))
        }
        lastLidStatus = lidStatus

        // A watched app stopped working: the grace period has started.
        if notifyApps, let until = watchGraceUntil, !wasInGrace {
            notify(Notices.appsFinished(finishedWho, sleepsAfter: timeFormatter.string(from: until)))
        }
        wasInGrace = watchGraceUntil != nil
    }

    private func eventNotice(_ e: EKEvent, now: Date, until: Date) -> Notice {
        let toStart = e.startDate.timeIntervalSince(now)
        let when = e.isAllDay ? "All day"
            : "\(timeFormatter.string(from: e.startDate)) – \(timeFormatter.string(from: e.endDate))"
        return Notices.event(title: e.title ?? "Event", minutesToStart: toStart > 0 ? Int(ceil(toStart / 60)) : nil,
                             when: when, calendar: e.calendar?.title, location: e.location,
                             until: timeFormatter.string(from: until), pausedBy: safeguard, key: eventKey(e))
    }

    /// Tells events apart, including unsaved ones (tests, demo) and each occurrence of a repeating event.
    private func eventKey(_ e: EKEvent) -> String {
        "\(e.eventIdentifier ?? "")|\(e.title ?? "")|\(Int(e.startDate.timeIntervalSince1970))"
    }

    /// A button on a notification: "Add 30 Minutes" or "Add 1 Hour". After the timer has ended it starts
    /// a new one.
    func handleNoticeAction(_ action: NoticeAction) {
        extendTimed(minutes: action.minutes)
    }

    // MARK: - Watched apps

    func addWatched(_ items: [WatchedItem]) {
        let new = items.filter { item in !watchedItems.contains { $0.kind == item.kind && $0.id == item.id } }
        if !new.isEmpty { watchedItems += new }
    }

    func removeWatched(_ item: WatchedItem) {
        watchedItems.removeAll { $0.kind == item.kind && $0.id == item.id }
    }

    func setRule(_ rule: WatchedItem.Rule, for item: WatchedItem) {
        guard let i = watchedItems.firstIndex(where: { $0.kind == item.kind && $0.id == item.id }) else { return }
        watchedItems[i].rule = rule
    }

    /// "claude is working", "claude and codex are working", "claude and 2 more are working".
    func watchedSummary(_ items: [WatchedItem]) -> String {
        guard let first = items.first else { return "a watched app is working" }
        let verb = items.contains { $0.rule == .working } ? "working" : "running"
        switch items.count {
        case 1: return "\(first.name) is \(verb)"
        case 2: return "\(first.name) and \(items[1].name) are \(verb)"
        default: return "\(first.name) and \(items.count - 1) more are \(verb)"
        }
    }

    /// "claude finished": shown while only the grace period keeps the Mac awake.
    var watchedFinishedLine: String? {
        guard let until = watchGraceUntil else { return nil }
        return "\(finishedWho) finished · sleeping after \(timeFormatter.string(from: until))"
    }

    /// "claude", "claude and others" or "Watched app": what just finished.
    private var finishedWho: String {
        recentWatched.first.map { recentWatched.count > 1 ? "\($0.name) and others" : $0.name } ?? "Watched app"
    }

    // MARK: - Wake helper

    func installWakeHelper() {
        guard !isDemo else { return }   // a demo never changes the real helper
        wakeHelperBusy = true
        wakeHelperError = nil
        waker.install { [weak self] ok in
            guard let self else { return }
            self.wakeHelperBusy = false
            self.wakeHelperInstalled = self.waker.isHelperInstalled
            self.helpersNeedUpdate = self.waker.helperNeedsUpdate || self.lid.helperNeedsUpdate
            if !ok { self.wakeHelperError = "Setup didn't finish. Try again, or check Console for details." }
            self.refresh()
        }
    }

    func uninstallWakeHelper() {
        guard !isDemo else { return }   // a demo never changes the real helper
        wakeHelperBusy = true
        waker.request(nil)
        wakeHelperError = nil
        waker.uninstall { [weak self] ok in
            guard let self else { return }
            self.wakeHelperBusy = false
            self.wakeHelperInstalled = self.waker.isHelperInstalled
            if !ok { self.wakeHelperError = "Couldn't remove the wake helper." }
            self.refresh()
        }
    }

    private func relevantEvents(around now: Date) -> [EKEvent] {
        if let provider = hooks?.events, hooks?.calendars == nil { return provider(now).filter(isRelevant).sorted { $0.startDate < $1.startDate } }
        let enabled = calendars.filter { !excludedCalendarIDs.contains($0.calendarIdentifier) }
        guard !enabled.isEmpty else { return [] }

        let predicate = store.predicateForEvents(
            withStart: now.addingTimeInterval(-24 * 3600),
            end: now.addingTimeInterval(7 * 24 * 3600),
            calendars: enabled
        )
        return store.events(matching: predicate)
            .filter(isRelevant)
            .sorted { $0.startDate < $1.startDate }
    }

    private func isRelevant(_ event: EKEvent) -> Bool {
        if event.status == .canceled { return false }
        if event.isAllDay && !includeAllDay { return false }
        if ignoreFreeEvents && event.availability == .free { return false }
        if let me = event.attendees?.first(where: { $0.isCurrentUser }),
           me.participantStatus == .declined {
            return false
        }
        return true
    }

    /// True while the event (with its buffers) is keeping the Mac awake.
    func isOngoing(_ event: EKEvent) -> Bool {
        window(for: event).contains(Date())
    }

    private func window(for event: EKEvent) -> DateInterval {
        let start = event.startDate.addingTimeInterval(-Double(leadMinutes) * 60)
        let end = max(start, event.endDate.addingTimeInterval(Double(trailMinutes) * 60))
        return DateInterval(start: start, end: end)
    }

    // MARK: - Launch at login

    var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            guard !isDemo else { return }
            objectWillChange.send()
            do {
                if newValue { try SMAppService.mainApp.register() }
                else { try SMAppService.mainApp.unregister() }
            } catch {
                NSLog("MacAwake: launch-at-login error: \(error)")
            }
        }
    }

    // MARK: - Menu text

    var menuBarSymbol: String {
        if pauseReason != nil { return "battery.25" }
        if heldAwake { return "cup.and.saucer.fill" }
        if mode == .off { return "moon.zzz" }
        if mode == .timed { return "hourglass" }
        return isAwake ? "cup.and.saucer.fill" : "cup.and.saucer"
    }

    /// Panel subtitle while a timer is running.
    var timerLine: String? {
        guard mode == .timed, let until = timedUntil else { return nil }
        let time = timeFormatter.string(from: until)
        guard let back = holdReturnMode else { return "Until \(time), then off." }
        let who = heldNames.count == 1 ? "\(heldNames[0]) runs" : "\(heldNames.count) commands run"
        return "While \(who), until \(time) at most. Then \(back == .auto ? "Calendar" : "off")."
    }

    /// Panel subtitle while only `macawake run` holds keep the Mac awake.
    var heldLine: String? {
        guard heldAwake else { return nil }
        return heldNames.count == 1 ? "While \(heldNames[0]) runs, then as before." : "While \(heldNames.count) commands run, then as before."
    }

    var statusLine: String {
        if let r = pauseReason { return "Paused — \(r.shortLabel)" }
        switch mode {
        case .off:
            return "Off — Mac sleeps normally"
        case .alwaysOn:
            return "Awake (manual override)"
        case .timed:
            guard let until = timedUntil else { return "Awake" }
            let left = max(0, Int(until.timeIntervalSinceNow / 60))
            let remaining = left >= 60 ? "\(left / 60)h \(left % 60)m" : "\(left)m"
            return "Awake for \(remaining) more · until \(timeFormatter.string(from: until))"
        case .auto:
            if let e = currentEvent, let until = awakeUntil {
                return "Awake — \(e.title ?? "Event") · until \(timeFormatter.string(from: until))"
            }
            if !activeWatched.isEmpty { return "Awake — \(watchedSummary(activeWatched))" }
            if let finished = watchedFinishedLine { return "Awake — \(finished)" }
            if !hasAccess { return "Needs calendar access" }
            return "Idle — no event right now"
        }
    }

    var nextLine: String? {
        guard mode == .auto, let e = nextEvent else { return nil }
        return "Next: \(e.title ?? "Event") · \(relativeFormatter.string(from: e.startDate))"
    }

    var wakeLine: String? {
        guard let w = scheduledWake else { return nil }
        return "Wakes Mac at \(relativeFormatter.string(from: w))"
    }
}

extension PauseReason {
    var shortLabel: String {
        switch self {
        case .batteryLow: return "battery low"
        case .onBattery: return "on battery"
        case .lowPowerMode: return "Low Power Mode"
        }
    }
}

// MARK: - Demo (screenshots)

/// Sample data for `--preview-panel --demo <state>`, so screenshots for the README show the same
/// made-up events on any Mac and never anyone's real calendar. States: `calendar` (default), `always`,
/// `timer`, `off`, and for single features `apps` (watched apps busy), `run` (a `macawake run` hold),
/// `hold` (an agent's `macawake hold` timer),
/// `lid` (lid-closed keep-awake on) and `battery` (paused for a low battery).
enum Demo {
    static let suite = "local.macawake.demo"

    static let choice: String = {
        let args = CommandLine.arguments
        return args.firstIndex(of: "--demo").flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } ?? "calendar"
    }()

    /// Watched items shown in the `apps` state; the first one is busy.
    static let watched: [WatchedItem] = [.command("claude"), .command("codex"), .command("xcodebuild")]

    static func resetDefaults(choice: String = Demo.choice, in d: UserDefaults = UserDefaults(suiteName: suite)!) {
        d.removePersistentDomain(forName: suite)
        let mode: Mode = ["always": .alwaysOn, "timer": .timed, "hold": .timed, "off": .off, "run": .off][choice] ?? .auto
        d.set(mode.rawValue, forKey: "mode")
        if choice == "apps" {
            d.set(true, forKey: "watchAppsEnabled")
            d.set(try? JSONEncoder().encode(watched), forKey: "watchedItems")
        }
        if choice == "lid" { d.set(true, forKey: "lidClosedAwake") }
        if mode == .timed {
            let now = Date().timeIntervalSince1970
            d.set(now - 35 * 60, forKey: "timedStart")
            d.set(now + 85 * 60, forKey: "timedUntil")
        }
    }
}

extension AwakeController {
    fileprivate func startDemo() {
        hasAccess = true
        wakeHelperInstalled = true
        lidHelperInstalled = demoChoice == "lid"
        if demoChoice == "apps" { demoWorking = [Demo.watched[0]] }
        if demoChoice == "run" || demoChoice == "hold" { demoHeld = ["claude"] }
        if demoChoice == "hold" { holdReturnMode = .auto }
        if demoChoice == "battery" { demoPower = PowerState(onBattery: true, percent: 8, hasBattery: true) }
        let work = demoCalendar("Work", red: 0.2, green: 0.5, blue: 1)
        let personal = demoCalendar("Personal", red: 0.95, green: 0.6, blue: 0.1)
        calendars = [personal, work]
        let now = Date()
        let hour = 3600.0
        demoEvents = [
            demoEvent("AI coding session", work, now.addingTimeInterval(-0.3 * hour), now.addingTimeInterval(0.7 * hour)),
            demoEvent("Team standup", work, now.addingTimeInterval(1.5 * hour), now.addingTimeInterval(1.75 * hour)),
            demoEvent("Record podcast", personal, now.addingTimeInterval(3 * hour), now.addingTimeInterval(4 * hour)),
            demoEvent("Overnight data import", work, now.addingTimeInterval(9 * hour), now.addingTimeInterval(12 * hour)),
        ]
        // Watched apps are what keeps the Mac awake in that state, not an event.
        if demoChoice == "apps" { demoEvents.removeFirst() }
        refresh()
    }

    private func demoCalendar(_ title: String, red: CGFloat, green: CGFloat, blue: CGFloat) -> EKCalendar {
        let c = EKCalendar(for: .event, eventStore: store)
        c.title = title
        c.cgColor = CGColor(red: red, green: green, blue: blue, alpha: 1)
        return c
    }

    private func demoEvent(_ title: String, _ cal: EKCalendar, _ start: Date, _ end: Date) -> EKEvent {
        let e = EKEvent(eventStore: store)
        e.title = title
        e.calendar = cal
        e.startDate = start
        e.endDate = end
        return e
    }
}
