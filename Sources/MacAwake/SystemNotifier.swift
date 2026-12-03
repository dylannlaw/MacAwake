import UserNotifications

/// Posts `Notice`s to Notification Center and reports which button was clicked.
///
/// Only the installed app creates one. `UNUserNotificationCenter` needs a real app bundle and crashes
/// without one, so tests and `--preview-panel` copies never do: tests receive the notices through
/// `AwakeController.TestHooks.notify` instead. For that reason this file is left out of the coverage
/// figure (scripts/coverage.sh); keep it to this thin wrapper and put decisions in `AwakeController`.
final class SystemNotifier: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()
    private let onAction: (NoticeAction) -> Void

    init(onAction: @escaping (NoticeAction) -> Void) {
        self.onAction = onAction
        super.init()
        center.delegate = self
        let buttons = NoticeAction.allCases.map { UNNotificationAction(identifier: $0.rawValue, title: $0.title) }
        center.setNotificationCategories([UNNotificationCategory(identifier: "actions", actions: buttons, intentIdentifiers: [])])
        center.requestAuthorization(options: [.alert]) { granted, error in
            if let error { NSLog("MacAwake: notification permission: \(error.localizedDescription)") }
            else if !granted { NSLog("MacAwake: notifications are turned off in System Settings") }
        }
    }

    func post(_ notice: Notice) {
        let content = UNMutableNotificationContent()
        content.title = notice.title
        content.body = notice.body
        if !notice.actions.isEmpty { content.categoryIdentifier = "actions" }
        center.add(UNNotificationRequest(identifier: "macawake.\(notice.id)", content: content, trigger: nil)) { error in
            if let error { NSLog("MacAwake: couldn't post a notification: \(error.localizedDescription)") }
        }
    }

    /// Show the banner even while the panel is open (the app counts as in front then).
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        if let action = NoticeAction(rawValue: response.actionIdentifier) { onAction(action) }
        completionHandler()
    }
}
