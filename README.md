# SakanSplit (سكن سبليت)

A real-time Firebase Android app (Flutter + Material 3) for roommates living together in a shared apartment.

## Features
- **Leader & Roommate Roles**:
  - **Leader** creates the apartment, shares a 6-character invite code, determines billing periods (start & end dates), adds money to the **Shared Pool** (either equally for all members or per specific member), and closes periods to lock final splits.
  - **Every Member** logs what they paid and for what—choosing **Shared Pool** or **Out-of-Pocket**—with instant real-time Firebase sync and offline persistence.
- **Automatic Even Split & Smart Settlement**:
  - Calculates Total Spent, Remaining Pool Cash, Even Share per Person, and exact Net Balance for every roommate.
  - Generates the minimum number of transfers (**Who Pays Whom** + Pool refunds) with **Mark Settled** tracking.
- **Shared Apartment Shopping List**:
  - Live grocery/needs list synced to everyone; convert bought items directly into expenses in 1 tap.
- **Period History & Archive**:
  - Browse closed periods and review past expenses & settlements anytime.
- **Arabic (RTL) & English (LTR)** + **Light & Dark Material 3 Themes**.

## Connect Your Firebase Project
1. In **Firebase Console**, create/open your project and add an Android app with package name:
   `com.sakansplit.sakan_split`
   *(Or if your existing `google-services.json` uses a different `package_name`, update `applicationId` in `android/app/build.gradle.kts` to match it.)*
2. Download `google-services.json` and place it at:
   `android/app/google-services.json`
   *(Gradle automatically detects this file and applies the Google Services plugin.)*
3. In Firebase Console:
   - Enable **Authentication** → **Google**, **Email/Password**, and **Anonymous** (for Quick Join).
   - Add your Android keystore **SHA-1** & **SHA-256** fingerprints in **Project Settings → Your Android App** (required for Google Sign-In), then re-download `google-services.json`.
   - Enable **Cloud Firestore** and paste the rules from `firestore.rules`.
4. Build & run on your Android phone:
   ```bash
   flutter run
   # or build a release APK:
   flutter build apk --release
   ```
