import SwiftUI

struct TodayView: View {
    @EnvironmentObject var store: TimetableStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    AppHeader()
                    heroCard
                        .padding(.horizontal, 16)
                        .padding(.top, 14)
                    HStack {
                        Text("TODAY'S TIMETABLE")
                            .font(.caption.bold())
                            .tracking(1.1)
                            .foregroundStyle(Theme.muted)
                        Spacer()
                        Text(DateFormatter.dayTitle.string(from: store.now))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.navy)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 20)
                    .padding(.bottom, 10)

                    if store.info.today.isEmpty {
                        Text("No classes scheduled for today.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity)
                            .padding(20)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .padding(.horizontal, 16)
                    } else {
                        VStack(spacing: 10) {
                            ForEach(store.info.today, id: \.startDate) { inst in
                                PeriodRow(inst: inst, isCurrent: store.info.current?.startDate == inst.startDate)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    Spacer(minLength: 24)
                }
            }
            .background(Theme.paper)
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var heroCard: some View {
        let info = store.info
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                if info.current != nil {
                    Circle().fill(Color(red: 0.2, green: 0.83, blue: 0.51)).frame(width: 8, height: 8)
                    Text(info.current?.period.type.isBreak == true ? "ON BREAK" : "IN SESSION")
                        .font(.caption2.bold()).tracking(1.2)
                        .foregroundStyle(Theme.goldLight)
                } else {
                    Text("NO CLASS IN SESSION")
                        .font(.caption2.bold()).tracking(1.2)
                        .foregroundStyle(Theme.goldLight)
                }
                Spacer()
                Text(DateFormatter.clock.string(from: store.now))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.8))
                    .monospacedDigit()
            }

            if let cur = info.current {
                Text(SubjectCatalog.displayName(for: cur.period))
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .padding(.top, 12)
                Text("\(cur.period.code) · \(DateFormatter.time.string(from: cur.startDate)) – \(DateFormatter.time.string(from: cur.endDate))")
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.85))
                    .padding(.top, 4)
                if !SubjectCatalog.fullFaculty(for: cur.period).isEmpty || !cur.period.room.isEmpty {
                    Text([SubjectCatalog.fullFaculty(for: cur.period), cur.period.room.isEmpty ? "" : "Room \(cur.period.room)"].filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.7))
                        .padding(.top, 2)
                }
                Text(countdownString(until: cur.endDate, from: store.now))
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                    .padding(.top, 14)
                Text("until period ends at \(DateFormatter.time.string(from: cur.endDate))")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.75))
                ProgressView(value: progress(for: cur))
                    .tint(Theme.gold)
                    .background(Color.white.opacity(0.2))
                    .padding(.top, 10)
            } else {
                Text("—")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .padding(.top, 12)
                if let next = info.next {
                    Text("Next: \(SubjectCatalog.displayName(for: next.period))")
                        .font(.subheadline)
                        .foregroundStyle(Color.white.opacity(0.85))
                        .padding(.top, 4)
                    Text("\(DateFormatter.time.string(from: next.startDate)) – \(DateFormatter.time.string(from: next.endDate))")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.7))
                }
                Text("--:--")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.top, 14)
            }

            Divider().background(Color.white.opacity(0.15)).padding(.vertical, 16)

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("NEXT PERIOD")
                        .font(.caption2.bold()).tracking(1.2)
                        .foregroundStyle(Theme.goldLight)
                    if let next = info.next {
                        Text(SubjectCatalog.displayName(for: next.period))
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text("\(DateFormatter.time.string(from: next.startDate)) – \(DateFormatter.time.string(from: next.endDate))")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.75))
                    } else {
                        Text("—").foregroundStyle(.white)
                    }
                }
                Spacer()
                if let next = info.next {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(countdownString(until: next.startDate, from: store.now))
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                            .monospacedDigit()
                        Text("starts in")
                            .font(.caption2)
                            .foregroundStyle(Color.white.opacity(0.7))
                    }
                }
            }
        }
        .padding(20)
        .background(LinearGradient(colors: [Theme.navy, Theme.navy2], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.gold).frame(height: 3)
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func progress(for inst: PeriodInstance) -> Double {
        let total = inst.endDate.timeIntervalSince(inst.startDate)
        guard total > 0 else { return 0 }
        return min(1, max(0, store.now.timeIntervalSince(inst.startDate) / total))
    }
}

struct PeriodRow: View {
    let inst: PeriodInstance
    let isCurrent: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .trailing, spacing: 1) {
                Text(DateFormatter.time.string(from: inst.startDate))
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.navy)
                Text(DateFormatter.time.string(from: inst.endDate))
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
            }
            .frame(width: 62, alignment: .trailing)

            Circle()
                .fill(isCurrent ? Theme.gold : Color.white)
                .overlay(Circle().stroke(isCurrent ? Theme.navy : Color.gray.opacity(0.3), lineWidth: 2))
                .frame(width: 11, height: 11)
                .padding(.top, 6)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    HStack(spacing: 6) {
                        Circle().fill(SubjectCatalog.color(for: inst.period)).frame(width: 8, height: 8)
                        Text(inst.period.code)
                            .font(.caption2.bold())
                            .foregroundStyle(isCurrent ? Theme.goldLight : Theme.navy)
                    }
                    Spacer()
                    Text(isCurrent ? "IN SESSION" : inst.period.type.label)
                        .font(.caption2.bold())
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(isCurrent ? Theme.gold : Color.gray.opacity(0.1))
                        .foregroundStyle(isCurrent ? Theme.navy : Theme.muted)
                        .clipShape(Capsule())
                }
                Text(SubjectCatalog.displayName(for: inst.period))
                    .font(.headline)
                    .foregroundStyle(isCurrent ? .white : .primary)
                let sub = [SubjectCatalog.fullFaculty(for: inst.period), inst.period.room.isEmpty ? "" : "Room \(inst.period.room)"].filter { !$0.isEmpty }.joined(separator: " · ")
                if !sub.isEmpty {
                    Text(sub)
                        .font(.caption)
                        .foregroundStyle(isCurrent ? Color.white.opacity(0.75) : Theme.muted)
                }
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isCurrent ? Theme.navy : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(isCurrent ? Theme.navy : Color.gray.opacity(0.15), lineWidth: 1))
            .opacity(inst.period.type.isBreak && !isCurrent ? 0.75 : 1)
        }
    }
}
