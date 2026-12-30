import Foundation
import Combine
import UIKit

/// One period together with its concrete start/end dates for a given day.
struct PeriodInstance {
    let period: Period
    let startDate: Date
    let endDate: Date
    let day: Date
}

struct DayInfo {
    var current: PeriodInstance?
    var next: PeriodInstance?
    var previous: PeriodInstance?
    var today: [PeriodInstance]
    var nextDayInfo: (date: Date, first: PeriodInstance)?
}

@MainActor
final class TimetableStore: ObservableObject {
    @Published var timetable: [Int: [Period]] = OfficialTimetable.byWeekday
    @Published var now: Date = Date()
    // Default value so `self` is fully initialized before init() calls
    // instance methods (Swift forbids using 'self' in init otherwise).
    @Published var info: DayInfo = DayInfo(current: nil, next: nil, previous: nil, today: [], nextDayInfo: nil)
    @Published var alertTitle: String = ""
    @Published var alertBody: String = ""
    @Published var showAlert = false

    // Settings (persisted)
    @Published var alertsEnabled: Bool = true { didSet { saveSettings() } }
    @Published var soundEnabled: Bool = true { didSet { saveSettings() } }
    @Published var remindEnabled: Bool = true { didSet { saveSettings(); reschedule() } }
    @Published var systemNotifEnabled: Bool = true { didSet { saveSettings() } }

    private var timer: Timer?
    private var lastKey: String?
    private var warnedKey: String?
    private let defaults = UserDefaults.standard
    private let timetableKey = "jyothiTimetableV3"
    private let settingsKey = "jyothiSettingsV3"

    init() {
        loadTimetable()
        loadSettings()
        info = Self.compute(timetable: timetable, now: Date())
        startTimer()
    }

    deinit { timer?.invalidate() }

    // MARK: - Persistence

    private func loadTimetable() {
        if let data = defaults.data(forKey: timetableKey),
           let decoded = try? JSONDecoder().decode([Int: [Period]].self, from: data) {
            timetable = decoded
        }
    }
    func saveTimetable() {
        if let data = try? JSONEncoder().encode(timetable) {
            defaults.set(data, forKey: timetableKey)
        }
        refresh()
        Task { await NotificationManager.shared.scheduleAll(store: self) }
    }
    func restoreOfficial() {
        timetable = OfficialTimetable.byWeekday
        saveTimetable()
    }
    private func loadSettings() {
        alertsEnabled = defaults.object(forKey: settingsKey + ".alerts") as? Bool ?? true
        soundEnabled = defaults.object(forKey: settingsKey + ".sound") as? Bool ?? true
        remindEnabled = defaults.object(forKey: settingsKey + ".remind") as? Bool ?? true
        systemNotifEnabled = defaults.object(forKey: settingsKey + ".system") as? Bool ?? true
    }
    /// Rebuilds the system notification schedule whenever settings change.
    func reschedule() {
        Task { await NotificationManager.shared.scheduleAll(store: self) }
    }

    private func saveSettings() {
        defaults.set(alertsEnabled, forKey: settingsKey + ".alerts")
        defaults.set(soundEnabled, forKey: settingsKey + ".sound")
        defaults.set(remindEnabled, forKey: settingsKey + ".remind")
        defaults.set(systemNotifEnabled, forKey: settingsKey + ".system")
    }

    // MARK: - Engine

    func periods(forWeekday weekday: Int) -> [Period] {
        (timetable[weekday] ?? []).sorted { $0.start < $1.start }
    }
    func instances(for day: Date) -> [PeriodInstance] {
        let weekday = Calendar.current.component(.weekday, from: day)
        return periods(forWeekday: weekday).map {
            PeriodInstance(period: $0, startDate: $0.date(on: day), endDate: $0.endDate(on: day), day: day)
        }
    }

    static func compute(timetable: [Int: [Period]], now: Date) -> DayInfo {
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: now)
        let list = (timetable[weekday] ?? []).sorted { $0.start < $1.start }
        let today = list.map { PeriodInstance(period: $0, startDate: $0.date(on: now), endDate: $0.endDate(on: now), day: now) }
        var current: PeriodInstance?, next: PeriodInstance?, prev: PeriodInstance?
        for inst in today {
            if now >= inst.startDate && now < inst.endDate { current = inst }
            if inst.startDate > now && next == nil { next = inst }
            if inst.endDate <= now { prev = inst }
        }
        var nextDayInfo: (Date, PeriodInstance)?
        if next == nil {
            var d = now
            for _ in 0..<8 {
                d = cal.date(byAdding: .day, value: 1, to: d) ?? d
                let wd = cal.component(.weekday, from: d)
                let dayList = (timetable[wd] ?? []).sorted { $0.start < $1.start }
                if (2...6).contains(wd), let first = dayList.first {
                    let inst = PeriodInstance(period: first, startDate: first.date(on: d), endDate: first.endDate(on: d), day: d)
                    nextDayInfo = (d, inst)
                    next = inst
                    break
                }
            }
        }
        return DayInfo(current: current, next: next, previous: prev, today: today, nextDayInfo: nextDayInfo)
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        if let timer { RunLoop.main.add(timer, forMode: .common) }
    }

    private func tick() {
        now = Date()
        info = Self.compute(timetable: timetable, now: now)
        checkTransitions()
    }
    func refresh() { tick() }

    private func key(for inst: PeriodInstance?) -> String {
        guard let inst else { return "none" }
        return "\(Calendar.current.component(.weekday, from: inst.day))|\(inst.period.start)|\(inst.period.code)"
    }

    private func checkTransitions() {
        let key = self.key(for: info.current)
        if lastKey == nil { lastKey = key; return }
        if key != lastKey {
            if let prev = info.previous, let cur = info.current {
                let ended = SubjectCatalog.displayName(for: prev.period)
                let started = SubjectCatalog.displayName(for: cur.period)
                if cur.period.type.isBreak {
                    fireAlert(title: "Period ended — break time",
                              body: "\(ended) has ended. Break until \(DateFormatter.time.string(from: cur.endDate)).")
                } else {
                    fireAlert(title: "Period ended — next: \(started)",
                              body: "\(ended) ended. Now: \(started) until \(DateFormatter.time.string(from: cur.endDate)).")
                }
            } else if let prev = info.previous, info.current == nil {
                if let next = info.next {
                    fireAlert(title: "Period ended — no class running",
                              body: "Next: \(SubjectCatalog.displayName(for: next.period)) at \(DateFormatter.time.string(from: next.startDate)).")
                } else {
                    fireAlert(title: "College day ended",
                              body: "\(SubjectCatalog.displayName(for: prev.period)) was the last period for today.")
                }
            } else if info.previous == nil, let cur = info.current {
                fireAlert(title: "Period started: \(SubjectCatalog.displayName(for: cur.period))",
                          body: "Now: \(SubjectCatalog.displayName(for: cur.period)) until \(DateFormatter.time.string(from: cur.endDate)).")
            }
            lastKey = key
            warnedKey = nil
        }
        if remindEnabled, let cur = info.current, !cur.period.type.isBreak {
            let left = cur.endDate.timeIntervalSince(now)
            let k = key
            if left <= 300 && left > 0 && warnedKey != k {
                warnedKey = k
                fireAlert(title: "5 minutes left", body: "\(SubjectCatalog.displayName(for: cur.period)) ends at \(DateFormatter.time.string(from: cur.endDate)).", toastOnly: true)
            }
        }
    }

    private func fireAlert(title: String, body: String, toastOnly: Bool = false) {
        if toastOnly {
            alertTitle = title; alertBody = body; showAlert = true
            return
        }
        if alertsEnabled {
            alertTitle = title; alertBody = body; showAlert = true
        }
        if soundEnabled {
            // Short system-style chime via notification sound is handled by scheduled
            // notifications; in-app we use a subtle haptic instead.
            let gen = UINotificationFeedbackGenerator()
            gen.notificationOccurred(.success)
        }
        // Note: no extra system notification is fired here. The period-end banner
        // was already scheduled with iOS ahead of time (see NotificationManager),
        // so firing another one would show two banners for the same period.
    }

    func dismissAlert() { showAlert = false }

    func testAlert() {
        fireAlert(title: "Test alert", body: "This is how you will be notified when a period ends.")
    }
}
