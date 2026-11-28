# Add nearby fire stations

User asks to add fire stations to the existing nearby-map menu. Reuse all current location, 10 km radius, distance, filter and directions behavior; orange flame markers distinguish the added type. No new provider, API, emergency dispatch or AI behavior.

- [x] Tests first: Python5/5 and nearby15/15 RED→GREEN, fire point/area/unnamed/query/catalog/filter/directions and per-type cap protection verified. Flutter narrow/large-text coverage retained.
- [x] Export real Geofabrik POI data to `web/data/nearby-thailand-v2.json`, schema2, publication2026-11-02T01:12:34Z, 3831 rows (1864/1668/299), 629255 bytes. v1 hash matches previous deployment exactly.
- [x] Update controller, Leaflet orange flame marker/popup, Flutter chips/cards/icons and accessible map labels. Retain100/type in snapshot; take100 after filtering in UI so map/list agree without dropping rarer categories early.
- [x] Run scoped checks: frozen baseline browser49/49 and Flutter39pass/optional1skip, analyzer clean, release build succeeds. Independent reviewer found no important/critical. Real-data browser390×844/768×1024 filter/marker/popup passed.
- [x] Publish frontend454ef243-8372-4287-ae1f-53bb93a841fc from `.tools/staging/nearby-fire-app/build/web`; prior live baseline4e74a868-9506-4709-9563-f82384dc617e checked immediately before deployment. 22 HTTPS asset hashes match staged build; production-origin QA fire1/others0, correct destination13.9401765,100.5892171, zeroOverpass. GPS emulated at public PathumThani centre; physical-device QA remains for user.

Root shared full-check was run and reported browser expected-red `sender AI polling exposes terminal incident status so a closed incident cannot auto-open calls` (50tests/49pass/1fail). Staged full Flutter initially also found 5 expected-red incident_facts_test.dart assertions (names recorded in docs/nearby-map.md). Those unfinished AI tests/code were not changed in root and were explicitly excluded from the frozen legacy frontend's scoped validation; no claim of a green whole-checkout suite. No API/AI deployment or broad commit/reset.

Current checkout also contains a UI refresh and an incident-AI implementation plan. Preserve those changes and inspect publication readiness before deploying a shared build. No reset, broad commit, API publish or unrelated fixes.
