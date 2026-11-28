import importlib.util
import io
import math
from pathlib import Path
import struct
import unittest
import zipfile

SPEC = importlib.util.spec_from_file_location('nearby_export', Path(__file__).parents[1] / 'export-nearby-places.py')
exporter = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(exporter)


def dbf(rows):
    fields = [('osm_id', 15), ('fclass', 16), ('name', 80)]
    header_length = 32 + 32 * len(fields) + 1
    record_length = 1 + sum(length for _, length in fields)
    header = bytearray(32)
    header[0] = 3
    struct.pack_into('<IHH', header, 4, len(rows), header_length, record_length)
    result = bytearray(header)
    for name, length in fields:
        field = bytearray(32)
        field[:len(name)] = name.encode()
        field[11] = ord('C')
        field[16] = length
        result.extend(field)
    result.extend(b'\r')
    for row in rows:
        result.extend(b'*' if row.get('deleted') else b' ')
        for name, length in fields:
            result.extend(str(row.get(name, '')).encode('utf-8').ljust(length, b' '))
    return bytes(result) + b'\x1a'


def shapes(points, area=False):
    result = bytearray(100)
    struct.pack_into('>I', result, 0, 9994)
    struct.pack_into('<II', result, 28, 1000, 5 if area else 1)
    for index, coords in enumerate(points, 1):
        if coords is None:
            record = struct.pack('<I', 0)
        elif area:
            record = struct.pack('<I4dII', 5, *coords, 1, 0)
        else:
            record = struct.pack('<Idd', 1, *coords)
        result.extend(struct.pack('>II', index, len(record) // 2))
        result.extend(record)
    struct.pack_into('>I', result, 24, len(result) // 2)
    return bytes(result)


class NearbyExportTests(unittest.TestCase):
    def test_includes_named_and_unnamed_fire_stations_from_point_and_area_layers(self):
        rows = [{'osm_id': '991', 'fclass': 'fire_station', 'name': 'สถานีดับเพลิงจริง'}, {'osm_id': '992', 'fclass': 'fire_station', 'name': ''}]
        points = exporter.extract_layer(dbf(rows), shapes([(100.5, 13.75), (100.6, 13.8)]), 'point')
        self.assertEqual(len(points), 2)
        self.assertEqual(points[0]['type'], 'fire_station')
        self.assertEqual(points[1]['name'], 'สถานีดับเพลิง (ไม่ระบุชื่อ)')
        areas = exporter.extract_layer(dbf(rows[:1]), shapes([(100, 13, 102, 15)], area=True), 'area')
        self.assertEqual((areas[0]['id'], areas[0]['latitude'], areas[0]['longitude']), ('gf:area:991', 14, 101))

    def test_extracts_hospital_police_points_and_area_centres_with_traceable_ids(self):
        self.assertTrue(hasattr(exporter, 'extract_layer'))
        rows = [{'osm_id': '123', 'fclass': 'hospital', 'name': 'โรงพยาบาลจริง'}, {'osm_id': '456', 'fclass': 'police', 'name': 'สถานีตำรวจ'}, {'osm_id': '789', 'fclass': 'pharmacy', 'name': 'Pharmacy'}]
        result = exporter.extract_layer(dbf(rows), shapes([(100.5, 13.75), (100.6, 13.8), (100.5, 13.8)]), 'point')
        self.assertEqual([p['id'] for p in result], ['gf:point:123', 'gf:point:456'])
        self.assertEqual(result[0]['name'], 'โรงพยาบาลจริง')
        self.assertEqual((result[0]['latitude'], result[0]['longitude']), (13.75, 100.5))
        area = exporter.extract_layer(dbf(rows[:1]), shapes([(100, 13, 102, 15)], area=True), 'area')
        self.assertEqual((area[0]['latitude'], area[0]['longitude'], area[0]['id']), (14, 101, 'gf:area:123'))

    def test_skips_deleted_invalid_and_null_geometries_and_rejects_truncated_or_misaligned_layers(self):
        self.assertTrue(hasattr(exporter, 'extract_layer'))
        rows = [{'osm_id': str(i), 'fclass': 'hospital', 'deleted': i == 1} for i in range(1, 5)]
        self.assertEqual(exporter.extract_layer(dbf(rows), shapes([(100, 13), (math.nan, 13), (100, 91), None]), 'point'), [])
        with self.assertRaises(ValueError):
            exporter.extract_layer(dbf(rows), shapes([(100, 13)]), 'point')
        with self.assertRaises(ValueError):
            exporter.extract_layer(dbf(rows), shapes([(100, 13)] * 4)[:-2], 'point')

    def test_poly_coverage_preserves_outer_and_hole_and_requires_closed_rings(self):
        self.assertTrue(hasattr(exporter, 'parse_poly'))
        coverage = exporter.parse_poly('thailand\n1\n97 5\n106 5\n106 21\n97 21\nEND\n!1\n100 10\n101 10\n101 11\n100 11\nEND\nEND\n')
        self.assertEqual(coverage['type'], 'MultiPolygon')
        self.assertEqual(len(coverage['coordinates'][0]), 2)
        self.assertEqual(coverage['coordinates'][0][0][0], coverage['coordinates'][0][0][-1])

    def test_archive_catalog_carries_checksums_publication_and_odbl_with_only_facility_rows(self):
        self.assertTrue(hasattr(exporter, 'build_catalog'))
        archive = io.BytesIO()
        with zipfile.ZipFile(archive, 'w') as z:
            for suffix, area in [('', False), ('_a', True)]:
                base = f'gis_osm_pois{suffix}_free_1'
                z.writestr(base + '.dbf', dbf([{'osm_id': '123', 'fclass': 'hospital', 'name': 'Named facility'}]))
                z.writestr(base + '.shp', shapes([(100, 13, 102, 15)] if area else [(100, 13)], area))
        archive.seek(0)
        result = exporter.build_catalog(archive, 'thailand\n1\n97 5\n106 5\n106 21\n97 21\nEND\nEND\n', '2026-11-01T02:46:19Z')
        self.assertEqual(result['version'], 2)
        self.assertEqual(result['publishedAt'], '2026-11-01T02:46:19Z')
        self.assertEqual(result['license'], 'ODbL-1.0')
        self.assertEqual(len(result['places']), 2)
        self.assertEqual(len(result['source']['layersSha256']), 4)
        self.assertIn('OpenStreetMap', result['attribution'])


if __name__ == '__main__':
    unittest.main()
