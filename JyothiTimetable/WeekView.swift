import SwiftUI

struct WeekView: View {
    @EnvironmentObject var store: TimetableStore
    @State private var selectedWeekday: Int = 2 // Monday

    private let days: [(weekday: Int, label: String)] = [
        (2, "Mon"), (3, "Tue"), (4, "Wed"), (5, "Thu"), (6, "Fri")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    AppHeader()

                    HStack(spacing: 0) {
                        summaryCell(value: "Mon–Fri", label: "School days")
                        Divider().frame(height: 36)
                        summaryCell(value: "7", label: "Periods / day")
                        Divider().frame(height: 36)
                        summaryCell(value: "9–4", label: "College hours")
                    }
                    .padding(.vertical, 12)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.gray.opacity(0.15)))
                    .padding(.horizontal, 16)
                    .padding(.top, 14)

                    Picker("Day", selection: $selectedWeekday) {
                        ForEach(days, id: \.weekday) { d in
                            Text(d.label).tag(d.weekday)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.top, 16)

                    HStack {
                        Text("TIMETABLE")
                            .font(.caption.bold()).tracking(1.1)
                            .foregroundStyle(Theme.muted)
                        Spacer()
                        Text(dayName(for: selectedWeekday))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.navy)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 18)
                    .padding(.bottom, 10)

                    let list = store.periods(forWeekday: selectedWeekday)
                    if list.isEmpty {
                        Text("No classes scheduled.")
                            .font(.subheadline).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity).padding(20)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .padding(.horizontal, 16)
                    } else {
                        // Reference date: today shifted to the selected weekday, for correct current highlighting.
                        let ref = referenceDate(for: selectedWeekday)
                        VStack(spacing: 10) {
                            ForEach(list) { period in
                                let inst = PeriodInstance(period: period, startDate: period.date(on: ref), endDate: period.endDate(on: ref), day: ref)
                                PeriodRow(inst: inst, isCurrent: store.now >= inst.startDate && store.now < inst.endDate)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    Text("Note: Friday timings differ after lunch (1:50–2:30, 2:40–3:20, 3:20–4:00). Labs and merged blocks are shown as single continuous periods.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                        .padding(.horizontal, 18)
                        .padding(.top, 14)
                    Spacer(minLength: 24)
                }
            }
            .background(Theme.paper)
            .navigationTitle("Week")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                let wd = Calendar.current.component(.weekday, from: Date())
                if (2...6).contains(wd) { selectedWeekday = wd }
            }
        }
    }

    private func summaryCell(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.headline.bold()).foregroundStyle(Theme.navy)
            Text(label).font(.caption2).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }

    private func dayName(for weekday: Int) -> String {
        let names = [1: "Sunday", 2: "Monday", 3: "Tuesday", 4: "Wednesday", 5: "Thursday", 6: "Friday", 7: "Saturday"]
        return names[weekday] ?? ""
    }

    private func referenceDate(for weekday: Int) -> Date {
        let cal = Calendar.current
        let today = Date()
        let todayWd = cal.component(.weekday, from: today)
        let diff = (weekday - todayWd + 7) % 7
        return cal.date(byAdding: .day, value: diff, to: today) ?? today
    }
}
