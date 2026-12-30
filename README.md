# Jyothi Timetable — Native iPhone App (SwiftUI)

A **real native iOS app** (not a browser / PWA) for **Jyothi Engineering College, AI & Data Science, IV Semester AD B, Room WAB 407**.

- Official timetable from your photo is built in (Mon–Fri, 9:00 AM–4:00 PM, effective 7 Dec 2026)
- Today / Week / Assistant / More tabs — premium navy & gold design
- **Native iOS notifications when a period ends** — scheduled with `UNUserNotificationCenter`, so they arrive even if the app is in the background
- 5-minute reminders, in-app alert banner, editable timetable (saved on the iPhone)

---

## What you need

| Item | Notes |
|---|---|
| A Mac | Any Mac that runs Xcode 15 or later (macOS Sonoma / Sequoia) |
| Xcode | Free from the Mac App Store |
| An iPhone | iOS 16 or later, with a cable |
| Apple ID | Free Apple ID is enough to run on your own iPhone (see limits below) |

> This project was created on Linux, so it has not been compiled here. The Swift code is standard SwiftUI (iOS 16+) and the Xcode project is included — open it on your Mac and press Run.

---

## Run it on your iPhone (5 minutes)

1. **Copy this folder to your Mac** (AirDrop, iCloud Drive, email, or USB). Keep the structure:
   ```
   JyothiTimetable-iOS/
   ├── JyothiTimetable.xcodeproj/
   └── JyothiTimetable/
       ├── *.swift
       ├── Assets.xcassets/
       └── Info.plist
   ```
2. **Double-click `JyothiTimetable.xcodeproj`** — it opens in Xcode.
3. **Connect your iPhone** with a cable, unlock it, and tap **Trust** if asked.
4. In Xcode, at the top, select your iPhone as the run destination (next to the Play button).
5. **Set your Team (signing):**
   - Click the project in the left sidebar → **JyothiTimetable** target → **Signing & Capabilities**
   - Tick **Automatically manage signing**
   - Select your **Team** (your Apple ID). If your Apple ID is not listed: Xcode → Settings → Accounts → add it (+).
   - If Xcode complains about the Bundle Identifier `com.jyothi.timetable`, change it to something unique, e.g. `com.yourname.jyothitimetable`.
6. Press **▶ Run** (Cmd+R). The app installs and opens on your iPhone.
7. On first launch, tap **Allow** when iOS asks for Notifications — this enables period-end alerts.

### If Xcode asks about missing files
All 10 Swift files are listed in the project. If any file shows red, right-click the `JyothiTimetable` group → **Add Files to “JyothiTimetable”…** and select the missing `.swift` file from the `JyothiTimetable` folder.

---

## Notifications — how they work

- On launch, the app schedules a native notification for **every period end in the next 7 days** (plus a 5-minute reminder before each class).
- Turn **More → System notifications** ON to enable them. Without this, you still get the in-app banner while the app is open.
- To test: **More → Test alert**, or wait for a real period to end.

### Free Apple ID limits (important)
With a free Apple ID (no paid Developer Program):
- The app runs on **your own iPhone** for **7 days**, then you re-run it from Xcode to refresh.
- You cannot publish to the App Store or share the app with others.
- For a permanent install / App Store / TestFlight sharing, you need the **Apple Developer Program ($99/year)** — then Archive in Xcode → Distribute → App Store Connect / TestFlight.

---

## App structure

| File | Purpose |
|---|---|
| `JyothiTimetableApp.swift` | App entry point, notification permission + scheduling |
| `Models.swift` | Period model, subject catalog, **official timetable data** |
| `TimetableStore.swift` | Live clock engine, current/next period, in-app alerts, settings |
| `NotificationManager.swift` | Native period-end + reminder notifications (7 days ahead) |
| `ContentView.swift` | Tab bar (Today / Week / Assistant / More) + alert banner + header |
| `TodayView.swift` | Navy status card (now/next, countdown) + today's timeline |
| `WeekView.swift` | Mon–Fri week view |
| `AssistantView.swift` | Timetable chatbot ("What is now?", "What's next?", …) |
| `MoreView.swift` | Notification settings, subject legend, about |
| `EditTimetableView.swift` | Edit subjects/times/faculty/room (saved on iPhone) |

## Change the timetable later
**More → Edit timetable** — pick a day, tap a period to edit, swipe to delete, or add a new period. **More → Restore official timetable** reloads the timetable from your photo.

## Requirements
- iOS 16.0+
- iPhone only (`TARGETED_DEVICE_FAMILY = 1`)
- No third-party packages — pure SwiftUI + UserNotifications

---

## Notifications — how they work (and how to fix them)

These are **local notifications**: the app hands iOS the exact dates for the next
7 days, so banners fire even when the app is closed, backgrounded or the phone is
locked. No push server and **no Apple Developer entitlement** is required — this
works in a sideloaded `.ipa` with a free Apple ID.

### First run
1. App opens → iOS asks *"Jyothi Timetable Would Like to Send You Notifications"* → tap **Allow**.
2. **More → Notifications** should say **"iOS permission: Allowed"** and
   *"N notifications scheduled for the next 7 days · next at …"*.
3. Tap **Send test notification (5 s)**, then lock the phone — the banner should arrive.

### If no notifications appear
| Symptom | Cause | Fix |
|---|---|---|
| Nothing at all, ever | You tapped **Don't Allow** | **More → Open iOS Settings** → Notifications → Allow Alerts. Return to the app; the schedule rebuilds automatically. |
| Nothing while the app is open | Missing notification delegate (iOS hides foreground notifications by default) | Fixed in v1.1 — `NotificationManager` is the `UNUserNotificationCenterDelegate` and returns `.banner/.list/.sound`. |
| Worked, then stopped after ~a week | Free-Apple-ID sideload expired (7 days), so the app can no longer launch or refresh its schedule | Re-install the `.ipa` with Sideloadly; keep the app fresh weekly, or use a paid developer account. |
| Test works, real periods don't | Phone in **Focus / Do Not Disturb**, or the app was deleted and re-installed (pending notifications are cleared on delete) | Open the app once after reinstalling — it rebuilds the next 7 days immediately. |

### What gets scheduled
- **Period ended — <subject>** at the exact end time of every period, with the next subject in the body.
- **5 minutes left** for class periods (not breaks) — toggle in More.
- Both are rebuilt whenever you open the app, background it, edit the timetable or change a setting.
- While the app is open you also get the in-app banner, so you never miss it during testing.

> Honest limit: notifications can't be delivered *while the app is force-quit and
> the signing certificate has expired*. Local alerts also fire at the system clock
> time only — there's no server push, by design.
