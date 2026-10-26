# Drill Coach Documentation

Drill Coach is a Flutter app that runs spoken and visual reaction drills for sports training. It keeps the screen awake and calls out each drill by voice, so you can train hands-free.

## Contents

- [Drill types](#drill-types)
- [Settings reference](#settings-reference)
- [Running a drill](#running-a-drill)
- [Project structure](#project-structure)
- [Build locally](#build-locally)
- [Development](#development)
- [Release pipeline](#release-pipeline)

## Drill types

### Colour countdown

A countdown runs from the configured number of seconds. When it ends, a random colour is called out loud and the screen turns that colour. The same colour is not called twice in a row. A new round then starts.

**Beep countdown:** plays the existing beep sound on every countdown second instead of speaking the numbers. The colour call and “Go” are still spoken.

**Beep test mode:** the countdown gets shorter as rounds go on. It is shortened by *Shorten by* seconds every *Every N rounds* rounds, and never drops below 3 seconds.

For example, with a 10s countdown, shortening by 1s every 2 rounds, the countdown lengths are 10, 10, 9, 9, 8, 8 and so on.

### Direction count-up

The timer counts up from 0. At a random moment between the *shortest* and *longest* time, the app calls one of **Left**, **Right**, **Spin right** or **Spin left**. An arrow icon is shown on screen as well.

## Settings reference

| Setting | Applies to | Range | Default |
|---|---|---|---|
| Countdown (seconds) | Colour | 3–60 | 5 |
| Beep countdown | Colour | on/off | off |
| Beep test | Colour | on/off | off |
| Shorten by (seconds) | Colour, beep test | 1–5 | 1 |
| Every N rounds | Colour, beep test | 1–10 | 2 |
| Colours | Colour | at least 2 of Red, Blue, Green, Yellow, Orange, Purple | all |
| Shortest time (seconds) | Direction | 1–120 | 3 |
| Longest time (seconds) | Direction | 1–120 | 8 |
| Rounds | Both | 0–99 (0 = endless) | 0 |

The shortest and longest times are kept consistent: raising the shortest above the longest also raises the longest, and the reverse.

## Running a drill

1. Pick a drill type and adjust the settings.
2. Tap **Start drill**.
3. Use the pause/resume button to pause the timer, or the stop button to return to settings.
4. When the configured number of rounds is complete, the screen shows **Done!**

The screen stays awake for the whole drill (via `wakelock_plus`). Calls are spoken using text-to-speech (`flutter_tts`), and `audioplayers` plays `assets/beep.wav`.

## Project structure

```
lib/
  main.dart              UI: app root, SettingsScreen, DrillScreen
  drill_controller.dart  Drill logic: DrillSettings, DrillController, Speaker/TtsSpeaker
assets/
  beep.wav               Beep sound
  icon.png               Source for the launcher icon
test/
  widget_test.dart       Widget tests
.github/workflows/
  release-apk.yml        Build and release pipeline
```

### Key classes

- **`DrillSettings`** holds all user-configurable values and computes the countdown length for a round (`countdownForRound`).
- **`DrillController`** is a `ChangeNotifier` that ticks once per second, tracks the round, current call and pause/finish state, and speaks through a `Speaker`. The UI rebuilds from it with `ListenableBuilder`.
- **`Speaker`** is an abstraction over speech output. `TtsSpeaker` is the real implementation, and a fake can be injected in tests.
- **`SettingsScreen`** and **`DrillScreen`** are the two screens.

## Build locally

To build a release APK on your machine, install Flutter with Dart `^3.13.5`, Java 17, and the Android SDK. Check that Flutter can find the Android toolchain by running `flutter doctor`, then run these commands from the project root:

```sh
flutter create --platforms=android,macos .
flutter pub get
flutter build apk --release
```

The Android and macOS directories contain Flutter-generated platform scaffolding and are ignored by Git in this project. The `flutter create` command recreates them when missing. Before distributing a build, verify any platform-specific settings, especially the Android application ID (`com.example.drill_coach`), app label, and release signing configuration. Local Android SDK paths and signing credentials should stay local and must not be committed.

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. To install it on a connected Android device, enable USB debugging and run:

```sh
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## Development

Run the app on a connected device or emulator, run the tests, or check for lint issues with:

```sh
flutter run
flutter test
flutter analyze
```

To regenerate launcher icons after changing `assets/icon.png`:

```sh
dart run flutter_launcher_icons
```

## Release pipeline

Every push to `main` triggers [release-apk.yml](../.github/workflows/release-apk.yml), which builds a release APK and publishes it as a GitHub Release tagged `build-<run number>`, with the APK attached.
