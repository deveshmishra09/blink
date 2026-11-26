# blink

Blink is a Flutter app for scheduling and customizing breaks.

## Source layout

- `lib/main.dart` starts the app; `lib/app/` contains the root app widget.
- `lib/features/breaks/data/` contains the native platform-channel adapter.
- `lib/features/breaks/domain/` contains working-hours schedule logic.
- `lib/features/breaks/presentation/` contains the home screen, its settings
  tabs, and break UI widgets.
- `test/features/` contains focused tests for break-domain behavior.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
