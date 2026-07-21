# Reliever Business

Mobile app for shop owners and managers — post shifts, review matched workers, and assign staff.

- **Requirements:** [requirements/reliever-business.md](../requirements/reliever-business.md)
- **Architecture:** [docs/adr/0001](../docs/adr/0001-two-separate-mobile-apps.md), [docs/adr/0002](../docs/adr/0002-flutter-for-mobile-ui.md)
- **Standards:** [docs/CODE_STANDARDS.md](../docs/CODE_STANDARDS.md)
- **Stack:** Flutter (Dart) + `reliever-backend` REST API

## API integration

| Layer | Location |
|-------|----------|
| Config | `lib/core/config/app_config.dart` |
| HTTP client | `lib/core/network/api_client.dart` |
| JWT storage | `lib/core/storage/token_storage.dart` |
| Repositories | `lib/data/repositories/` |
| Errors | `lib/core/network/api_exception.dart` |

## Run (with backend)

**Terminal 1 — backend:**
```bash
cd reliever-backend
docker compose up -d
mvn spring-boot:run -Dspring-boot.run.profiles=dev
```

**Terminal 2 — app:**
```bash
cd reliever-business
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080
```

**Android (FCM + local backend):**
```bash
cd reliever-business
flutter pub get
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

## Push notifications (Android FCM)

1. In [Firebase Console](https://console.firebase.google.com/), open the **reliever-project** project (same as Worker).
2. Add an Android app with package name `com.reliever.reliever_business`.
3. Download `google-services.json` and place it at `android/app/google-services.json` (see `google-services.json.example` for the expected shape — one file can list both Worker and Business clients).
4. Rebuild the Android app. On **Profile**, tap **Enable** under **Candidate alerts (FCM)**.
5. When a worker expresses interest, you get a push; tapping it opens the candidates screen and refreshes active shifts.

## Clean flow (no seed data)

1. Open app → **Create account**
2. Owner name + phone → OTP (yellow banner in dev) → shop details → home
3. **Post shift** → appears on home (candidates appear once workers express interest)
4. **Sign in** later with the same phone → OTP → home
5. **Log out** from the home app bar

There is no pre-seeded owner/shop/shift data in the database.

## Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `API_BASE_URL` | `http://localhost:8080` | Backend base URL |

## Project structure

```
lib/
├── core/config, network, storage, router
├── data/repositories, mappers
├── features/auth, home, matching, shifts
├── models/
└── widgets/
```
