# Tasklane

A personal to-do mobile app for multiple users. Each user signs in to their own account and can reach only their own tasks.

| Welcome | Home | Tasks | Calendar |
|---|---|---|---|
| ![Welcome](screenshots/welcome.png) | ![Home](screenshots/home.png) | ![Tasks](screenshots/list.png) | ![Calendar](screenshots/calendar.png) |

| Ask AI | Settings | Dark mode |
|---|---|---|
| ![Ask AI](screenshots/ask.png) | ![Settings](screenshots/settings.png) | ![Dark](screenshots/dark.png) |

*Screens rendered by Flutter with sample data.*

## Features
- Register, log in and log out
- Create, view, edit, delete, complete and reopen tasks
- Title, description, priority and due date/time on every task
- Pending, completed, overdue and upcoming views with counts
- Search, and filter by status and priority
- View and update your name, email, birth date and photo, and change your password
- Progress chart, week strip, month calendar and urgent-task list
- Quick add by typing or voice, AI descriptions and Ask AI (AI needs the server's AI variables)
- Light and dark mode

## Technologies
Flutter (Dart) · Node.js with Express.js · MongoDB (Mongoose)

## Run the backend
Needs Node.js 22+ and MongoDB (local or Atlas).

```bash
cd server
npm install
cp .env.example .env   # then fill in the values
npm run dev
```

| Variable | Required | Meaning |
|---|---|---|
| `MONGODB_URI` | Yes | MongoDB connection string |
| `JWT_SECRET` | Yes | Random string of 32+ characters |
| `PORT` | No | Default 5000 |
| `NODE_ENV` | No | `production` when deployed (secure cookies) |
| `AI_API_KEY`, `AI_BASE_URL`, `AI_MODEL` | No | Optional; turns on the AI features |

No database to hand? `npm run dev:memory` starts a temporary one with a demo login.

## Run the mobile app
Needs the Flutter SDK and Android Studio.

```bash
cd mobile
flutter pub get
flutter run                                   # emulator, backend on the same computer
flutter run --dart-define=API_URL=http://192.168.1.5:5000   # real phone, same Wi-Fi (use your computer's IP)
```

## Build the APK
The APK needs a deployed backend with an `https` address:

```bash
flutter build apk --release --dart-define=API_URL=https://your-backend.example.com
```

The file is written to `mobile/build/app/outputs/flutter-apk/app-release.apk`. Release builds refuse plain `http`. The build uses Flutter's debug signing key, which is fine for review but not for the Play Store.

## Structure
```
mobile/lib/
  main.dart      app start, signed-in or signed-out, dark mode
  api.dart       HTTP calls and the saved session
  models.dart    task model, dates, offline quick add
  theme.dart     colours and shared controls
  art.dart       icons and the welcome picture
  screens/       sign in, shell with navigation, tasks, calendar, settings
  widgets/       task card, chart, week strip, quick add, pop-up panels, Ask AI
server/src/
  routes/        auth, tasks, ai
  models.js      User, Task
  http.js        sessions and input checks
```

## Accounts and private tasks
- Passwords are hashed with bcrypt.
- Log in returns a signed, one-week session cookie. The app keeps it in Android's encrypted storage.
- Every task stores its owner. The server takes the owner from the session, never from the request, and includes it in every task query. Another user's task returns `404`.
- Changing the password ends all older sessions.

## Tests
```bash
cd server && npm test
cd mobile && flutter test --dart-define=API_URL=http://localhost:5000   # with the backend running
```

## What the AI features send
Quick add sends the typed note and local time. Descriptions send the title and description. Ask AI sends the question, recent chat and that task's details. Voice input uses the phone's speech service.

The Figtree font is used under the SIL Open Font License (`mobile/assets/fonts/OFL.txt`).
