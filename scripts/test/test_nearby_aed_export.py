import importlib.util
import json
from pathlib import Path
import unittest

SPEC = importlib.util.spec_from_file_location('aed_export', Path(__file__).parents[1] / 'export-nearby-aed.py')
exporter = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(exporter)


def feature(osm_id=1, **tags):
    return {'type': 'Feature', 'geometry': {'type': 'Point', 'coordinates': [100.5, 13.75]}, 'properties': {'@osm_id': osm_id, '@osm_type': 'node', 'emergency': 'defibrillator', **tags}}


class AedExportTests(unittest.TestCase):
    def test_preserves_only_recorded_access_hours_location_and_real_osm_identity(self):
        self.assertTrue(hasattr(exporter, 'normalize_aeds'))
        f = feature(access='customers', opening_hours='24/7', **{'defibrillator:location': 'Inside gate N1', 'phone': 'not-needed', 'image': 'not-needed'})
        rows = exporter.normalize_aeds({'type': 'FeatureCollection', 'features': [f, feature(2)]})
        self.assertEqual(rows[0], {'id': 'osm:node:1', 'type': 'aed', 'name': 'จุด AED (ไม่ระบุชื่อ)', 'latitude': 13.75, 'longitude': 100.5, 'access': 'customers', 'openingHours': '24/7', 'locationDescription': 'Inside gate N1'})
        self.assertNotIn('openingHours', rows[1])
        self.assertNotIn('access', rows[1])
        self.assertNotIn('available', rows[0])
        self.assertEqual(len(rows), 2, 'different AED IDs at the same position must remain separate')

    def test_explicit_aed_only_skips_retired_and_never_guesses_aed_at_hospitals(self):
        self.assertTrue(hasattr(exporter, 'normalize_aeds'))
        hospital = feature(3, amenity='hospital', emergency='no')
        retired = feature(4, **{'disused:emergency': 'defibrillator'})
        rows = exporter.normalize_aeds({'type': 'FeatureCollection', 'features': [hospital, retired, feature(5, disused='yes'), feature(6, name='เครื่อง AED จริง')]})
        self.assertEqual([r['id'] for r in rows], ['osm:node:6'])
        self.assertEqual(rows[0]['name'], 'เครื่อง AED จริง')

    def test_rejects_invalid_payload_coordinates_and_duplicate_ids(self):
        self.assertTrue(hasattr(exporter, 'normalize_aeds'))
        bad = feature()
        bad['geometry']['coordinates'] = [100.5, 999]
        missing_geometry = feature(3)
        missing_geometry['geometry'] = None
        for payload in [{}, {'type': 'FeatureCollection', 'features': [bad]}, {'type': 'FeatureCollection', 'features': [missing_geometry]}, {'type': 'FeatureCollection', 'features': [feature(), feature()]}]:
            with self.assertRaises(ValueError):
                exporter.normalize_aeds(payload)

    def test_v3_merge_preserves_base_and_records_hash_and_retrieval_not_publication_date(self):
        self.assertTrue(hasattr(exporter, 'merge_catalog'))
        base = {'version': 2, 'publishedAt': '2026-11-02T01:12:34Z', 'license': 'ODbL-1.0', 'attribution': '© OpenStreetMap contributors; Geofabrik', 'source': {'url': 'base'}, 'coverage': {'type': 'MultiPolygon', 'coordinates': []}, 'places': [{'id': 'gf:point:123', 'type': 'hospital'}]}
        original = json.loads(json.dumps(base))
        raw = json.dumps({'type': 'FeatureCollection', 'features': [feature()]}).encode()
        result = exporter.merge_catalog(base, raw, '2026-11-02T03:00:00Z')
        self.assertEqual(base, original)
        self.assertEqual(result['version'], 3)
        self.assertEqual(result['publishedAt'], original['publishedAt'])
        self.assertEqual(result['source']['aed']['retrievedAt'], '2026-11-02T03:00:00Z')
        self.assertEqual(len(result['source']['aed']['sha256']), 64)
        self.assertEqual(len(result['places']), 2)
        self.assertNotIn('publishedAt', result['source']['aed'])


if __name__ == '__main__':
    unittest.main()
