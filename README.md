# Flip Tracker

A Flutter mobile application for tracking buy-and-resell (flipping) items, monitoring profit, and managing pickup locations — all stored locally on-device.

---

## Overview

Flip Tracker helps resellers log every item they buy, track where they picked it up, record when it sells, and see real-time profit analytics. It is built as a semester project for Mobile Application Development (Sem 4) and demonstrates key mobile development concepts including local databases, GPS, camera integration, accelerometer input, and interactive maps.

---

## Features

### Dashboard
- Summary stats: **Total Profit**, **Active Items**, **Items Flipped**, and **Best Category**
- Recent flips list with quick access to item details
- Pull-to-refresh support

### Item Management
- Add items with name, buy price, buy date, platform (e.g. Facebook Marketplace, eBay), category, and notes
- Capture an item photo using the device camera
- Record the GPS pickup location at the time of purchase
- Edit or delete items at any time
- **Shake to clear** — shake the device on the Add/Edit screen to reset the form

### Mark as Sold
- Log sell price, sell date, and selling platform
- Auto-calculates **profit** and **ROI (%)** on save

### Analytics
- Filter sales by a custom date range
- View aggregated: Total Profit, Items Sold, Average ROI
- Per-category breakdown sorted by profit

### Pickup Map
- Google Maps view of all pickup locations pinned to the map
- Tap a pin to see the item name and coordinates

### Categories
Pre-seeded with: Bicycles, Power Tools, Gaming, Gym Equipment, Electronics, Furniture, Clothing, Other

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | [Flutter](https://flutter.dev) (Dart) |
| Local Database | [sqflite](https://pub.dev/packages/sqflite) — SQLite on-device |
| Maps | [google_maps_flutter](https://pub.dev/packages/google_maps_flutter) |
| GPS | [geolocator](https://pub.dev/packages/geolocator) |
| Camera | [image_picker](https://pub.dev/packages/image_picker) |
| Accelerometer | [sensors_plus](https://pub.dev/packages/sensors_plus) |
| Date Formatting | [intl](https://pub.dev/packages/intl) |
| File Paths | [path](https://pub.dev/packages/path) + [path_provider](https://pub.dev/packages/path_provider) |
| UI | Material Design 3 |

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart SDK `^3.10.7`)
- Android Studio with an Android emulator or a physical Android device
- A Google Maps API key (for the map screen)

### Run the app

```bash
# Clone the repository
git clone https://github.com/<your-username>/flip_tracker.git
cd flip_tracker

# Install dependencies
flutter pub get

# Run on a connected Android device or emulator
flutter run
```

> **Note:** This app uses `sqflite` and native device APIs (camera, GPS, accelerometer) which require Android or iOS. Running on Chrome or as a desktop app is not supported.

---

## Project Structure

```
lib/
├── main.dart                   # App entry point & theme
├── database/
│   └── database_helper.dart    # SQLite CRUD operations
├── models/
│   ├── item.dart
│   ├── sale.dart
│   ├── category.dart
│   └── pickup_location.dart
├── screens/
│   ├── splash_screen.dart
│   ├── main_screen.dart        # Bottom nav host
│   ├── dashboard_screen.dart
│   ├── items_list_screen.dart
│   ├── add_edit_item_screen.dart
│   ├── item_detail_screen.dart
│   ├── mark_as_sold_screen.dart
│   ├── analytics_screen.dart
│   └── pickup_map_screen.dart
└── widgets/
    ├── stat_card.dart
    ├── item_tile.dart
    └── category_tile.dart
```

---

## License

This project was built for academic purposes as part of a Mobile Application Development course.
