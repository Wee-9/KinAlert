# Nearby map implementation plan

> Execute inline using superpowers:executing-plans. User explicitly authorized implementation; no additional approval required. Preserve existing uncommitted work and do not publish or commit unrelated files.

**Goal:** Add the KindAlert map menu with nearby hospitals/police, straight-line distances and directions.
**Architecture:** Browser-only NearbyController holds independent ephemeral location/results. Flutter snapshots it through AppBridge; a same-origin Leaflet iframe renders the same filtered places.
**Tech stack:** Flutter web, Dart JS interop, JavaScript, Leaflet 1.9.4, OpenStreetMap/Overpass.
**Spec:** docs/superpowers/specs/2026-11-02-nearby-map-design.md

## Constraints and review focus
- Preserve existing SOS/family/notification/auth behavior and all existing dirty files.
- No geolocation on navigation, no tracking, no storage, no AI/API credentials in the map request.
- Fixed radius 10,000 m; distances are straight line; Google Maps supplies origin when directions open.
- Escape external names using textContent; sanitize coordinates; reject partial Overpass responses.
- Verify permission failure, stale responses after logout, offline/query failures, empty filter results, narrow/large text layouts.

## Task 1 — nearby data/controller
Files: browser/src/nearby.mjs, browser/test/nearby.test.mjs.
Interfaces: distanceMeters(a,b), normalizePlaces(payload,origin), directionsUrl(place), NearbyController({locate,fetcher,now}).state/load()/reset().
- [x] Add failing tests for node/way/relation normalization, distance sorting, tag filtering, bounded request, failures, single flight/cache and reset races; run node --test.
- [x] Implement normalized output {id,type,name,latitude,longitude,distanceMeters}, status/error, timeout and cache; rerun tests. Nine targeted cases passed, including 406/429 cooldown (RED→GREEN).

## Task 2 — map menu and bridge
Files: lib/kin_alert_app.dart, lib/screens/nearby_screen.dart, lib/ui/nearby_map*.dart, browser/src/family.mjs; test/nearby_ui_test.dart.
Interfaces: snapshot.nearby {status,error,location,places,updatedAt}; nearbyLoad and nearbyDirections {id}; directions IDs must resolve against current results.
- [x] Write failing UI tests for navigation, explicit GPS action, filters, distance/route actions and errors.
- [x] Add menu and responsive page; conditional map view uses encoded hash data to local nearby-map.html; integrate controller reset with clearPrivate.
- [x] Run Flutter test and analyze; verify existing navigation still works. Six map tests, 37 total Flutter tests passed (one optional visual test skipped); analyzer clean.

## Task 3 — interactive map and delivery
Files: browser/src/nearby-map.mjs, browser/package*.json, browser/build.mjs, web/nearby-map.html, web/nearby-map.css, docs/nearby-map.md, todo.md.
- [x] Bundle pinned Leaflet and CSS locally, draw user/accuracy and filtered markers with safe popup content/directions; add recenter and tile error UI.
- [x] Run full scripts/check.ps1 and inspect a local release build in browser at mobile/tablet sizes with labelled fixture. Exit 0: contract 7, API 43, browser 43, Flutter 37 pass/1 optional skip; analyzer clean; release build succeeds.
- [ ] Verify a live Overpass query and real-device GPS. Attempted fixed-coordinate queries returned 406/502 (main) and 429 (one alternate probe). External verification remains pending; implementation does not fake successful results.
- [x] Request fresh code review, resolve material findings, update task evidence/limitations and deliver paths. No deploy requested. Independent reviewer found no important/critical issues; real iframe/filter/popup/tile-error/retry behavior then verified using release browser QA.

## Execution evidence and decisions
- RED runs: nearby API initially undefined; map menu initially absent; delayed logout reset and 30-second cooldown tests each failed before their fixes.
- Added FittedBox around the existing app-bar brand for narrow displays; added transparent Material inside KinCard to resolve Flutter ListTile ink assertion exposed by Settings navigation. Readiness link now points to Settings index 4.
- Kept the shared checkout and existing branch because brand/profile/ML changes were already in progress; never reset or commit unrelated changes. Concurrent profile changes briefly broke their own tests/lints; only automatic curly-brace formatting was applied to unblock checks, and subsequent Flutter suite was green.
- Maps URLs use destination only so Google Maps can choose a fresh origin rather than the old search snapshot. Successful query cache is 60 seconds; failed query cooldown is 30 seconds from request start. No automatic retry, fallback provider chain or deployment.
- Browser QA with labelled fixtures: actual OSM tiles loaded, popup destination was 13.751,100.5; police filter removed hospital markers and left one iframe; tablet/recenter, forced tile failures/retry, and permission failure all passed. Screenshots in .tools/qa/nearby-{phone,tablet,permission-denied}.png.
- Live data verification remains external: fixed-coordinate requests to main Overpass returned 406/502; one probe to Private.coffee returned 429. No actual user GPS, credentials, production accounts or push were used. Do not claim live facility search passed.
