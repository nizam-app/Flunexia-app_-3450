# Flunexia

Flunexia is a cross-platform mobile app built with Flutter. It connects **organizers** (schools, municipalities, associations, companies, and individuals) with **service providers** (transport, accommodation, restaurants, and activities) to plan outings, publish trip requests, and manage proposals end to end.

The app talks to the Flunexia REST API and supports role-based experiences for organizers and providers.

---

## Features

### Organizer

- Sign up and sign in as an organizer
- Dashboard with trip overview and analytics
- Create and publish trips (title, dates, location, participants, budget, cover image)
- Manage trips (view, filter, duplicate)
- View trip details and provider responses
- Manage service requests and offers
- Profile management (name, organization type, avatar)
- Notifications
- Favorite providers

### Provider

- Sign up and sign in as a provider (Hotel, Restaurant, Transport, Activity)
- Dashboard with stats and recent available requests
- Browse available trips with search and filters (date, need type, group size)
- View trip details and submit proposals
- Manage incoming requests and proposal status (submit, edit, withdraw)
- Profile management including billing fields (SIRET, IBAN, BIC, Chorus Pro)
- Service-scoped views for **Multiple Providers** trips (each provider sees only their category)
- Full trip visibility for **Full Package** (`bundled`) bookings

### Shared

- Session persistence and automatic role-based routing
- In-app messaging on request threads
- Push-style notification list with read state

---

## Tech stack

| Layer | Technology |
|-------|------------|
| Framework | [Flutter](https://flutter.dev) (Dart SDK ^3.11.5) |
| UI | Material Design, [Google Fonts](https://pub.dev/packages/google_fonts) |
| Networking | [http](https://pub.dev/packages/http) |
| Local storage | [shared_preferences](https://pub.dev/packages/shared_preferences) |
| Media | [image_picker](https://pub.dev/packages/image_picker) |

Supported platforms: **Android**, **iOS**, **Web**, **Windows**, **macOS**, **Linux**.

---

## Project structure

```
lib/
├── core/                 # App bootstrap, auth, API, theme, shared utils
│   ├── app/
│   ├── auth/
│   ├── constants/
│   ├── navigation/
│   ├── services/
│   ├── theme/
│   └── utils/
├── features/
│   ├── auth/             # Login, register
│   ├── organizer Dashboard/
│   ├── create_trip/      # Trip creation, offers, trip details
│   ├── requests/         # Organizer request management
│   ├── provider_dashbord/
│   ├── profile/
│   ├── notifications/
│   ├── favorites/
│   ├── offers/
│   ├── categories/
│   └── utils/
├── widgets/
└── main.dart
```

Data flow follows a feature-first layout: **screens → repositories → API service**.

---

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (compatible with Dart ^3.11.5)
- A device or emulator (Android Studio, Xcode, or `flutter run -d chrome`)
- Access to the Flunexia backend API (production or local)

Verify your setup:

```bash
flutter doctor
```

---

## Getting started

### 1. Clone and install dependencies

```bash
git clone <repository-url>
cd Flunexia-app_-3450
flutter pub get
```

### 2. Configure the API base URL

The default API is `https://api.flunexia.fr/api/v1`. Override it at build or run time with a Dart define:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api/v1
```

Use `10.0.2.2` when pointing an Android emulator at a backend running on your machine (`localhost:5000`).

You can also change the default in `lib/core/constants/api_constants.dart`.

### 3. Run the app

```bash
# List available devices
flutter devices

# Run on the default device
flutter run

# Run with a custom API URL
flutter run --dart-define=API_BASE_URL=https://api.flunexia.fr/api/v1
```

### 4. Run tests

```bash
flutter test
```

---

## Android release signing (optional)

For release builds, copy the example keystore config and fill in your values:

```bash
cp android/key.properties.example android/key.properties
```

Edit `android/key.properties` with your keystore path and passwords. Do not commit `key.properties` or keystore files to version control.

Build a release APK:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://api.flunexia.fr/api/v1
```

---

## App icons

Launcher icons are generated from assets via `flutter_launcher_icons`. After changing icon assets under `assets/icon/`, run:

```bash
dart run flutter_launcher_icons
```

---

## Authentication and roles

On launch, `AppBootstrap` restores the saved session. If a valid token and user exist, the app routes to:

| Role | Home screen |
|------|-------------|
| `organizer` | Organizer dashboard |
| `provider` | Provider dashboard |

Users register as either an **Organizer** or **Provider**. Providers select a service category (Hotel, Restaurant, Transport, Activity) during registration.

Logout clears local session data and returns to the login screen.

---

## Booking models

| Mode | Organizer view | Provider view |
|------|----------------|---------------|
| **Multiple Providers** | One combined trip with several service needs | Each provider sees only their service category (transport, hotel, restaurant, activity) |
| **Full Package** (`bundled`) | Full trip | Providers can view and manage the entire trip request |

Service scoping logic lives in `lib/core/utils/provider_service_scope.dart`.

---

## API overview

Main endpoints used by the app (relative to `API_BASE_URL`):

| Area | Endpoints |
|------|-----------|
| Auth | `/auth/login`, `/auth/register`, `/auth/logout` |
| User | `/users/me`, `/users/me/avatar` |
| Trips | `/trips`, `/trips/:id` |
| Requests | `/requests`, `/requests/:id`, messages, offers |
| Offers | `/offers`, `/offers/:id/status` |
| Dashboard | `/mobile/dashboard` |
| Other | `/notifications`, `/favorites`, `/utils/destination-image` |

All authenticated requests send a Bearer token from `StorageService`.

---

## Environment notes

- **Android emulator + local API:** use `http://10.0.2.2:<port>/api/v1`
- **iOS simulator + local API:** use `http://localhost:<port>/api/v1`
- **Physical device + local API:** use your machine's LAN IP (e.g. `http://192.168.1.x:5000/api/v1`)

Ensure the backend allows CORS / cleartext traffic if you use HTTP during development.

---

## Contributing

1. Create a feature branch from `main`
2. Keep changes focused and match existing feature-folder conventions
3. Run `flutter analyze` and `flutter test` before opening a pull request

---

## License

Private project — not published to pub.dev (`publish_to: 'none'`).
