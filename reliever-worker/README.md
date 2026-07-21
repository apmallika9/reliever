# Reliever Worker

Flutter app for shift workers — browse nearby jobs, express interest, and track My Shifts.

- **Requirements:** [requirements/reliever-worker.md](../requirements/reliever-worker.md)
- **API:** Spring Boot `reliever-backend` (`/api/v1/worker/**`)

## Run (Flutter web)

```bash
# Terminal 1 — backend
cd reliever-backend
.\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=dev"

# Terminal 2 — worker app
cd reliever-worker
flutter run -d chrome --web-port=52752 --dart-define=API_BASE_URL=http://localhost:8080
```

OTP uses `role: WORKER`. In the `dev` profile, the API returns `devOtp` in the request response.

### Location

- **Use my location** — browser/device GPS (permission required)
- **Place search** — needs `RELIEVER_GOOGLE_MAPS_API_KEY` on the backend (Places API enabled)
- **City fallback** — works without a Maps key

### Push notifications (Android)

FCM is Android-only for this MVP (Chrome web will not receive shifts pushes).

1. Create a Firebase project, enable Cloud Messaging, add Android app with package `com.reliever.reliever_worker`.
2. Copy `google-services.json` to `android/app/` (see `google-services.json.example`).
3. On the backend, set `RELIEVER_FCM_CREDENTIALS_PATH` (or `RELIEVER_FCM_CREDENTIALS_JSON`) to a Firebase Admin service account and restart.
4. Run on an Android device/emulator:

```bash
flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

After login, grant notification permission. When a nearby matching shift is posted from Reliever Business, the worker receives a push that opens job detail.
