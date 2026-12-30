import SwiftUI

struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

struct AssistantView: View {
    @EnvironmentObject var store: TimetableStore
    @State private var messages: [ChatMessage] = []
    @State private var input = ""
    @State private var isTyping = false
    @FocusState private var focused: Bool

    private let prompts = ["What is now?", "What's next?", "Today timetable", "How much time left?", "Tomorrow", "Help"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            ForEach(messages) { msg in
                                messageRow(msg)
                                    .id(msg.id)
                            }
                            if isTyping {
                                HStack {
                                    avatar
                                    HStack(spacing: 4) {
                                        ForEach(0..<3) { i in
                                            Circle().fill(Color.gray.opacity(0.5)).frame(width: 6, height: 6)
                                                .offset(y: isTyping ? -2 : 0)
                                                .animation(.easeInOut(duration: 0.4).repeatForever(autoreverses: true).delay(Double(i) * 0.15), value: isTyping)
                                        }
                                    }
                                    .padding(12)
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: messages.count) { _ in
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(prompts, id: \.self) { p in
                            Button(p) { send(p) }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.navy)
                                .padding(.horizontal, 13).padding(.vertical, 8)
                                .background(Theme.paper)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(Color.gray.opacity(0.2)))
                        }
                    }
                    .padding(.horizontal, 14)
                }
                .padding(.vertical, 10)
                .background(Color.white)
                .overlay(alignment: .top) { Divider() }

                HStack(spacing: 9) {
                    TextField("Ask about your timetable…", text: $input, axis: .vertical)
                        .padding(.horizontal, 16).padding(.vertical, 11)
                        .background(Theme.paper)
                        .clipShape(Capsule())
                        .focused($focused)
                        .onSubmit { send(input) }
                    Button {
                        send(input)
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .font(.body)
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Theme.navy)
                            .clipShape(Circle())
                    }
                    .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.white)
            }
            .background(Theme.paper)
            .navigationTitle("Assistant")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if messages.isEmpty {
                    messages.append(ChatMessage(
                        text: "Hello. I am your timetable assistant for IV Semester AD B (Room WAB 407).\n\nYour official timetable is loaded — Mon–Fri, 9:00 AM to 4:00 PM, effective 7 December 2026.\n\nAsk me what is now or what is next. I will alert you here the moment a period ends.",
                        isUser: false))
                }
            }
        }
    }

    private var avatar: some View {
        Text("J")
            .font(.system(.body, design: .serif, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(Theme.navy)
            .clipShape(Circle())
    }

    private func messageRow(_ msg: ChatMessage) -> some View {
        HStack(alignment: .top, spacing: 9) {
            if !msg.isUser { avatar }
            Text(msg.text)
                .font(.subheadline)
                .foregroundStyle(msg.isUser ? .white : .primary)
                .padding(12)
                .background(msg.isUser ? Theme.navy : Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(msg.isUser ? Theme.navy : Color.gray.opacity(0.15)))
            if msg.isUser { Spacer(minLength: 0) }
        }
        .frame(maxWidth: .infinity, alignment: msg.isUser ? .trailing : .leading)
    }

    @MainActor
    private func send(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        input = ""
        focused = false
        messages.append(ChatMessage(text: trimmed, isUser: true))
        isTyping = true
        let reply = AssistantBrain.reply(to: trimmed, store: store)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            isTyping = false
            messages.append(ChatMessage(text: reply, isUser: false))
        }
    }
}

// MARK: - Rule-based timetable brain (ported from the web version)

enum AssistantBrain {
    @MainActor
    static func reply(to raw: String, store: TimetableStore) -> String {
        let q = raw.lowercased().trimmingCharacters(in: .whitespaces)
        let now = store.now
        let info = store.info

        if q.hasPrefix("hi") || q.hasPrefix("hello") || q.hasPrefix("hey") || q.hasPrefix("salam") {
            return "Hello. I am your timetable assistant for IV Semester AD B, Room WAB 407.\nAsk me what is now, what is next, or today's timetable. I will alert you here when a period ends."
        }
        if q.contains("help") || q.contains("what can you do") {
            return "I can help with:\n• What is now? — current period\n• What's next? — next period\n• Today timetable — full day\n• Tomorrow — tomorrow's first period\n• How much time left? — countdown\n• When does it end? — end time\n• A subject code, e.g. 25CSZ404\n\nPeriod-end alerts appear automatically while the app is open."
        }
        if q.contains("tomorrow") {
            guard let nd = info.nextDayInfo else { return "No school day found in the timetable." }
            let list = store.periods(forWeekday: Calendar.current.component(.weekday, from: nd.date))
            guard let first = list.first else { return "No classes tomorrow." }
            let name = SubjectCatalog.displayName(for: first)
            return "\(DateFormatter.dayTitle.string(from: nd.date)) — first period:\n\(name) (\(first.code)) at \(DateFormatter.time.string(from: first.date(on: nd.date))) – \(DateFormatter.time.string(from: first.endDate(on: nd.date)))\n\(SubjectCatalog.fullFaculty(for: first)) · Room \(first.room)"
        }
        if q.contains("today") && (q.contains("timetable") || q.contains("schedule") || q.contains("list") || q.contains("all") || q.contains("periods")) {
            if info.today.isEmpty { return "No classes today — weekend." }
            let lines = info.today.map { inst -> String in
                let cur = info.current?.startDate == inst.startDate
                return "\(cur ? "▶" : "•") \(SubjectCatalog.displayName(for: inst.period)) — \(DateFormatter.time.string(from: inst.startDate)) to \(DateFormatter.time.string(from: inst.endDate))"
            }.joined(separator: "\n")
            return "Today (\(DateFormatter.dayTitle.string(from: now))):\n\(lines)"
        }
        if q.contains("next") {
            guard let next = info.next else { return "No upcoming period found." }
            let isTom = info.nextDayInfo.map { $0.date != Calendar.current.startOfDay(for: now) } ?? false
            return "Next period: \(SubjectCatalog.displayName(for: next.period)) (\(next.period.code))\n\(isTom ? "Tomorrow · " : "Today · ")\(DateFormatter.time.string(from: next.startDate)) – \(DateFormatter.time.string(from: next.endDate))\nStarts in \(longCountdown(until: next.startDate, from: now))\n\(SubjectCatalog.fullFaculty(for: next.period)) · Room \(next.period.room)"
        }
        if q.contains("now") || q.contains("current") || q.contains("what period") || q.contains("what class") || q.contains("what subject") {
            if let cur = info.current {
                return "Right now: \(SubjectCatalog.displayName(for: cur.period)) (\(cur.period.code))\n\(DateFormatter.time.string(from: cur.startDate)) – \(DateFormatter.time.string(from: cur.endDate))\nEnds in \(longCountdown(until: cur.endDate, from: now))\n\(SubjectCatalog.fullFaculty(for: cur.period)) · Room \(cur.period.room)"
            }
            if let next = info.next {
                return "No class right now.\nNext: \(SubjectCatalog.displayName(for: next.period)) at \(DateFormatter.time.string(from: next.startDate)) — in \(longCountdown(until: next.startDate, from: now))."
            }
            return "No classes scheduled."
        }
        if q.contains("time left") || q.contains("how long") || q.contains("how much time") || q.contains("remaining") {
            if let cur = info.current {
                return "\(longCountdown(until: cur.endDate, from: now)) left in \(SubjectCatalog.displayName(for: cur.period)). Ends at \(DateFormatter.time.string(from: cur.endDate))."
            }
            if let next = info.next {
                return "Next period (\(SubjectCatalog.displayName(for: next.period))) starts in \(longCountdown(until: next.startDate, from: now))."
            }
            return "No upcoming period found."
        }
        if q.contains("end") || q.contains("finish") {
            if let cur = info.current {
                return "\(SubjectCatalog.displayName(for: cur.period)) ends at \(DateFormatter.time.string(from: cur.endDate)) (in \(longCountdown(until: cur.endDate, from: now))). I will alert you when it ends."
            }
            return "No period is running right now."
        }
        if q.contains("break") || q.contains("lunch") {
            guard let br = info.today.first(where: { $0.period.type.isBreak }) else { return "No break scheduled today." }
            if now >= br.startDate && now < br.endDate {
                return "You are on break now. Ends at \(DateFormatter.time.string(from: br.endDate)) (in \(longCountdown(until: br.endDate, from: now)))."
            }
            if now < br.startDate {
                return "Break today: \(DateFormatter.time.string(from: br.startDate)) – \(DateFormatter.time.string(from: br.endDate)) — in \(longCountdown(until: br.startDate, from: now))."
            }
            return "Break today was \(DateFormatter.time.string(from: br.startDate)) – \(DateFormatter.time.string(from: br.endDate)) (already over)."
        }
        if q.contains("teacher") || q.contains("faculty") || q.contains("room") || q.contains("where") {
            if let cur = info.current {
                return "Faculty: \(SubjectCatalog.fullFaculty(for: cur.period).isEmpty ? "—" : SubjectCatalog.fullFaculty(for: cur.period))\nRoom: \(cur.period.room.isEmpty ? "—" : cur.period.room)\nPeriod: \(SubjectCatalog.displayName(for: cur.period))"
            }
            return "No class right now."
        }
        if q.contains("thank") { return "You are welcome. I will keep watching the clock and alert you when the period ends." }
        if q.contains("edit") || q.contains("change") { return "Go to More → Edit timetable to change subjects, times, faculty or room. Changes save on this iPhone." }

        // Subject code lookup
        for infoItem in SubjectCatalog.all {
            if q.contains(infoItem.code.lowercased()) {
                if let p = info.today.first(where: { SubjectCatalog.info(for: $0.period.code)?.code == infoItem.code }) {
                    return "\(infoItem.name) (\(infoItem.code)) today: \(DateFormatter.time.string(from: p.startDate)) – \(DateFormatter.time.string(from: p.endDate))\n\(SubjectCatalog.fullFaculty(for: p.period)) · Room \(p.period.room)"
                }
                return "\(infoItem.name) (\(infoItem.code)) — not scheduled today.\nFaculty: \(infoItem.faculty)"
            }
        }
        return "I did not quite get that. Try:\n• What is now?\n• What's next?\n• Today timetable\n• How much time left?\nType help for all commands."
    }
}
