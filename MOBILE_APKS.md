# Build & run Reliever mobile APKs on a phone

How to build Android APKs for **Reliever Business**, **Reliever Worker**, and **Reliever Home**, copy them to a phone, and run them against the backend.

> These are debug/release APKs for local or private testing — not Play Store builds.

---

## Prerequisites

- Flutter SDK (stable) with Android toolchain (`flutter doctor`)
- Android phone with **USB debugging** enabled, **or** ability to install APKs from Files
- Backend running and reachable from the phone (not `localhost` on the phone)

### Point the phone at your PC’s API

On a physical phone, `http://localhost:8080` is the phone itself — use your computer’s LAN IP instead.

1. Start the backend on your PC (see root [README.md](README.md)).
2. Find your PC IP (same Wi‑Fi as the phone), e.g. Windows:

```powershell
ipconfig
```

Look for something like `192.168.1.42`.

3. Confirm the phone can reach it (browser on phone): `http://192.168.1.42:8080/actuator/health`

4. Allow inbound TCP **8080** in Windows Firewall if needed.

Use that IP in every build below as `API_BASE_URL`.

| App | Package ID | Folder |
|-----|------------|--------|
| Business | `com.reliever.reliever_business` | `reliever-business` |
| Worker | `com.reliever.reliever_worker` | `reliever-worker` |
| Home | `com.reliever.reliever_home` | `reliever-home` |

Replace `192.168.1.42` with your PC IP in all commands.

---

## 1) Reliever Business APK

```bash
cd reliever-business
flutter pub get
flutter build apk --dart-define=API_BASE_URL=http://192.168.1.42:8080
```

**Output:**

`reliever-business/build/app/outputs/flutter-apk/app-release.apk`

---

## 2) Reliever Worker APK

```bash
cd reliever-worker
flutter pub get
flutter build apk --dart-define=API_BASE_URL=http://192.168.1.42:8080
```

**Output:**

`reliever-worker/build/app/outputs/flutter-apk/app-release.apk`

Optional (push notifications): add Firebase `android/app/google-services.json` and configure backend FCM credentials before relying on shift pushes.

---

## 3) Reliever Home APK

```bash
cd reliever-home
flutter pub get
flutter build apk --dart-define=API_BASE_URL=http://192.168.1.42:8080
```

**Output:**

`reliever-home/build/app/outputs/flutter-apk/app-release.apk`

---

## Download / install on the phone

### Option A — USB + `adb` (recommended)

1. Connect the phone with USB debugging on.
2. Install:

```bash
adb install -r reliever-business/build/app/outputs/flutter-apk/app-release.apk
adb install -r reliever-worker/build/app/outputs/flutter-apk/app-release.apk
adb install -r reliever-home/build/app/outputs/flutter-apk/app-release.apk
```

### Option B — Copy the APK file

1. Copy each `app-release.apk` to the phone (USB file transfer, Drive, email, etc.).
2. On the phone, open the file and install.
3. Allow **Install unknown apps** for Files / Chrome / Drive if prompted.

Rename APKs before sharing so they’re easy to tell apart, e.g.:

```bash
copy reliever-business\build\app\outputs\flutter-apk\app-release.apk Reliever-Business.apk
copy reliever-worker\build\app\outputs\flutter-apk\app-release.apk Reliever-Worker.apk
copy reliever-home\build\app\outputs\flutter-apk\app-release.apk Reliever-Home.apk
```

---

## Run on the phone

1. Keep **reliever-backend** running on the PC.
2. Phone and PC on the **same Wi‑Fi**.
3. Open Business / Worker / Home from the app drawer.
4. Sign up or log in with phone OTP (`dev` profile returns `devOtp` in the API response — check backend logs / Swagger flow if the UI does not show it).

Suggested smoke test:

1. **Business** — create shop → post a shift  
2. **Worker** — set location near the shop → express interest / accept job  
3. **Home** — create home profile → request help (e.g. Plumbing) → invite a worker who opted into that home category  

---

## Debug APK (faster, larger)

For quicker local builds:

```bash
flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.42:8080
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`

---

## Direct run on a USB phone (no APK file)

If the phone is connected as a Flutter device:

```bash
flutter devices
cd reliever-business
flutter run -d <device-id> --dart-define=API_BASE_URL=http://192.168.1.42:8080
```

Same pattern for `reliever-worker` and `reliever-home`.

---

## Troubleshooting

| Issue | Fix |
|-------|-----|
| App can’t reach API | Use LAN IP, not `localhost`. Confirm health URL in phone browser. Check firewall port 8080. |
| Install blocked | Enable Install unknown apps / USB debugging. |
| OTP / login fails | Backend must be on `dev` (or your OTP provider configured). Restart backend after `.env` changes. |
| Wrong API baked into APK | Rebuild with the correct `--dart-define=API_BASE_URL=...` — dart-defines are compile-time. |
| Emulator instead of phone | Emulator → host API is usually `http://10.0.2.2:8080`. Physical phone → LAN IP. |

Split APKs per ABI (smaller downloads):

```bash
flutter build apk --split-per-abi --dart-define=API_BASE_URL=http://192.168.1.42:8080
```

Outputs under `build/app/outputs/flutter-apk/` as `app-armeabi-v7a-release.apk`, `app-arm64-v8a-release.apk`, etc. Most modern phones want **arm64-v8a**.
