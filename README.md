# SakanSplit (سكن سبليت)

A real-time Firebase Android app (Flutter + Material 3) for roommates living together in a shared apartment—plus a built-in **100% Private Personal Wallet** mini-app.

## Features
- **Dual-Mode Portal ("App Inside the App")**:
  - **🏠 Apartment Mode (`الشقة`)**: Shared apartment pool, expenses, groceries, house turns, and even-split settlements synced in real time across roommates.
  - **🔒 My Wallet Mode (`محفظتي`)**: A dedicated, Royal-Indigo private personal finance mini-app completely hidden from roommates—track personal expenses (*Coffee*, *Uber/Transport*, *Shopping*, *Subscriptions*, *Gym*, *Study*), set a monthly personal budget, view your daily safe-spend allowance, and optionally combine your **Apartment Share** into your true monthly living cost!
- **Real-Time Notification System & Gentle Nudges**:
  - Native Android OS notifications (`flutter_local_notifications`) + live unread **Notification Center Bell 🔔** whenever a roommate logs an expense, tops up the pool, closes a period, settles up, rotates a house turn, or sends a **👋 Gentle Nudge** reminder on an unpaid settlement.
  - Automatic **80% & 100% Personal Budget Threshold Alerts** on your phone.
- **Leader & Roommate Roles**:
  - **Leader** creates the apartment, shares a 6-character invite code, determines billing periods, adds money to the **Shared Pool** (equally for all members or per member), and closes periods to lock final splits.
  - **Every Member** logs expenses (**Shared Pool** or **Out-of-Pocket**) with 1-tap **Quick Fill Presets**, instant **Edit**, custom roommate subsets, and **5-second Undo** on deletes.
- **Spending Analytics, House Turns & WhatsApp Export**:
  - Proportional category spending charts, rotating **House Turns (`أدوار الشقة`)**, shared grocery list with 1-tap expense conversion, period archive, and **1-Tap Copy Summary for WhatsApp** in **Arabic (RTL) & English (LTR)**.

## Connect Your Firebase Project
1. Register Android package `com.sakansplit.sakan_split` in Firebase Console, enable **Google**, **Email/Password**, and **Anonymous** Auth, add your keystore **SHA-1** & **SHA-256**, and place `google-services.json` at `android/app/google-services.json`.
2. Enable **Cloud Firestore** and paste the rules from `firestore.rules`.
3. Build & run:
   ```bash
   flutter run
   # or build a release APK:
   flutter build apk --release
   ```
