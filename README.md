# Sarthi – Your Travel Guide

Sarthi is an accessible public transport guide for people with intellectual and
developmental disabilities travelling in Nepal, with support from trusted
caretakers.

## Repository layout

```
sarthii/
├── app/          Flutter mobile app (frontend)
├── backend/      Node.js + Express REST API
├── database/     MySQL setup script, migrations and seed data
├── .gitignore    One ignore file for the whole repository
└── README.md
```

| Folder | Main tools |
|---|---|
| `app/` | Flutter + Dart (Android and iOS) |
| `backend/` | Node.js, Express, mysql2, JWT, bcrypt, Jest |
| `database/` | MySQL 8 |

---

## 1. Required tools

Everyone on the team should use the **same versions**, otherwise the lock
files (`pubspec.lock`, `package-lock.json`) keep changing between computers.

| Tool | Version | Needed for |
|---|---|---|
| Git | any recent | everything |
| Flutter SDK | **3.50.1** (includes Dart 3.13) | `app/` |
| Android Studio | latest, with Android SDK and an emulator | running the app on Android |
| Xcode + CocoaPods | latest (**Mac only**) | running the app on iOS |
| Node.js | **24 LTS** (includes npm) | `backend/` |
| MySQL Server | **8.0 or newer** | `database/` |

iOS builds need a Mac. On Windows you can build and run the Android app only.

---

## 2. Install the tools

### On Mac

1. Install Homebrew (if you don't have it) from <https://brew.sh>.
2. Install Git, Node.js, MySQL and CocoaPods:
   ```bash
   brew install git node@24 mysql cocoapods
   brew link --overwrite node@24
   brew services start mysql
   ```
3. Set a MySQL root password (recommended):
   ```bash
   mysql_secure_installation
   ```
4. Install Flutter 3.50.1:
   - Download the Flutter 3.50.1 SDK for macOS from
     <https://docs.flutter.dev/release/archive> and unzip it to
     `~/development/flutter`.
   - Add it to your `PATH` by adding this line to `~/.zshrc`, then open a new
     Terminal:
     ```bash
     export PATH="$HOME/development/flutter/bin:$PATH"
     ```
5. Install Android Studio from <https://developer.android.com/studio>. Open it
   once, let it install the Android SDK, and create an emulator in
   **Device Manager**.
6. Install Xcode from the App Store, then run:
   ```bash
   sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -runFirstLaunch
   ```

### On Windows

1. Install **Git for Windows** from <https://git-scm.com/download/win>.
   Use **Git Bash** or **PowerShell** for the commands below.
2. Install **Node.js 24 LTS** from <https://nodejs.org> (use the default
   options).
3. Install **MySQL 8** with the MySQL Installer from
   <https://dev.mysql.com/downloads/installer/>. Choose *MySQL Server* and
   *MySQL Shell/Command Line Client*, set a root password, and keep
   *Start MySQL at system startup* ticked.
   Then add `C:\Program Files\MySQL\MySQL Server 8.x\bin` to your `PATH`
   (Start → "Edit the system environment variables" → Environment Variables →
   Path → New).
4. Install Flutter 3.50.1:
   - Download the Flutter 3.50.1 SDK for Windows from
     <https://docs.flutter.dev/release/archive> and extract it to
     `C:\src\flutter` (not inside `Program Files`).
   - Add `C:\src\flutter\bin` to your `PATH` the same way as above, then open a
     new terminal.
5. Install Android Studio from <https://developer.android.com/studio>. Open it
   once, let it install the Android SDK, and create an emulator in
   **Device Manager**.

### Check the installation (Mac and Windows)

Open a **new** terminal and run:

```bash
git --version
flutter --version
flutter doctor
flutter doctor --android-licenses
node -v
npm -v
mysql --version
```

`flutter doctor` should show a ✓ for Flutter and the Android toolchain (and
Xcode on Mac). `node -v` should start with `v24`.

---

## 3. Set up the project after cloning

```bash
git clone <repository-url>
cd <repository-folder>
```

### 3.1 Database (run once)

1. Make a private copy of the setup script. The copy is ignored by Git.

   Mac / Git Bash:
   ```bash
   cp database/initialize.sql database/initialize.local.sql
   ```
   Windows PowerShell:
   ```powershell
   Copy-Item database\initialize.sql database\initialize.local.sql
   ```
2. Open `database/initialize.local.sql` and replace both
   `REPLACE_WITH_STRONG_LOCAL_PASSWORD` values with a password of your choice.
3. Run it as the MySQL root user. Enter your root password when asked.

   Mac / Git Bash:
   ```bash
   mysql -u root -p < database/initialize.local.sql
   ```
   Windows PowerShell (`<` does not work in PowerShell):
   ```powershell
   Get-Content database\initialize.local.sql | mysql -u root -p
   ```
   You can also open the file in MySQL Workbench and run it there.

### 3.2 Backend

```bash
cd backend
npm ci
```

Create your `.env` file from the example:

Mac / Git Bash:
```bash
cp .env.example .env
```
Windows PowerShell:
```powershell
Copy-Item .env.example .env
```

Open `backend/.env` and set:
- `DB_PASSWORD` to the password you used in step 3.1.
- `JWT_ACCESS_SECRET` to a random value. Generate one with:
  ```bash
  node -e "console.log(require('crypto').randomBytes(32).toString('base64url'))"
  ```

Start the API and run the tests (same on Mac and Windows):

```bash
npm run dev      # starts the API with auto-restart on http://127.0.0.1:3000
npm test         # runs the Jest tests
```

Open <http://127.0.0.1:3000/api/health> in a browser. It should show
`{"status":"ok"}`.

### 3.3 Flutter app

In a second terminal:

```bash
cd app
flutter pub get
flutter test
flutter run
```

`flutter run` asks which device to use if more than one is connected. Start an
Android emulator from Android Studio first, or connect a phone with USB
debugging turned on.

Reaching the local backend from the app:
- **Android emulator:** use `http://10.0.2.2:3000` (the emulator's address for
  your computer).
- **Real Android phone over USB:** run `adb reverse tcp:3000 tcp:3000`, then use
  `http://localhost:3000`.
- **iOS simulator (Mac only):** use `http://localhost:3000`.

---

## 4. How we work with Git

- `main` only holds reviewed, working code. Nobody pushes to `main` directly.
- Frontend work goes in `app/`. Backend work goes in `backend/` and `database/`.
- For every task, start a new branch from the latest `main`:
  ```bash
  git checkout main
  git pull origin main
  git checkout -b feature/short-description
  ```
- Commit small, clear changes, then push and open a pull request into `main`:
  ```bash
  git add <files>
  git commit -m "Add login screen layout"
  git push -u origin feature/short-description
  ```
- The other team member reviews the pull request before it is merged.
- After a merge, everyone runs `git pull origin main` before starting new work.

## 5. Never commit

The root `.gitignore` already blocks these, but always check `git status`
before committing:

- `.env`, `.env.admin` or any real password or secret (only `.env.example`
  files are committed)
- `database/*.local.sql`
- `node_modules/`, `build/`, `.dart_tool/`, `ios/Pods/`
- `android/local.properties`, keystores (`*.jks`, `*.keystore`)
- editor folders such as `.idea/` and `.vscode/`
