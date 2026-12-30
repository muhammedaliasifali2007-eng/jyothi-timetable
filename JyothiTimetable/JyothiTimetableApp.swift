import SwiftUI

@main
@MainActor
struct JyothiTimetableApp: App {
    @StateObject private var store = TimetableStore()
    @ObservedObject private var notifications = NotificationManager.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .task {
                    // Ask for permission once, then hand iOS the next 7 days of alerts.
                    await notifications.bootstrap(store: store)
                }
                .onChange(of: scenePhase) { phase in
                    switch phase {
                    case .active:
                        // Covers: permission granted later in Settings,
                        // timetable edited, or the 7-day window sliding forward.
                        Task {
                            await notifications.refreshStatus()
                            await notifications.scheduleAll(store: store)
                        }
                    case .background:
                        // Re-arm the schedule on the way out, so alerts keep firing
                        // while the app is closed.
                        Task { await notifications.scheduleAll(store: store) }
                    default:
                        break
                    }
                }
        }
    }
}
