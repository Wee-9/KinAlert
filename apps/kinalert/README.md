# KinAlert PWA

Flutter web app for family emergency reporting. The browser bridge handles Firebase Auth, speech, GPS and Web Push; the trusted API is in ../../services/api.

Start with the [project README](../../README.md) and [development guide](../../docs/development.md). Build browser assets with `npm run build` from browser/ before running Flutter. Generated JS bundles are intentionally not committed.

Use `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test` and `flutter build web --release --pwa-strategy=none --no-web-resources-cdn`. CI runs these without credentials or cloud mutations. Real iPhone/iPad acceptance remains separate.
