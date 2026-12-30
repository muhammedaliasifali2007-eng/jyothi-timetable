# No Mac? Build the iPhone app in the cloud (free) — Windows guide

You do **not** need a Mac. GitHub gives you a free Mac computer in the cloud
(GitHub Actions). It builds the app into an **`.ipa` file**. You then install
that `.ipa` on your iPhone from your **Windows PC** with Sideloadly.

```
GitHub (free cloud Mac)  →  builds JyothiTimetable.ipa
        ↓ download
Windows PC + Sideloadly  →  installs app on your iPhone
```

---


### Notifications in your sideloaded .ipa — read this first

Notifications **do work** in an .ipa signed with a free Apple ID, because this app
uses *local* notifications (the phone's own scheduler), not push. No Apple
Developer entitlement is needed. Two things to know:

1. **Allow the prompt on first launch.** If you tapped "Don't Allow", go to
   **More → Open iOS Settings → Notifications → Allow**, then reopen the app.
2. **Check it works:** **More → Send test notification (5 s)** → lock the phone →
   the banner appears. The same row shows *"N notifications scheduled for the
   next 7 days"* so you can see the schedule is armed.

Re-install (re-sideload) at least once every 7 days, because a free Apple ID
build expires — once it expires the app can't launch, so it can't refresh the
schedule either.

## Option 1 — GitHub Actions + Sideloadly (recommended, free)

### Part A — Build the .ipa on GitHub (10 minutes, one time)

1. Create a free account at **github.com** (if you don't have one).
2. Go to **github.com → + → New repository** → name it `jyothi-timetable` → **Public** → Create.
3. In the new repo, click **Add file → Upload files**.
   - Unzip `JyothiTimetable-iOS.zip` on your PC.
   - Open the `JyothiTimetable-iOS` folder and **select everything inside it**
     (the `JyothiTimetable` folder, `JyothiTimetable.xcodeproj`, `README.md`,
     `BUILD-IPA-WINDOWS.md`, and the hidden `.github` folder).
   - Drag them into the GitHub upload box → **Commit changes**.
   - ⚠️ The `.github` folder is hidden in Windows. In File Explorer, click
     **View → Show → Hidden items** first, so you can select it.
4. Go to the repo's **Actions** tab → click **"I understand my workflows, enable them"**
   if asked → click **Build iPhone IPA (no Mac needed)** on the left →
   **Run workflow → Run workflow**.
5. Wait 5–10 minutes. When it finishes (green tick), scroll down to
   **Artifacts → JyothiTimetable-ipa** → download it. Unzip it — inside is
   **`JyothiTimetable.ipa`**.

> If the build fails, open the failed run and read the last red step — usually
> it means a file was missing from the upload. Re-upload and run again.

### Part B — Install the .ipa on your iPhone from Windows

1. On your Windows PC, install from the **Microsoft Store** (free):
   **iTunes** and **iCloud** (Apple's official apps — Sideloadly needs them).
2. Install **Sideloadly** from **sideloadly.io** (free).
3. Connect your iPhone with a **cable**. On the iPhone tap **Trust** if asked.
4. Open Sideloadly → drag **`JyothiTimetable.ipa`** into it → enter your
   **Apple ID** (free is fine) → Install.
5. On your iPhone: **Settings → General → VPN & Device Management** →
   tap your Apple ID → **Trust**. Open **Jyothi Timetable** and tap
   **Allow** for notifications.

✅ Done — it's a real native app on your home screen, with period-end
notifications, even in the background.

### The 7-day rule (free Apple ID)
- Free sideloaded apps expire after **7 days**. Before it expires, just
  re-install the same `.ipa` with Sideloadly (delete the old app first).
- A free Apple ID allows up to **3 sideloaded apps** at once.
- **SideStore** (free) can refresh the app automatically over Wi-Fi so you
  don't need the cable every week — install SideStore once via Sideloadly,
  then it refreshes itself. Search "SideStore" if you want this.

---

## Option 2 — TestFlight (best, but paid)

- Needs **Apple Developer Program — $99/year** (one time per year).
- Build a *signed* app with a cloud service (Codemagic free tier, or Xcode Cloud),
  upload it with the **Transporter** app on Windows, then install via
  **TestFlight** on your iPhone. No 7-day limit, updates are easy.
- Only worth it if you want to share the app with classmates.

## Option 3 — Borrow / rent a Mac

- College computer lab, a friend's Mac, or a **rented cloud Mac**
  (e.g. MacStadium, AWS EC2 Mac — hourly). Open the Xcode project there
  and press Run — see `README.md`.

## Option 4 — iPad only?

If you have an **iPad**, the free **Swift Playgrounds** app can run this
SwiftUI code on the iPad itself. It cannot install onto an iPhone.

## Option 5 — Right now, without any install

The web version in the `timetable-bot` folder works today: open it in
Safari → Share → **Add to Home Screen**. It looks like an app and runs
full-screen. Period-end alerts work while it's open. Use this while you
build the native `.ipa` above.

---

**Which should you pick?** → Option 1 (GitHub + Sideloadly). It's free,
needs only your Windows PC + iPhone, and gives you the real native app.
