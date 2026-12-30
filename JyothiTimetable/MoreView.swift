import SwiftUI
import UserNotifications

struct MoreView: View {
    @EnvironmentObject var store: TimetableStore
    @ObservedObject private var notifications = NotificationManager.shared
    @State private var testSent = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    // Permission state — the thing that silently breaks alerts
                    HStack(spacing: 10) {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 9, height: 9)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("iOS permission: \(notifications.statusText)")
                                .font(.subheadline.weight(.semibold))
                            Text(notifications.summaryText)
                                .font(.caption)
                                .foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(.vertical, 2)

                    if !notifications.isAuthorized {
                        Button {
                            Task {
                                _ = await notifications.requestAuthorization()
                                await notifications.scheduleAll(store: store)
                            }
                        } label: {
                            Label("Enable notifications", systemImage: "bell.badge.fill")
                        }

                        if notifications.status == .denied {
                            Button {
                                notifications.openSystemSettings()
                            } label: {
                                Label("Open iOS Settings", systemImage: "gear")
                            }
                        }
                    }

                    Toggle("System notifications", isOn: $store.systemNotifEnabled)
                        .onChange(of: store.systemNotifEnabled) { enabled in
                            Task {
                                if enabled {
                                    if notifications.status == .notDetermined {
                                        _ = await notifications.requestAuthorization()
                                    }
                                    await notifications.scheduleAll(store: store)
                                } else {
                                    await notifications.cancelAll()
                                }
                            }
                        }

                    Toggle("Period-end alerts", isOn: $store.alertsEnabled)
                    Toggle("Sound", isOn: $store.soundEnabled)
                        .onChange(of: store.soundEnabled) { _ in store.reschedule() }
                    Toggle("5-minute reminder", isOn: $store.remindEnabled)

                    Button {
                        Task {
                            await notifications.sendTest(after: 5)
                            testSent = true
                        }
                    } label: {
                        Label(testSent ? "Test sent — lock your phone" : "Send test notification (5 s)",
                              systemImage: "paperplane")
                    }

                    if let error = notifications.lastError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                } header: {
                    Text("Notifications")
                } footer: {
                    Text("Alerts are scheduled on your phone for the next 7 days, so they arrive even when the app is closed or the screen is locked. Notifications are not allowed while the app itself is in the foreground on iOS unless a delegate is set — this app sets one, so test banners appear immediately.")
                }

                Section("Preview tools") {
                    Button { store.testAlert() } label: {
                        Label("Test alert (in-app)", systemImage: "bell.badge")
                    }
                    Button {
                        store.testAlert()
                    } label: {
                        Label("Simulate period end", systemImage: "forward.fill")
                    }
                }

                Section("Timetable") {
                    NavigationLink {
                        EditTimetableView()
                    } label: {
                        Label("Edit timetable", systemImage: "pencil")
                    }
                    Button {
                        store.restoreOfficial()
                    } label: {
                        Label("Restore official timetable", systemImage: "arrow.counterclockwise")
                    }
                }

                Section("Subject legend") {
                    ForEach(SubjectCatalog.all, id: \.code) { s in
                        HStack(alignment: .top, spacing: 10) {
                            Circle().fill(s.color).frame(width: 10, height: 10).padding(.top, 5)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(s.code) — \(s.name)").font(.subheadline.weight(.semibold))
                                Text(s.faculty).font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("About") {
                    LabeledContent("College", value: "Jyothi Engineering College (Autonomous), Cheruthuruthy, Thrissur, Kerala")
                    LabeledContent("Department", value: "Artificial Intelligence & Data Science")
                    LabeledContent("Class", value: "IV Semester AD B · Admission 2025")
                    LabeledContent("Academic year", value: "2026–2027 (effective 7 Dec 2026)")
                    LabeledContent("Room", value: "WAB 407")
                    LabeledContent("Version", value: "1.1 (Native iOS)")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("More")
            .task {
                await notifications.refreshStatus()
                await notifications.scheduleAll(store: store)
            }
        }
    }

    private var statusColor: Color {
        switch notifications.status {
        case .authorized, .provisional, .ephemeral: return .green
        case .denied: return .red
        default: return .orange
        }
    }
}
