# BreakBite (BiteHub): Canteen Pre-Order App

**CSIT284 Capstone: X5. BreakBite**
Sunio, Sam Nicole C. (Workstation 15)

Students order food and drinks from the canteen ahead of time by entering just their **student ID** (no account, no password). Canteen staff see the orders live and mark them **Ready**. Payment is **cash on pickup**.

- **Scope cuts:** cash-on-pickup only, single canteen, no user accounts (student ID input only).
- **Tech:** Flutter (Dart) + Firebase Cloud Firestore (real-time database).
- **Runs on:** Web (Chrome), Android, Windows, macOS. *(iOS and Linux are not configured for Firebase. See Troubleshooting.)*

---

## 1. Quick Start (for the instructor / tester)

The Firebase project is **already set up and connected** in this repo (`lib/firebase_options.dart` and `android/app/google-services.json`). You do **not** need to create a Firebase project, log in to Firebase, or add any keys. You only need Flutter and an internet connection.

```bash
# 1. Open a terminal in the project folder (the one containing pubspec.yaml)
cd CSIT284-Capstone-Sunio-main

# 2. Download dependencies
flutter pub get

# 3. Run in Chrome (easiest, no emulator needed)
flutter run -d chrome
```

That's it. The app opens on the welcome screen. See **Section 4** for a short test script.

> **Internet is required.** The app talks to Firebase over the network and downloads its fonts (Google Fonts) at runtime.

---

## 2. Prerequisites

| Tool | Version | Notes |
|------|---------|-------|
| **Flutter SDK** | **3.44 or newer** (stable channel) | `pubspec.lock` requires Dart >= 3.12 and Flutter >= 3.44. Older Flutter will fail at `flutter pub get`. |
| **Chrome** | any recent | For the web run (recommended) |
| **Android Studio** + Android SDK | recent | Only if running on Android |
| **JDK** | 17 or newer | Only for Android (Android Studio bundles one) |
| **Visual Studio** with "Desktop development with C++" | 2022 | Only for Windows desktop |
| **Xcode** | recent | Only for macOS desktop |

Check your setup:

```bash
flutter --version     # needs Flutter 3.44+ / Dart 3.12+
flutter doctor        # fix anything marked with an X for the platform you'll use
```

If your Flutter is too old:

```bash
flutter upgrade
```

Install Flutter: https://docs.flutter.dev/get-started/install

---

## 3. Running on Each Platform

Always run `flutter pub get` first.

### Web (Chrome): recommended
```bash
flutter run -d chrome
```

### Android (emulator or real phone)
1. Start an emulator in Android Studio (Device Manager), or plug in a phone with USB debugging on.
2. Check that Flutter sees it: `flutter devices`
3. Run:
   ```bash
   flutter run
   ```
   (or `flutter run -d <device-id>` if more than one device is connected)

The first Android build can take **5-10 minutes** (Gradle downloads a lot). This is normal.
Flutter creates `android/local.properties` automatically. You don't need to write it yourself.

### Windows desktop
```bash
flutter run -d windows
```

### macOS desktop
```bash
flutter run -d macos
```

---

## 4. How to Test the App (suggested walkthrough)

### Student side
1. On the welcome screen, enter a student ID in the format **`NN-NNNN-NNN`**, for example **`24-7804-474`**.
   Dashes are added automatically. Any other format is rejected.
2. Tap **See today's menu**. The menu loads from Firestore. **On the very first run, the app automatically uploads the 10 sample dishes** (Chicken Adobo Rice, Pork Sisig Rice, Tapsilog, Siomai, Iced Tea, etc.) if the database has no menu yet.
3. Use the category filters (All / Meals / Snacks / Drinks) and add items to the cart.
4. Open the cart and place the order.
5. View the order status screen. It shows an order number, an estimated ready time and the status (**Pending**).

**Order rules** (set in `lib/utils/order_rules.dart`):
- Max **5** of the same dish
- Max **10** items per order
- **6+ items** counts as a "large order" and takes longer (extra 10 minutes)
- Estimated time = 5 min + 2 min per item (+10 min if large)

### Staff side
1. On the welcome screen, tap **Canteen staff** (bottom of the screen).
2. Enter the PIN: **`1234`**
3. **Orders tab:** see every order live, toggle **Pending / Ready**, or delete an order.
4. **Menu tab:** add, edit and delete dishes, and mark dishes **sold out / available**.

### Seeing real-time sync (nice to show)
Open the app in **two Chrome windows**: one as a student, one in staff mode. Place an order in the student window and watch it appear instantly in the staff window. Mark it Ready and the student's status screen updates by itself.

### Automated tests
```bash
flutter test
```
Tests cover student ID validation, the ID input formatter, and the order time rules.

---

## 5. Firebase Setup (details)

### What this app uses
- **Cloud Firestore** only. There is no Firebase Authentication, Storage or Cloud Functions.
- **Project ID:** `canteen-preorder-sunio`
- **Collections** (created automatically):
  - `menu_items`: name, description, price, image, category, tag, available
  - `orders`: studentId, items[], total, status (`Pending` / `Ready`), createdAt

### Option A: Use the existing project (default, nothing to do)
The config for the `canteen-preorder-sunio` project is already committed, so the app connects as soon as it runs.

### IMPORTANT: Firestore security rules
If the app loads but shows **"permission-denied"**, the menu is empty, or orders fail to save, the Firestore rules are the cause. Projects created in "test mode" **automatically lock after 30 days**.

**Fix (project owner only):**
1. Go to https://console.firebase.google.com and open **canteen-preorder-sunio**
2. **Build -> Firestore Database -> Rules**
3. Replace the rules with the following and click **Publish**:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

> These rules are open on purpose for the capstone demo, because the app has no user login (student ID only, staff PIN is a simple client-side gate). **Do not use open rules for a real production app.**

### Option B: Use your own Firebase project (if the original is unavailable)
Use this if the project above was deleted or you can't access it.

1. Create a project at https://console.firebase.google.com
2. **Build -> Firestore Database -> Create database** (pick any region, start in **test mode**), then set the rules above.
3. Install the tools:
   ```bash
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   firebase login
   ```
4. In the project folder, run:
   ```bash
   flutterfire configure
   ```
   Select your project and the platforms you want (web, android, ...). This **overwrites** `lib/firebase_options.dart` and `android/app/google-services.json` with your project's keys.
5. Run `flutter pub get` then `flutter run -d chrome`. The sample menu uploads automatically on first launch.

---

## 6. Project Structure

```
lib/
  main.dart                  App entry point, Firebase init, restores saved session
  firebase_options.dart      Firebase keys (generated by FlutterFire)
  data/menu_data.dart        Sample menu that seeds Firestore the first time
  models/                    FoodItem, CanteenOrder / OrderLine
  services/
    firestore_service.dart   ALL Firestore reads/writes (menu CRUD + orders CRUD)
    session_service.dart     Remembers student ID + cart (shared_preferences)
  screens/
    opening_screen.dart      Welcome + student ID entry + staff entry
    menu_screen.dart         Browse menu, add to cart
    cart_screen.dart         Review cart, place order
    order_status_screen.dart Live order tracking
    staff_screen.dart        Staff PIN gate, Orders tab, Menu tab
  utils/                     Student ID validation, order rules (limits + timing)
  widgets/                   Reusable UI (food card, dialogs, animations)
assets/images/               Food photos and logo
test/widget_test.dart        Unit tests
```

**CRUD coverage:** Menu items (Create / Read / Update / Delete) and Orders (Create / Read / Update status / Delete), all through `firestore_service.dart`.

---

## 7. Troubleshooting

| Problem | Fix |
|---------|-----|
| `flutter pub get` fails with a Dart/Flutter version error | Your Flutter is too old. Run `flutter upgrade` (need Flutter 3.44+). |
| Menu is empty / spinner never ends / "permission-denied" | Firestore rules expired or are closed. See **Firestore security rules** in Section 5. Also confirm you have internet. |
| Console shows `Menu seed failed` | Same cause: rules block writes, or no internet. |
| Fonts look plain/different | Google Fonts downloads at runtime. Check your internet connection. |
| "Use the format 24-1234-567" error | Student ID must be exactly 9 digits as `NN-NNNN-NNN`. |
| "Wrong PIN" | Staff PIN is `1234` (defined in `lib/screens/staff_screen.dart`). |
| Still logged in as an old student ID / want to start fresh | The app remembers the last ID. Use the logout/back option in the menu screen, or clear the browser's site data for localhost. |
| Android build fails on the first try | Run `flutter clean`, then `flutter pub get`, then `flutter run`. Make sure JDK 17+ is installed and `flutter doctor` shows Android toolchain with no X. |
| `flutter run -d windows` fails | Install Visual Studio with the **Desktop development with C++** workload. |
| `UnsupportedError: DefaultFirebaseOptions have not been configured for ios / linux` | iOS and Linux were not set up with Firebase. Use Web, Android, Windows or macOS, or run `flutterfire configure` and select those platforms. |
| Chrome doesn't appear in `flutter devices` | Install Google Chrome, or run `flutter config --enable-web` and try again. |
| Anything else weird | `flutter clean && flutter pub get && flutter run -d chrome` |

---

## 8. Notes

- The staff PIN is a simple gate for the capstone and is **not** real security.
- Prices are in Philippine pesos (PHP).
