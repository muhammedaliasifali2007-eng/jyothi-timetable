import SwiftUI

struct EditTimetableView: View {
    @EnvironmentObject var store: TimetableStore
    @State private var selectedWeekday: Int = 2
    @Environment(\.dismiss) private var dismiss

    private let days: [(Int, String)] = [(2, "Mon"), (3, "Tue"), (4, "Wed"), (5, "Thu"), (6, "Fri")]

    var body: some View {
        Form {
            Section("Day") {
                Picker("Day", selection: $selectedWeekday) {
                    ForEach(days, id: \.0) { d in Text(d.1).tag(d.0) }
                }
                .pickerStyle(.segmented)
            }

            Section("Periods") {
                ForEach(periodsBinding) { $period in
                    NavigationLink {
                        PeriodFormView(period: $period)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(period.code) — \(SubjectCatalog.displayName(for: period))")
                                .font(.subheadline.weight(.semibold))
                            Text("\(period.start) – \(period.end) · \(period.type.label) · \(period.room)")
                                .font(.caption)
                                .foregroundStyle(Theme.muted)
                        }
                    }
                }
                .onDelete(perform: delete)
                Button {
                    store.timetable[selectedWeekday, default: []].append(
                        Period(start: "09:00", end: "09:50", code: "25CSZ404", faculty: "SCS", room: OfficialTimetable.room, type: .theory))
                    store.saveTimetable()
                } label: {
                    Label("Add period", systemImage: "plus.circle")
                }
            }

            Section {
                Text("Changes save on this iPhone only. Use Restore official in More to reload the timetable from your photo.")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
        }
        .navigationTitle("Edit timetable")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }

    private var periodsBinding: Binding<[Period]> {
        Binding(
            get: { store.periods(forWeekday: selectedWeekday) },
            set: { newValue in
                store.timetable[selectedWeekday] = newValue.sorted { $0.start < $1.start }
                store.saveTimetable()
            }
        )
    }

    private func delete(at offsets: IndexSet) {
        var list = store.periods(forWeekday: selectedWeekday)
        list.remove(atOffsets: offsets)
        store.timetable[selectedWeekday] = list
        store.saveTimetable()
    }
}

struct PeriodFormView: View {
    @Binding var period: Period
    @EnvironmentObject var store: TimetableStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section("Subject") {
                TextField("Subject code / name", text: $period.code)
                TextField("Faculty", text: $period.faculty)
                TextField("Room", text: $period.room)
            }
            Section("Time") {
                DatePicker("Start", selection: startBinding, displayedComponents: .hourAndMinute)
                DatePicker("End", selection: endBinding, displayedComponents: .hourAndMinute)
            }
            Section("Type") {
                Picker("Type", selection: $period.type) {
                    ForEach(PeriodType.allCases, id: \.self) { t in
                        Text(t.label).tag(t)
                    }
                }
            }
        }
        .navigationTitle("Period")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: period) { _ in store.saveTimetable() }
    }

    private var startBinding: Binding<Date> {
        Binding(
            get: { period.date(on: Date()) },
            set: { newValue in period.start = timeString(from: newValue) }
        )
    }
    private var endBinding: Binding<Date> {
        Binding(
            get: { period.endDate(on: Date()) },
            set: { newValue in period.end = timeString(from: newValue) }
        )
    }
    private func timeString(from date: Date) -> String {
        let cal = Calendar.current
        return String(format: "%02d:%02d", cal.component(.hour, from: date), cal.component(.minute, from: date))
    }
}
