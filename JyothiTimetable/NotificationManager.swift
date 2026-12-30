import Foundation
import UserNotifications
import UIKit

/// Native iOS notifications for the timetable.
///
/// Everything here is *local* scheduling: the app hands dates to iOS up front,
/// so banners arrive even when the app is closed, backgrounded or the phone is
/// locked. No push server, no Apple Developer entitlement, and it works fine in
/// a sideloaded .ipa.
final class NotificationManager: NSObject, ObservableObject {

    static let shared = NotificationManager()

    // Observable state for the settings screen
    @Published private(set) var status: UNAuthorizationStatus = .notDetermined
    @Published private(set) var scheduledCount: Int = 0
    @Published private(set) var nextFire: Date?
    @Published private(set) var lastError: String?

    private let center = UNUserNotificationCenter.current()
    private let endPrefix = "jt.end."
    private let remindPrefix = "jt.remind."
    private let testPrefix = "jt.test."

    override init() {
        super.init()
        // THE critical line: without a delegate, iOS suppresses banners and the
        // sound while the app is open, so notifications look "broken" during testing.
        center.delegate = self
    }

    // MARK: - Permission state

    var isAuthorized: Bool {
        switch status {
        case .authorized, .provisional, .ephemeral: return true
        default: return false
        }
    }

    var statusText: String {
        switch status {
        case .authorized, .provisional, .ephemeral: return "Allowed"
        case .denied: return "Blocked in iOS Settings"
        case .notDetermined: return "Not asked yet"
        @unknown default: return "Unknown"
        }
    }

    var summaryText: String {
        guard isAuthorized else { return "System notifications are off." }
        if scheduledCount == 0 { return "Nothing scheduled yet — open the app again to refresh." }
        let formatter = DateFormatter.time
        let when = nextFire.map { formatter.string(from: $0) } ?? "—"
        return "\(scheduledCount) notifications scheduled for the next 7 days · next at \(when)"
    }

    // MARK: - Permission

    @discardableResult
    @MainActor
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshStatus()
            return granted
        } catch {
            lastError = error.localizedDescription
            await refreshStatus()
            return false
        }
    }

    @MainActor
    func refreshStatus() async {
        let settings = await center.notificationSettings()
        status = settings.authorizationStatus
    }

    /// Launch routine: ask once if needed, then build the schedule.
    @MainActor
    func bootstrap(store: TimetableStore) async {
        await refreshStatus()
        if status == .notDetermined {
            _ = await requestAuthorization()
        }
        await scheduleAll(store: store)
    }

    /// Opens this app's page in iOS Settings (for the "I tapped Don't Allow" case).
    @MainActor
    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    // MARK: - Scheduling

    /// Rebuilds every period-end + 5-minute-reminder notification for the next 7 days.
    @MainActor
    func scheduleAll(store: TimetableStore) async {
        await refreshStatus()
        await removeOwnPending()

        guard isAuthorized, store.systemNotifEnabled else {
            scheduledCount = 0
            nextFire = nil
            return
        }

        let cal = Calendar.current
        let now = Date()
        var requests: [UNNotificationRequest] = []

        for offset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)) else { continue }
            let instances = store.instances(for: day)

            for (idx, inst) in instances.enumerated() where inst.endDate > now {
                let ended = SubjectCatalog.displayName(for: inst.period)

                let nextName: String
                if idx + 1 < instances.count {
                    nextName = SubjectCatalog.displayName(for: instances[idx + 1].period)
                } else if let nd = store.info.nextDayInfo {
                    nextName = SubjectCatalog.displayName(for: nd.first.period)
                } else {
                    nextName = "End of day"
                }

                // 1 — the moment a period ends
                let content = UNMutableNotificationContent()
                content.title = "Period ended — \(ended)"
                content.body = "Next: \(nextName)"
                if store.soundEnabled { content.sound = .default }
                content.threadIdentifier = "period-end"
                content.userInfo = ["kind": "period-end"]
                let comps = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: inst.endDate)
                requests.append(
                    UNNotificationRequest(
                        identifier: endPrefix + "\(Int(inst.endDate.timeIntervalSince1970))",
                        content: content,
                        trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                    )
                )

                // 2 — five minutes before it ends (classes only, not breaks)
                if store.remindEnabled && !inst.period.type.isBreak {
                    let remindDate = inst.endDate.addingTimeInterval(-5 * 60)
                    if remindDate > now {
                        let remind = UNMutableNotificationContent()
                        remind.title = "5 minutes left"
                        remind.body = "\(ended) ends at \(DateFormatter.time.string(from: inst.endDate))."
                        if store.soundEnabled { remind.sound = .default }
                        remind.threadIdentifier = "period-reminder"
                        remind.userInfo = ["kind": "reminder"]
                        let rComps = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: remindDate)
                        requests.append(
                            UNNotificationRequest(
                                identifier: remindPrefix + "\(Int(remindDate.timeIntervalSince1970))",
                                content: remind,
                                trigger: UNCalendarNotificationTrigger(dateMatching: rComps, repeats: false)
                            )
                        )
                    }
                }
            }
        }

        var added = 0
        lastError = nil
        for request in requests {
            do {
                try await center.add(request)
                added += 1
            } catch {
                lastError = error.localizedDescription
            }
        }
        scheduledCount = added
        nextFire = await nextScheduledDate()
    }

    @MainActor
    func cancelAll() async {
        await removeOwnPending()
        scheduledCount = 0
        nextFire = nil
    }

    /// Sends a real system notification shortly from now, so you can test it
    /// without waiting for a class to end. Lock the phone to see it arrive.
    @MainActor
    func sendTest(after seconds: TimeInterval = 5) async {
        await refreshStatus()
        if status == .notDetermined { _ = await requestAuthorization() }
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "Test — notifications are working"
        content.body = "Real alerts look exactly like this when a period ends."
        content.sound = .default
        content.threadIdentifier = "test"
        content.userInfo = ["kind": "test"]

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        let request = UNNotificationRequest(
            identifier: testPrefix + "\(Int(Date().timeIntervalSince1970))",
            content: content,
            trigger: trigger
        )
        do {
            try await center.add(request)
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    // MARK: - Helpers

    private func removeOwnPending() async {
        let pending = await center.pendingNotificationRequests()
        let ids = pending.map(\.identifier).filter {
            $0.hasPrefix(endPrefix) || $0.hasPrefix(remindPrefix) || $0.hasPrefix(testPrefix)
        }
        if !ids.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    private func nextScheduledDate() async -> Date? {
        let pending = await center.pendingNotificationRequests()
        let cal = Calendar.current
        let now = Date()
        var dates: [Date] = []
        for request in pending {
            guard let trigger = request.trigger as? UNCalendarNotificationTrigger else { continue }
            if let date = cal.nextDate(after: now, matching: trigger.dateComponents, matchingPolicy: .nextTime) {
                dates.append(date)
            }
        }
        return dates.min()
    }
}

// MARK: - Foreground presentation
//
// Classic completion-handler API on purpose: it exists on every iOS 16+ device,
// so there is no availability risk. Without this, banners are silently dropped
// while the app is in the foreground.

extension NotificationManager: UNUserNotificationCenterDelegate {

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        completionHandler()
    }
}
