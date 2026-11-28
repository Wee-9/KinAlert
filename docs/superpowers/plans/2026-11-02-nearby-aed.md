# Add nearby AED points

User requests AED points with markers, filter and directions matching other facilities. Reuse the existing 10 km/map/list flow; green heart/lightning markers and an AED chip.

## Data decision and constraints
Geofabrik's current free shapefile specification does not expose defibrillators. OpenAEDMap's documented country GeoJSON endpoint https://openaedmap.org/api/v1/countries/TH.geojson returned HTTP200 with77 real OSM emergency=defibrillator point features. Download once while exporting, preserve a source hash and retrieval timestamp (the API supplies no Last-Modified). Do not call that timestamp an upstream publication/survey date. Retain access/opening_hours/defibrillator:location where present. Do not infer AED from hospital/fire tags, infer availability, or collapse distinct AED IDs at the same building/floor coordinates.

No new provider API key/paid service/backend/user data upload. Runtime uses a same-origin catalog. Keep v1/v2 byte-for-byte for old clients; v3 adds AED IDs and provenance. Outside coverage retain Overpass with emergency=defibrillator and the same metadata semantics.

## Tasks
- [ ] TDD: new scripts/export-nearby-aed.py and scripts/test/test_nearby_aed_export.py normalize country GeoJSON, reject malformed/duplicate/invalid points, exclude disused/non-AED features, whitelist bounded display fields and record source URL/SHA/retrievedAt. Merge real v2 base into schema3 web/data/nearby-thailand-v3.json, never overwrite v1/v2.
- [ ] TDD: browser supports aed from emergency tags/v3 OSM IDs, access/details and retrieval metadata; keeps per-type cap and distinct AED IDs; old catalog tests and cancellation remain.
- [ ] TDD: Flutter AED chip/card icon/green, filter/routes/date and access/hour/location text, unknown stays unspecified. Leaflet safe popup uses textContent for all source details, accessible labels updated.
- [ ] Verify real country data around fixed public Bangkok/Pathum Thani points, empty/restricted cases, map/list/route on390×844 and768×1024. Browser GPS is emulated, not user's device.
- [ ] Run appropriate full/scoped suites and independent review. Freeze a verified published frontend baseline to avoid publishing in-progress AI changes; guard current production version before deploy. Publish same frontend origin, verify asset hashes and legacy hashes, record limitations and source refresh commands.

Sources checked: [OpenAEDMap backend](https://github.com/openstreetmap-polska/openaedmap-backend), [country API implementation](https://raw.githubusercontent.com/openstreetmap-polska/openaedmap-backend/main/api/v1/countries.py), [OSM tag/access documentation](https://wiki.openstreetmap.org/wiki/Tag:emergency=defibrillator), [Geofabrik free format](https://download.geofabrik.de/osm-data-in-gis-formats-free.pdf).
