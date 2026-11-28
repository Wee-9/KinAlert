# Thailand nearby facilities

The current client loads `nearby-thailand-v3.json` (schema 3), merging the unchanged 3,831 v2 facilities with 77 explicit AED nodes from [OpenAEDMap Thailand GeoJSON](https://openaedmap.org/api/v1/countries/TH.geojson). No AED is inferred from a hospital or fire station. `source.aed` includes the URL, raw response SHA256, record count, ODbL licence and **retrievedAt**; the API supplies no upstream Last-Modified, so retrieval is not a publication or survey date. Optional access, openingHours and locationDescription reflect only recorded tags and do not certify current access, opening or operability. Different AED IDs in one building remain distinct.

Refresh/rebuild the AED merge with Python standard library only:

```powershell
python -m unittest discover -s scripts/test -p test_nearby_aed_export.py -v
python scripts/export-nearby-aed.py
```

To refresh all sources, run the Geofabrik v2 export below first and then the AED merge. Review source timestamps/counts/SHA256, rerun client/UI/build checks, and publish the frontend. Keep legacy v1/v2 files available for cached older clients; never put AED/schema3 records into those older filenames. Data remains © OpenStreetMap contributors under ODbL1.0; extracts are provided by Geofabrik and OpenAEDMap. Primary API documentation: https://github.com/openstreetmap-polska/openaedmap-backend and https://raw.githubusercontent.com/openstreetmap-polska/openaedmap-backend/main/api/v1/countries.py.

`nearby-thailand-v2.json` (schema 2) is retained for fire-station-era clients. Publication 2026-11-02T01:12:34Z: 3,831 rows = 1,864 hospitals, 1,668 police, 299 fire stations. `nearby-thailand.json` remains the previous schema-1 two-category catalog for older clients. Do not overwrite that legacy asset with new categories: older clients validate category names strictly. The Geofabrik export command below writes v2; the separate AED merger writes v3.

`nearby-thailand.json` is a real OpenStreetMap subset extracted from the publicly available Geofabrik Thailand shapefiles, not UI fixtures. It contains only hospital/police facility names and point coordinates or area bounding-box centres; these are approximate facility positions, not verified entrances or opening status. Coverage is Geofabrik's extract clipping polygon (with border buffers), not an official national boundary.

© OpenStreetMap contributors. Extract by Geofabrik. This database is available under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/); see [OpenStreetMap attribution/copyright](https://www.openstreetmap.org/copyright). The full derived subset is offered in this same public JSON file.

Source: https://download.geofabrik.de/asia/thailand-latest-free.shp.zip and https://download.geofabrik.de/asia/thailand.poly. `publishedAt` is the archive's HTTP Last-Modified timestamp, not a live status check. `source.layersSha256` records the four actual POI SHP/DBF members; ZIP CRCs are verified before extraction. No claim is made to verify a checksum for the whole archive.

Refresh deliberately from the repository root with Python 3.10+ (standard library only):

```powershell
python -m unittest discover -s scripts/test -p test_nearby_export.py -v
python scripts/export-nearby-places.py
```

The exporter uses verified HTTP ranges, reads only relevant ZIP members, and refuses a server that ignores ranges. Review the new date/counts/source hashes, run nearby client tests and the normal release checks, then publish the updated frontend. Refresh periodically and before a release when a newer extract is needed; there is no automatic background download or job.
