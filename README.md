# facility_manager

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
"# APPS"

## Quan Ly Co So Vat Chat (Facility/Asset Management)

Multi-platform Flutter app for managing facilities, assets, borrowing, reports.

### Features:

- Role-based dashboard (Admin/Checker/User)
- CRUD for facilities, devices, accounts
- Borrow/return tracking
- Reports with PDF export
- Firebase Firestore realtime sync
- Responsive GridView UI

### Tech Stack:

- Flutter/Dart
- Firestore
- jsPDF for export

### Quick Start:

```bash
flutter pub get
flutter run
```

### Structure:

- `lib/`: Core pages, services
- `assets/`: Images, fonts
- See app_screens_mockup.puml for UI flow
- ERD: erd_plantuml.puml

Configure Firebase locally (keys in .gitignore).
