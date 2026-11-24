# Reliever

Local-first staffing platform: businesses post shifts, households request home help, and workers pick up nearby jobs. All Flutter apps talk to the shared Spring Boot API (`reliever-backend`).

---

## 1) Reliever Business

### What’s this application

Flutter app for shop owners and managers. Create an account, onboard a shop, post shifts, review interested workers, and assign staff.

- Role: `OWNER`
- API: `/api/v1/business/**`
- Folder: `reliever-business`

### How to start

```bash
# Terminal 1 — backend (required)
cd reliever-backend
docker compose up -d postgres redis   # optional if Postgres is already local
.\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=dev"

# Terminal 2 — Business app
cd reliever-business
flutter pub get
flutter run -d chrome --web-port=52751 --dart-define=API_BASE_URL=http://localhost:8080
```

Open: http://localhost:52751

Android emulator (API on host):

```bash
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

---

## 2) Reliever Backend

### What’s this application

Java / Spring Boot API for Reliever Business, Worker, and Home. Handles OTP auth (JWT), shops, home profiles, shifts, matching/invites, Places proxy, and push registration.

- Stack: Java 21, Spring Boot 3.4, PostgreSQL + Flyway, optional Redis
- Folder: `reliever-backend`

### How to start

```bash
cd reliever-backend
copy .env.example .env                # Windows — edit secrets if needed
docker compose up -d postgres redis   # optional if using local Postgres
.\mvnw.cmd spring-boot:run "-Dspring-boot.run.profiles=dev"
```

Set `JAVA_HOME` to JDK 21 if needed:

```powershell
$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot"
```

- API: http://localhost:8080
- Swagger: http://localhost:8080/swagger-ui.html
- Health: http://localhost:8080/actuator/health

In `dev`, OTP responses include `devOtp` for easy login.

---

## 3) Reliever Home

### What’s this application

Standalone Flutter app for household requesters. Onboard a home address, request nearby help (cooking, cleaning, plumbing, electrician, and other daily needs), invite workers, and track open / completed / expired requests.

- Role: `HOME`
- API: `/api/v1/home/**`
- Folder: `reliever-home`
- Not coupled to Reliever Business

### How to start

```bash
# Backend must be running on :8080 first
cd reliever-home
flutter pub get
flutter run -d chrome --web-port=52753 --dart-define=API_BASE_URL=http://localhost:8080
```

Open: http://localhost:52753

Workers must opt into home categories in the Worker app to appear in Home matching.

---

## 4) Reliever Worker

### What’s this application

Flutter app for shift workers. Browse nearby business shifts, express interest, accept home invites, manage availability and preferred home categories, and track My Shifts.

- Role: `WORKER`
- API: `/api/v1/worker/**`
- Folder: `reliever-worker`

### How to start

```bash
# Backend must be running on :8080 first
cd reliever-worker
flutter pub get
flutter run -d chrome --web-port=52752 --dart-define=API_BASE_URL=http://localhost:8080
```

Open: http://localhost:52752

Android:

```bash
flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

---

## Ports (local web)

| App | URL |
|-----|-----|
| Backend | http://localhost:8080 |
| Business | http://localhost:52751 |
| Worker | http://localhost:52752 |
| Home | http://localhost:52753 |

Shared config: `--dart-define=API_BASE_URL=http://localhost:8080`
