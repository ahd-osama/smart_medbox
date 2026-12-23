# Smart MedBox 💊🤖

A production-quality, multi-screen Flutter mobile application designed to manage daily medication schedules, sync in real-time with an ESP32 IoT pill box, search live drug information via the OpenFDA API, and escalate missed doses to caregivers via Telegram.

---

## 🚀 Key Features

- **Firebase Authentication:** Secure user sign-up, sign-in, and sign-out.
- **Cloud Firestore & Real-Time Sync:** Stores user profile data, medication slots, and dose history with live Firestore `snapshots()` streaming.
- **Firebase Storage / Media Handling:** Profile picture capture and storage synchronization.
- **Live External API (OpenFDA):** Real-time drug label search with 500ms debouncing, JSON parsing into strongly typed models, loading indicators, and offline error handling with Retry actions.
- **IoT Hardware Integration (ESP32):** Communicates with an ESP32 microcontroller over Firebase Realtime Database to trigger LEDs, buzzers, and monitor lid-open/IR empty-stock sensors.
- **Automated Telegram Alerts:** Instantly alerts family members via Telegram when a scheduled medication dose is missed.
- **Local Push Notifications:** Scheduled dose alerts directly on the device using `flutter_local_notifications`.
- **State Management:** Reactive global state powered by the `Provider` pattern.

---

## 📂 Project Architecture & Folder Structure

The codebase follows a strict clean architecture:

lib/
├── models/
│   ├── dose_log.dart         # Data model for dose history & refill events
│   ├── drug_info.dart        # Typed OpenFDA drug information parser
│   └── medicine_slot.dart    # Medication slot schedule & stock rules
├── providers/
│   └── medbox_provider.dart  # Centralized app state, timers, & Firebase sync
├── screens/
│   ├── activity_screen.dart  # Dose history & event logs view
│   ├── dashboard_screen.dart # Main healthcare teal dashboard & slot cards
│   ├── home_shell.dart       # Bottom navigation wrapper (My Box, Activity, Settings)
│   ├── login_screen.dart     # Authentication & account creation flow
│   ├── settings_screen.dart  # Profile management, Telegram verification & cloud bridge
│   ├── setup_wizard_screen.dart # First-time onboarding & 3-slot configuration wizard
│   └── slot_detail_screen.dart  # Individual slot editor & hardware simulation tools
├── services/
│   ├── drug_api_service.dart # OpenFDA HTTP client with timeout & error handling
│   ├── esp_service.dart      # Realtime Database bridge for ESP32 hardware
│   ├── firebase_service.dart # FirebaseAuth, Firestore documents & Storage handling
│   ├── notification_service.dart # Local device notifications
│   └── telegram_service.dart # Telegram bot chat verification & message dispatcher
├── theme/
│   └── app_theme.dart        # Custom healthcare teal color palette & design system
├── widgets/
│   ├── drug_search_field.dart# Reusable FDA search input with dropdown results
│   └── slot_card.dart        # Interactive status card for each medicine slot
└── main.dart                 # App initialization & MultiProvider registration

---

## 🛠️ Tech Stack & Packages

- **Flutter & Dart** (Material 3 UI Design)
- **Firebase Auth, Cloud Firestore, Firebase Storage**
- **Firebase Realtime Database REST API** (ESP32 Hardware Bridge)
- **OpenFDA Drug Label REST API** (`http` package)
- **Provider** (State Management)
- **Intl** (Date/Time formatting)
- **Image Picker** (Media handling)
- **Flutter Local Notifications & Telegram Bot API**

---

## ⚙️ Getting Started & Installation

1. **Clone the repository:**
   git clone https://github.com/your-username/smart-medbox.git
   cd smart-medbox/smart_medbox

2. **Install dependencies:**
   flutter pub get

3. **Configure Firebase:**
   Ensure `firebase_options.dart` and `google-services.json` (Android) are placed in their respective directories.

4. **Run the application:**
   flutter run

---