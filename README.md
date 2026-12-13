# SakanSplit (سكن سبليت)

A real-time Firebase Android app (Flutter + Material 3) for roommates living together in a shared apartment.

## Features
- **Leader & Roommate Roles**:
  - **Leader** creates the apartment, shares a 6-character invite code, determines billing periods (start & end dates), adds money to the **Shared Pool** (either equally for all members or per specific member), and closes periods to lock final splits.
  - **Every Member** logs what they paid and for what—choosing **Shared Pool** or **Out-of-Pocket**—with 1-tap **Quick Fill Presets** (*Electricity*, *Water/Gas*, *Wi-Fi*, *Rent*, *Groceries*), instant **Edit**, and **5-second Undo** on deletes.
- **Even Split, Custom Roommate Subsets & Smart Settlement**:
  - Splits every expense evenly across all roommates by default, with optional per-expense roommate toggles when an item is only shared by certain people.
  - Generates minimum **"Who Pays Whom" / Pool Refund** transfers with **Mark Settled** tracking and **1-Tap Copy Summary for WhatsApp** (bilingual receipt format).
- **Spending Analytics**:
  - Proportional category spending bar & percentage breakdown right on the Home dashboard.
- **House Turns / Chore Rotation (أدوار الشقة)**:
  - Fair rotating turn tracker for recurring apartment tasks (*Trash*, *19L Water Jug*, *Kitchen Cleaning*) with 1-tap **"Done → Next"** rotation.
- **Shared Apartment Shopping List**:
  - Live grocery/needs list synced to everyone; convert bought items directly into expenses in 1 tap.
- **Period History & Archive**:
  - Browse closed periods and review past expenses & settlements anytime.
- **Polished UX**:
  - Animated number transitions (respecting reduced-motion accessibility), layout-matched skeleton loaders, friendly bilingual error handling, haptic feedback, **Arabic (RTL) & English (LTR)**, and **Light & Dark Material 3 Themes**.

## Connect Your Firebase Project
1. In **Firebase Console**, create/open your project and add an Android app with package name:
   `com.sakansplit.sakan_split`
2. Enable **Authentication** → **Google**, **Email/Password**, and **Anonymous** (for Quick Join), add your keystore **SHA-1** & **SHA-256**, and place `google-services.json` at:
   `android/app/google-services.json`
3. Enable **Cloud Firestore** and paste the rules from `firestore.rules`.
4. Build & run:
   ```bash
   flutter run
   # or build a release APK:
   flutter build apk --release
   ```
