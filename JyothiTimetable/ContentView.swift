import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: TimetableStore
    @State private var selection = "today"

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $selection) {
                TodayView()
                    .tabItem { Label("Today", systemImage: "calendar") }
                    .tag("today")
                WeekView()
                    .tabItem { Label("Week", systemImage: "calendar.day.timeline.left") }
                    .tag("week")
                AssistantView()
                    .tabItem { Label("Assistant", systemImage: "message") }
                    .tag("assistant")
                MoreView()
                    .tabItem { Label("More", systemImage: "slider.horizontal.3") }
                    .tag("more")
            }
            .tint(Theme.navy)

            if store.showAlert {
                alertBanner
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.showAlert)
    }

    private var alertBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "bell.fill")
                .foregroundStyle(Theme.goldLight)
                .frame(width: 36, height: 36)
                .background(Color.white.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 3) {
                Text(store.alertTitle).font(.headline).foregroundStyle(.white)
                Text(store.alertBody).font(.subheadline).foregroundStyle(Color.white.opacity(0.85))
            }
            Spacer()
            Button { store.dismissAlert() } label: {
                Image(systemName: "xmark")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(Color.white.opacity(0.15))
                    .clipShape(Circle())
            }
        }
        .padding(14)
        .background(Theme.navy)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 16)
                .stroke(Theme.gold, lineWidth: 0)
                .frame(width: 4)
                .background(Theme.gold)
                .clipShape(RoundedRectangle(cornerRadius: 2))
        }
        .shadow(color: .black.opacity(0.3), radius: 16, y: 8)
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .onTapGesture { store.dismissAlert() }
    }
}

struct AppHeader: View {
    @EnvironmentObject var store: TimetableStore
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("JYOTHI ENGINEERING COLLEGE")
                        .font(.system(.caption, design: .serif, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(Theme.navy)
                    Text("Department of Artificial Intelligence & Data Science\nCheruthuruthy, Thrissur, Kerala")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(DateFormatter.clock.string(from: store.now))
                        .font(.title3.bold())
                        .foregroundStyle(Theme.navy)
                        .monospacedDigit()
                    Text(DateFormatter.dayTitle.string(from: store.now))
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
            }
            HStack(spacing: 6) {
                Label("IV Semester · AD B", systemImage: "circle.fill")
                    .font(.caption2.bold())
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Color.white)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.gray.opacity(0.2)))
                Text("Room WAB 407")
                    .font(.caption2.bold())
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Color(red: 0.984, green: 0.965, blue: 0.918))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color(red: 0.92, green: 0.875, blue: 0.765)))
                Text("2026–2027")
                    .font(.caption2.bold())
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Color.white)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.gray.opacity(0.2)))
            }
            .foregroundStyle(Theme.navy)
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(Theme.paper)
    }
}
