# লামিয়া টেইলার্স (Lamiya Tailors)

An offline-first Bengali Flutter Android app designed for **লামিয়া টেইলার্স** with a high-contrast, large-button interface tailored for tapping and voice input.

## Shop Information
- **Name:** লামিয়া টেইলার্স (Lamiya Tailors)
- **Address:** ৪ নং রোড, ১০ নং সেক্টর, উত্তরা, ঢাকা
- **Phone:** `01610311473` (`০১৬১০-৩১১৪৭৩`)
- **Facebook:** [facebook.com/marjia.akter.5437](https://facebook.com/marjia.akter.5437)

## Features
- **High-Contrast, Large-Button Bengali UI:** Bundled offline `Hind Siliguri` font (`assets/fonts/`) with deep emerald (`#0B5D4B`), maroon retail accent (`#881337`), and 56–76dp touch targets.
- **Preset Tailoring Services:**
  - নরমাল থ্রি পিস সেলাই — `300৳`
  - নরমাল ব্লাউজ সেলাই — `300৳`
  - নরমাল পাইপিন থ্রি পিস — `400৳`
  - কাট পাইপিন থ্রি পিস সেলাই — `500৳`
  - ডাবল পার্ট জর্জেট জামা — `600৳`
  - ছোটখাটো মেরামত ও সেলাই — `100৳`
  - জরুরি ফি — `100–250৳` (picker + custom amount)
- **Retail Sale Presets:**
  - লিলেন গজ কাপড় — `110৳/গজ` (`0.5` yard stepper + quick chips)
  - জমজম/বাটিক থ্রি পিস — `650৳`
  - বোরকা ও আবায়া — `1200৳`
- **Tap-to-Select Inch Measurement Pad:** Dedicated tabs for **জামা**, **ব্লাউজ**, **সালোয়ার**, **পেটিকোট**, and **বোরকা** with whole-inch grids, fraction chips (`০`, `¼`, `½`, `¾`), `±1` / `±½` steppers, style chips, and voice-enabled notes.
- **Bengali Speech-to-Text:** Voice input button for customer names (`bn_BD` with `bn_IN` fallback) plus returning customer lookup by phone number with one-tap measurement recall.
- **Digital চালান রশিদ & WhatsApp Share:** Auto-incrementing Challan No (`1001+`), Order/Delivery dates, Total/Advance/Due calculation, high-res PNG capture via `RepaintBoundary`, WhatsApp image sharing (`share_plus`), and direct `wa.me` chat shortcut.
- **Offline SQLite Database:** Local persistence via `sqflite` with instant search across customer name, Challan No, and phone number (supports both Bengali and English digits), order status updates (`চলমান`, `রেডি`, `ডেলিভারি`), balance collection, and JSON backup export.

## Project Structure
```text
lib/
  main.dart
  core/        # constants, Bengali formatting helpers, theme
  models/      # OrderItem, GarmentMeasurement, OrderRecord, ShopStats
  data/        # offline SQLite DatabaseHelper
  services/    # Bengali VoiceService, ReceiptShareService (PNG/WhatsApp)
  widgets/     # Inch pad, Challan receipt card, dialogs, big buttons
  screens/     # Home, New Order, Measurements, Customer/Payment, Receipt, List, Shop Info
```

## Build & Test
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

> **Note:** Release APKs built with default project settings are signed with debug keys for testing/sideloading. Configure your own release keystore in `android/app/build.gradle.kts` before publishing to the Play Store.
