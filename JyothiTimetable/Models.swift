import Foundation
import SwiftUI

// MARK: - Period model (Codable so edits can be saved in UserDefaults)

enum PeriodType: String, Codable, CaseIterable {
    // `breakTime` (rawValue "break") — `break` is a keyword and can't be a case name
    case theory, lab, other, breakTime = "break", lunch
    var label: String {
        switch self {
        case .theory: return "THEORY"
        case .lab: return "LAB"
        case .other: return "SESSION"
        case .breakTime: return "BREAK"
        case .lunch: return "LUNCH"
        }
    }
    var isBreak: Bool { self == .breakTime || self == .lunch }
}

struct Period: Identifiable, Codable, Equatable {
    var id = UUID()
    var start: String      // "09:00" 24-hour
    var end: String        // "09:50"
    var code: String       // "25CSZ404" or "ADS LAB / DBMS LAB"
    var faculty: String
    var room: String
    var type: PeriodType

    func date(on day: Date) -> Date {
        let parts = start.split(separator: ":").compactMap { Int($0) }
        return Calendar.current.date(bySettingHour: parts.first ?? 9,
                                     minute: parts.count > 1 ? parts[1] : 0,
                                     second: 0, of: day) ?? day
    }
    func endDate(on day: Date) -> Date {
        let parts = end.split(separator: ":").compactMap { Int($0) }
        return Calendar.current.date(bySettingHour: parts.first ?? 9, minute: parts.count > 1 ? parts[1] : 0, second: 0, of: day) ?? day
    }
}

// MARK: - Subject legend (from the official timetable photo)

struct SubjectInfo {
    let code: String
    let name: String
    let faculty: String
    let color: Color
}

enum SubjectCatalog {
    static let all: [SubjectInfo] = [
        SubjectInfo(code: "25MAT401", name: "Mathematics for Information Science – IV", faculty: "Mr. Rich K J", color: Color(red: 0.49, green: 0.23, blue: 0.93)),
        SubjectInfo(code: "25CST402", name: "Database Management Systems", faculty: "Ms. Neenu Jose / Dr. Sajitha A S", color: Color(red: 0.01, green: 0.41, blue: 0.63)),
        SubjectInfo(code: "25CST403", name: "Operating Systems", faculty: "Dr. Bineesh M / Ms. Anjali O", color: Color(red: 0.06, green: 0.46, blue: 0.43)),
        SubjectInfo(code: "25CSZ404", name: "Computer Organization and Architecture", faculty: "Dr. Sandeep C S / Mr. Shine P Xavier / Dr. Shibudas", color: Color(red: 0.71, green: 0.33, blue: 0.04)),
        SubjectInfo(code: "25ADT415", name: "Foundation of Pattern Recognition", faculty: "Dr. Gayathri V / Mr. Sreeram Potuochi", color: Color(red: 0.75, green: 0.09, blue: 0.36)),
        SubjectInfo(code: "25HUT347", name: "Engineering Ethics and Sustainable Development", faculty: "Ms. Deepa Johnson", color: Color(red: 0.28, green: 0.32, blue: 0.41)),
        SubjectInfo(code: "ADS LAB / DBMS LAB", name: "ADS Lab / DBMS Lab", faculty: "Ms. Anjali O, Ms. Leeshma O. V / Dr. Bineesh M, Ms. Neenu Jose", color: Color(red: 0.11, green: 0.31, blue: 0.85)),
        SubjectInfo(code: "PT / LIBRARY", name: "PT / Library", faculty: "Dr. Bineesh M / Dr. Gayathri V", color: Color(red: 0.40, green: 0.64, blue: 0.04)),
        SubjectInfo(code: "HONOUR / MINOR / REMEDIAL", name: "Honour / Minor / Remedial", faculty: "—", color: Color(red: 0.58, green: 0.20, blue: 0.92)),
        SubjectInfo(code: "SKILL ENHANCEMENT", name: "Skill Enhancement", faculty: "—", color: Color(red: 0.03, green: 0.57, blue: 0.70))
    ]

    static func info(for code: String) -> SubjectInfo? {
        let key = code.uppercased().components(separatedBy: "(").first?.trimmingCharacters(in: .whitespaces) ?? code
        return all.first { $0.code == key }
    }
    static func displayName(for period: Period) -> String {
        info(for: period.code)?.name ?? period.code
    }
    static func color(for period: Period) -> Color {
        info(for: period.code)?.color ?? .gray
    }
    static func fullFaculty(for period: Period) -> String {
        info(for: period.code)?.faculty ?? period.faculty
    }
}

// MARK: - Official timetable (Jyothi Engineering College, IV Sem AD B, Room WAB 407)

enum OfficialTimetable {
    static let room = "WAB 407"

    private static func p(_ start: String, _ end: String, _ code: String, _ faculty: String, _ type: PeriodType = .theory) -> Period {
        Period(start: start, end: end, code: code, faculty: faculty, room: room, type: type)
    }
    private static func brk(_ s: String, _ e: String) -> Period {
        Period(start: s, end: e, code: "SHORT BREAK", faculty: "", room: "", type: .breakTime)
    }
    private static func lunch(_ s: String, _ e: String) -> Period {
        Period(start: s, end: e, code: "LUNCH BREAK", faculty: "", room: "", type: .lunch)
    }

    /// Keys are Calendar weekday numbers: 1 = Sunday … 7 = Saturday. Mon–Fri = 2–6.
    static let byWeekday: [Int: [Period]] = [
        2: [ // Monday
            p("09:00","09:50","25CSZ404","SCS"),
            p("09:50","12:30","ADS LAB / DBMS LAB","AO, LKV / BM, NJ", .lab),
            lunch("12:30","13:20"),
            p("13:20","14:10","25HUT347","DEJ"),
            brk("14:10","14:20"),
            p("14:20","15:10","25MAT401","RIK"),
            p("15:10","16:00","25CST403","BIM (T)")
        ],
        3: [ // Tuesday
            p("09:00","09:50","25CST402","NEJ"),
            p("09:50","10:40","25ADT415","GAV / LAT"),
            brk("10:40","10:50"),
            p("10:50","11:40","25CST403","BIM"),
            p("11:40","12:30","25CSZ404","SCS"),
            lunch("12:30","13:20"),
            p("13:20","16:00","ADS LAB / DBMS LAB","AO, LKV / BM, NJ", .lab)
        ],
        4: [ // Wednesday
            p("09:00","09:50","25CSZ404","SCS"),
            p("09:50","10:40","25MAT401","RIK"),
            brk("10:40","10:50"),
            p("10:50","11:40","25CST402","NEJ"),
            p("11:40","12:30","PT / LIBRARY","BM, GV"),
            lunch("12:30","13:20"),
            p("13:20","14:10","25ADT415","GAV / LAT"),
            brk("14:10","14:20"),
            p("14:20","16:00","HONOUR / MINOR / REMEDIAL","", .other)
        ],
        5: [ // Thursday
            p("09:00","09:50","25MAT401","RIK"),
            p("09:50","10:40","25ADT415","GAV / LAT"),
            brk("10:40","10:50"),
            p("10:50","11:40","25CSZ404","SCS (R)"),
            p("11:40","12:30","25CST402","NEJ"),
            lunch("12:30","13:20"),
            p("13:20","16:00","SKILL ENHANCEMENT","", .other)
        ],
        6: [ // Friday (different afternoon timings)
            p("09:00","09:50","25CST403","BIM"),
            p("09:50","10:40","25HUT347","DEJ"),
            brk("10:40","10:50"),
            p("10:50","11:40","25CST403","BIM"),
            p("11:40","12:30","25MAT401","RIK"),
            lunch("12:30","13:50"),
            p("13:50","14:30","25ADT415","GAV / LAT"),
            brk("14:30","14:40"),
            p("14:40","15:20","25CST402","NEJ (T)"),
            p("15:20","16:00","25CSZ404","SCS")
        ],
        1: [], 7: []
    ]
}

// MARK: - Shared design tokens

enum Theme {
    static let navy = Color(red: 0.059, green: 0.125, blue: 0.251)   // #0F2040
    static let navy2 = Color(red: 0.106, green: 0.184, blue: 0.369)
    static let gold = Color(red: 0.725, green: 0.592, blue: 0.357)  // #B9975B
    static let goldLight = Color(red: 0.839, green: 0.745, blue: 0.541)
    static let paper = Color(red: 0.969, green: 0.965, blue: 0.953)
    static let muted = Color(red: 0.40, green: 0.44, blue: 0.52)
}

extension DateFormatter {
    static let time: DateFormatter = {
        let f = DateFormatter(); f.timeStyle = .short; f.dateStyle = .none; return f
    }()
    static let dayTitle: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEEE, d MMM"; return f
    }()
    static let clock: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "h:mm a"; return f
    }()
}

func countdownString(until date: Date, from now: Date = Date()) -> String {
    let s = max(0, Int(date.timeIntervalSince(now)))
    let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
    if h > 0 { return String(format: "%dh %02dm", h, m) }
    return String(format: "%02d:%02d", m, sec)
}
func longCountdown(until date: Date, from now: Date = Date()) -> String {
    let s = max(0, Int(date.timeIntervalSince(now)))
    let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
    if h > 0 { return "\(h) hour\(h > 1 ? "s" : "") \(m) min" }
    if m > 0 { return "\(m) min \(sec) sec" }
    return "\(sec) sec"
}
