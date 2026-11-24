# Reliever Home

Standalone Flutter app for household requesters. Talks to the shared `reliever-backend` with role `HOME` — **not** coupled to `reliever-business`.

## Run (web)

```bash
cd reliever-home
flutter run -d chrome --web-port=52753 --dart-define=API_BASE_URL=http://localhost:8080
```

## Flow

1. Sign up / sign in (`role: HOME`)
2. Home address onboarding
3. Landing → Find help nearby
4. Request worker (service type + pay + time)
5. Sent / Declined states; landing card links back to nearby

Workers must opt into home categories in the Worker app to appear here.

Address search uses the backend Places proxy (`RELIEVER_GOOGLE_MAPS_API_KEY`).
