# Fix nearby search availability

User follow-up: iPhone screenshot shows GPS/OSM tiles working, but no facilities and a search-service error. Preserve the approved map flow and fix the failed data dependency.

## Evidence and decision
- Main Overpass POST returns 502 with workers busy/queue full. Browser on the deployed origin: main GET and Private.coffee POST time out; mail.ru POST returns 504. No successful public-query dependency has been demonstrated.
- Geofabrik Thailand OSM extract HEAD succeeds, supports byte ranges, last-modified 2026-11-01, archive 729,726,317 bytes. Download only POI point/area members via verified HTTP ranges rather than the full road archive.
- Use a genuine, attributed, dated Thailand facility catalog shipped as a same-origin public asset. Compute nearest places locally after GPS, avoiding the failed external API within the catalog's coverage. Outside coverage retain the existing Overpass path. Do not label the dated extract as live or fabricate facility records.
- No backend, paid provider, credentials, background GPS, or SOS changes. Frontend publication will be handled only after a concrete build/result is ready.

## Task 1: repeatable real-data catalog
Files: scripts/export-nearby-places.py; scripts/test/test_nearby_export.py; apps/kinalert/web/data/nearby-thailand.json.
- [x] Test DBF/SHP point/area extraction, deleted rows, filter to hospital/police, invalid coordinates, deterministic IDs, coverage and provenance; verify RED. Snapshot schema does not carry live closed/open status; do not claim filtering that status from the extract.
- [x] Implement bounded HTTP-range ZIP reader, CRC checks via zipfile, layer SHA256, source publication date and ODbL attribution; extract only relevant POIs; verify tests GREEN (4/4).
- [x] Download actual source members, create catalog and validate named results near fixed public Bangkok/Pathum Thani test coordinates. 3531 records, 575392 bytes, archive publication 2026-11-01T02:46:19Z; only 10792116 bytes transferred. Bangkok174/PathumThani25 nearby entries before cap.

## Task 2: reliable client path
Files: browser/src/nearby.mjs, browser/test/nearby.test.mjs, lib/screens/nearby_screen.dart, test/nearby_ui_test.dart; bridge tests as needed.
- [x] Add failing tests for covered positions using catalog without external requests, outside coverage using Overpass, partial/invalid snapshot, reset/cancellation and source-date display.
- [x] Load/cache only public catalog (no user GPS persisted), validate its schema/provenance, filter/reuse distance dedup logic, display dated-source label; improve service-error copy so it does not imply GPS permission failure. Successful cache retained; failure cooldown now starts after response (verified RED→GREEN).
- [x] Verify actual catalog requests and distances/directions in release browser. Real catalog, browser-emulated GPS14.0,100.64; 25 entries/18hospitals/7police, one same-origin catalog request, zero Overpass requests (network blocked deliberately), first popup destination13.9938724,100.6529349 correct. No fixtures in final data asset; identity/home alone stubbed for isolated QA.

## Task 3: verification and delivery
- [x] Run full scripts/check.ps1 and independent code review; no critical/important findings. Exit0, contract7/API43/browser47/Flutter38 pass, one optional visual capture skip; analyze clean; release build succeeds. Python exporter4/4 separately passed.
- [x] Update todo/docs with real counts, source date, validation and remaining device/publication limits.
- [x] Preserve unrelated brand/profile/ML changes; no broad commit/reset. Concrete frontend build prepared at apps/kinalert/build/web.
- [x] Publish after user authorization: frontend4dbbf7bb-33ef-4567-8029-5a8c337fe765 on original production URL; 15 HTTPS asset hashes match; production-origin browser real catalog/GPS emulation/filter/popup verified, Overpass0requests. No API deployment.
- [ ] Verify GPS on the user's actual iPhone after reopening the updated app; browser-emulated coordinates are not device certification.

## Review limitations
Independent reviewer ran Python4/4 and nearby13/13. Minor deferred: the HTTP-range guards were exercised in the real download, but automated mock tests for every ignored-range/content-range/truncated/size-limit path and automatic integration of the optional Python exporter suite into the Node/Flutter check remain future maintenance. Export refresh/tests are documented manual commands; no Python dependency was added to the app runtime or normal check workflow.
