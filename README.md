# Clocky

An ad-free, offline-first Flutter work-hours tracker for Android (and iOS-ready) featuring automatic **0.1-hour (6-minute)** punch alignment, live daily & weekly circular quota gauges, editable time cards, CSV export, a persistent clocked-in notification shade, and a **Cool Night / Warm Day** adaptive theme & home screen widget.

## Key Features
- **0.1-Hour Punch Alignment & Visible Overrides:** Automatically rounds clock-in/out punches to the nearest 6 minutes (configurable to Exact, 5m, 10m, or 15m) with a one-tap **Exact** override on both live punches and time card edits. Always stores and displays the raw timestamp alongside the aligned time.
- **Overview Dashboard:** Real-time sun/moon atmospheric landscape header, live shift stopwatch, unified **Daily** and **Weekly** circular progress rings, and exact **hours & minutes remaining** with one-tap per-week holiday goal adjustments (`40h`, `36h`, `32h`, `24h`, or custom).
- **Time Cards & 3 Time Pickers:** Week-by-week log (configurable week start day, Monday default) with full shift editing and user-selectable **Rolling Wheel**, **Clock Face**, or **Typed Entry** time pickers.
- **CSV Backup & Restore (Supporter Unlock):** Export any week or full history (actual & adjusted times, override flags, durations, decimal hours, notes, plus an embedded `#CLOCKY_POLICY_V1` settings token) and import CSV backups on a new device to restore clocking history, custom weekly goals, and preferences automatically.
- **Android Native Integrations:** Persistent clocked-in notification shade (with custom sun-clock status bar icon, configurable daily/weekly remaining readout, and quick Clock Out action) and an adaptive Light/Dark Android Home Screen Widget.

## Development

```powershell
# Run static analysis & tests
flutter analyze
flutter test

# Build debug APK
flutter build apk --debug

# Run on a connected device or emulator
flutter run
```

See [RELEASE_SIGNING.md](RELEASE_SIGNING.md) for Play Store / App Store signing setup and [PRIVACY.md](PRIVACY.md) for Clocky's zero-tracking privacy policy.
