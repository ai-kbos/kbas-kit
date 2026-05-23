# Pitfalls — Mobile (iOS / Android / React Native / Flutter)

> Author: Gautam V · Version: 1.0.0

## Cross-cutting

- **Token / refresh-token in plain storage** — Keychain (iOS) / Keystore (Android) only.
- **No certificate pinning** for mTLS / sensitive APIs (where threat model demands it).
- **PII in crash reports** — strip before upload.
- **Logging in release builds** — guard with build config.
- **Network code on the main thread** — UI freezes.
- **Deep links without intent / universal-link verification** — phishing surface.
- **Background tasks killing battery** — respect the platform's task scheduler.

## iOS

- **Force unwraps `!`** — guard or `if let`.
- **App Transport Security exceptions** — minimize.
- **`NSCache` confused with `Set`** — no eviction guarantees.
- **`URLSession` per call** — share with config.

## Android

- **Activity / Fragment leaks via inner classes** — static + WeakReference, or move state.
- **Network on the main thread** — `StrictMode` to detect.
- **Shared prefs for sensitive data** — EncryptedSharedPreferences or DataStore with encryption.
- **`Context` leaks** in singletons.

## React Native

- **JS thread doing heavy work** — push to native or use Hermes.
- **`AsyncStorage` for secrets** — use `react-native-keychain` / encrypted storage.
- **Blocking native modules without TurboModules.**
- **Image lists without `recycler`-style virtualization.**

## Flutter

- **`setState` deep in the tree** — use a state-management lib.
- **Build methods doing async work** — pre-resolve before build.
- **`ListView` vs `ListView.builder`** mixed up.
- **Platform-specific code via `Platform.isXXX`** spread everywhere — abstract.

## Release

- **No symbolication for crashes.**
- **Hardcoded API URLs** — env-aware build.
- **Beta vs prod bundle ids identical** — separate.
