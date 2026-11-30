import Foundation
import UserNotifications
import Observation
import PothosKit

/// Receives notification taps and actions. Set as delegate at launch so taps
/// that start the app are not lost.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()
    static let snoozeAction = "POTHOS_SNOOZE_15"

    /// Deep link waiting to be handled (e.g. app launched by a notification).
    var pendingLink: String?
    var onOpen: ((String) -> Void)?

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let content = response.notification.request.content
        let link = content.userInfo["deepLink"] as? String ?? DeepLink.today.url
        if response.actionIdentifier == NotificationDelegate.snoozeAction {
            let snoozed = UNMutableNotificationContent()
            snoozed.title = content.title
            snoozed.body = content.body
            snoozed.sound = .default
            snoozed.userInfo = content.userInfo
            snoozed.categoryIdentifier = content.categoryIdentifier
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 15 * 60, repeats: false)
            let request = UNNotificationRequest(identifier: response.notification.request.identifier + ".snooze", content: snoozed, trigger: trigger)
            center.add(request)
            completionHandler()
            return
        }
        DispatchQueue.main.async {
            if let onOpen = self.onOpen { onOpen(link) } else { self.pendingLink = link }
        }
        completionHandler()
    }
}

/// Schedules local notifications from the platform-independent plan.
@MainActor
@Observable
final class NotificationService {
    private(set) var status: UNAuthorizationStatus = .notDetermined
    private(set) var pendingCount = 0
    private(set) var lastError: String?
    @ObservationIgnored private var rescheduleTask: Task<Void, Never>?
    @ObservationIgnored private let center = UNUserNotificationCenter.current()

    static func registerCategories() {
        let snooze = UNNotificationAction(identifier: NotificationDelegate.snoozeAction,
                                          title: String(localized: "In 15 Minuten erinnern"), options: [])
        let ritual = UNNotificationCategory(identifier: NotificationPlanner.categoryRitual, actions: [snooze], intentIdentifiers: [], options: [])
        let general = UNNotificationCategory(identifier: NotificationPlanner.categoryGeneral, actions: [snooze], intentIdentifiers: [], options: [])
        UNUserNotificationCenter.current().setNotificationCategories([ritual, general])
    }

    func refreshStatus() async {
        let settings = await center.notificationSettings()
        status = settings.authorizationStatus
        pendingCount = await center.pendingNotificationRequests().filter { $0.identifier.hasPrefix(NotificationPlanner.prefix) }.count
    }

    /// Requests permission. Called only after the benefit was explained.
    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshStatus()
            return granted
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }

    /// Debounced re-planning after data changes.
    func scheduleReschedule(store: PothosStore) {
        rescheduleTask?.cancel()
        rescheduleTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled else { return }
            await self?.reschedule(store: store)
        }
    }

    /// Replaces all PÓTHOS notifications with the current plan (stable IDs → no duplicates).
    func reschedule(store: PothosStore) async {
        await refreshStatus()
        guard status == .authorized || status == .provisional || status == .ephemeral else { return }
        var ctx = NotificationContext(settings: store.settings)
        ctx.goals = store.goals.items
        ctx.milestones = store.milestones.items
        ctx.decisions = store.decisions.items
        ctx.knowledge = store.knowledge.items
        ctx.habits = store.habits.items
        ctx.reminders = store.reminders.items
        ctx.currentBookTitle = store.currentlyReading.first?.title
        let plan = NotificationPlanner.plan(ctx, now: Date(), calendar: .current)

        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(NotificationPlanner.prefix) && !$0.hasSuffix(".snooze") }
        center.removePendingNotificationRequests(withIdentifiers: ours)
        for item in plan {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .default
            content.categoryIdentifier = item.category
            content.threadIdentifier = item.category
            content.userInfo = ["deepLink": item.deepLink]
            let request = UNNotificationRequest(identifier: item.id, content: content, trigger: Self.trigger(for: item.trigger))
            do {
                try await center.add(request)
            } catch {
                lastError = error.localizedDescription
            }
        }
        pendingCount = plan.count
    }

    static func trigger(for trigger: PlannedNotification.Trigger) -> UNCalendarNotificationTrigger {
        var c = DateComponents()
        let repeats: Bool
        switch trigger {
        case .daily(let h, let m):
            c.hour = h; c.minute = m
            repeats = true
        case .weekly(let iso, let h, let m):
            c.weekday = PlannedNotification.appleWeekday(fromISO: iso); c.hour = h; c.minute = m
            repeats = true
        case .yearly(let month, let day, let h, let m):
            c.month = month; c.day = day; c.hour = h; c.minute = m
            repeats = true
        case .once(let day, let h, let m):
            c.year = day.year; c.month = day.month; c.day = day.day; c.hour = h; c.minute = m
            repeats = false
        }
        return UNCalendarNotificationTrigger(dateMatching: c, repeats: repeats)
    }

    /// Sends a test notification in 5 seconds.
    func sendTest() async {
        await refreshStatus()
        if status == .notDetermined { _ = await requestAuthorization() }
        let content = UNMutableNotificationContent()
        content.title = "PÓTHOS"
        content.body = String(localized: "Testbenachrichtigung: Deine Erinnerungen funktionieren.")
        content.sound = .default
        content.userInfo = ["deepLink": DeepLink.today.url]
        let request = UNNotificationRequest(identifier: NotificationPlanner.prefix + "test",
                                            content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false))
        do { try await center.add(request) } catch { lastError = error.localizedDescription }
    }

    func pendingRequests() async -> [UNNotificationRequest] {
        await center.pendingNotificationRequests().filter { $0.identifier.hasPrefix(NotificationPlanner.prefix) }
            .sorted { $0.identifier < $1.identifier }
    }
}
