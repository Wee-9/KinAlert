"""Export a dated Thailand hospital/police/fire-station catalog from Geofabrik OSM."""

import argparse
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
import hashlib
import io
import json
import math
from pathlib import Path
import re
import struct
from urllib.request import Request, urlopen
import zipfile

SOURCE = 'https://download.geofabrik.de/asia/thailand-latest-free.shp.zip'
POLY = 'https://download.geofabrik.de/asia/thailand.poly'
AGENT = 'KindAlert-catalog/1.0 (+https://resq-family-pilot.resq-family-2b2c333a.workers.dev)'


class RangeArchive(io.RawIOBase):
    """Seekable remote ZIP; reject ignored ranges instead of downloading the full archive."""

    def __init__(self, url):
        self.url = url
        self.position = 0
        self.downloaded = 0
        with urlopen(Request(url, method='HEAD', headers={'User-Agent': AGENT}), timeout=30) as r:
            self.size = int(r.headers['Content-Length'])
            self.modified = r.headers['Last-Modified']
            self.published_at = parsedate_to_datetime(self.modified).astimezone(timezone.utc).isoformat().replace('+00:00', 'Z')

    def seekable(self):
        return True

    def readable(self):
        return True

    def tell(self):
        return self.position

    def seek(self, offset, whence=0):
        self.position = (0 if whence == 0 else self.position if whence == 1 else self.size) + offset
        if self.position < 0 or self.position > self.size:
            raise ValueError('invalid_archive_seek')
        return self.position

    def read(self, size=-1):
        size = min(self.size - self.position, size if size >= 0 else self.size - self.position)
        if not size:
            return b''
        if size > 64 * 1024 * 1024 or self.downloaded + size > 128 * 1024 * 1024:
            raise ValueError('archive_download_limit')
        start, end = self.position, self.position + size - 1
        headers = {'User-Agent': AGENT, 'Range': f'bytes={start}-{end}', 'If-Unmodified-Since': self.modified}
        with urlopen(Request(self.url, headers=headers), timeout=90) as r:
            if r.status != 206 or r.headers.get('Content-Range') != f'bytes {start}-{end}/{self.size}':
                raise ValueError('server_did_not_honor_range')
            data = r.read(size + 1)
        if len(data) != size:
            raise ValueError('truncated_archive_range')
        self.downloaded += len(data)
        self.position += len(data)
        return data


def read_dbf(blob):
    if len(blob) < 33:
        raise ValueError('truncated_dbf')
    count, header_size, row_size = struct.unpack_from('<IHH', blob, 4)
    if count > 2_000_000 or header_size < 33 or row_size < 2 or len(blob) < header_size + count * row_size:
        raise ValueError('invalid_dbf_header')
    fields, offset = [], 1
    for pos in range(32, header_size - 1, 32):
        if pos + 32 > len(blob):
            raise ValueError('invalid_dbf_fields')
        name = blob[pos:pos + 11].split(b'\0', 1)[0].decode('ascii')
        length = blob[pos + 16]
        fields.append((name, offset, length))
        offset += length
    if offset != row_size or blob[header_size - 1] != 13:
        raise ValueError('invalid_dbf_layout')
    for index in range(count):
        row = blob[header_size + index * row_size:header_size + (index + 1) * row_size]
        if row[0] == 42:
            yield None
        else:
            yield {name: row[start:start + length].decode('utf-8').strip() for name, start, length in fields}


def read_shapes(blob):
    if len(blob) < 100 or struct.unpack_from('>I', blob)[0] != 9994 or struct.unpack_from('>I', blob, 24)[0] * 2 != len(blob):
        raise ValueError('invalid_shp_header')
    pos = 100
    while pos < len(blob):
        if pos + 8 > len(blob):
            raise ValueError('truncated_shp_record')
        size = struct.unpack_from('>I', blob, pos + 4)[0] * 2
        pos += 8
        if size < 4 or pos + size > len(blob):
            raise ValueError('truncated_shp_geometry')
        shape_type = struct.unpack_from('<I', blob, pos)[0]
        if shape_type == 0:
            point = None
        elif shape_type == 1 and size >= 20:
            point = struct.unpack_from('<dd', blob, pos + 4)
        elif shape_type == 5 and size >= 44:
            left, bottom, right, top = struct.unpack_from('<4d', blob, pos + 4)
            point = ((left + right) / 2, (bottom + top) / 2)
        else:
            raise ValueError('unsupported_shp_geometry')
        yield point
        pos += size


def extract_layer(dbf_blob, shp_blob, kind):
    result = []
    for row, point in zip(read_dbf(dbf_blob), read_shapes(shp_blob), strict=True):
        if not row or row.get('fclass') not in ('hospital', 'police', 'fire_station') or point is None:
            continue
        longitude, latitude = point
        if not all(map(math.isfinite, point)) or abs(latitude) > 90 or abs(longitude) > 180:
            continue
        osm_id = row.get('osm_id', '')
        if not re.fullmatch(r'[nwr]?\d{1,20}', osm_id):
            raise ValueError('invalid_osm_id')
        facility_type = row['fclass']
        labels = {'hospital': 'โรงพยาบาล', 'police': 'สถานีตำรวจ', 'fire_station': 'สถานีดับเพลิง'}
        name = row.get('name') or labels[facility_type] + ' (ไม่ระบุชื่อ)'
        result.append({'id': f'gf:{kind}:{osm_id}', 'type': facility_type, 'name': name[:200], 'latitude': round(latitude, 7), 'longitude': round(longitude, 7)})
    return result


def parse_poly(text):
    lines = iter(text.strip().splitlines())
    next(lines)
    polygons = []
    for label in lines:
        label = label.strip()
        if label == 'END':
            break
        ring = []
        for line in lines:
            if line.strip() == 'END':
                break
            x, y = map(float, line.split())
            if not math.isfinite(x) or not math.isfinite(y) or abs(x) > 180 or abs(y) > 90:
                raise ValueError('invalid_coverage_point')
            ring.append([x, y])
        if len(ring) < 3:
            raise ValueError('invalid_coverage_ring')
        if ring[0] != ring[-1]:
            ring.append(ring[0])
        if label.startswith('!'):
            if not polygons:
                raise ValueError('coverage_hole_without_outer')
            polygons[-1].append(ring)
        else:
            polygons.append([ring])
    if not polygons:
        raise ValueError('empty_coverage')
    return {'type': 'MultiPolygon', 'coordinates': polygons}


def build_catalog(archive, poly_text, published_at):
    datetime.fromisoformat(published_at.replace('Z', '+00:00'))
    hashes, places = {}, []
    with zipfile.ZipFile(archive) as z:
        for suffix, kind in [('', 'point'), ('_a', 'area')]:
            base = f'gis_osm_pois{suffix}_free_1'
            members = {}
            for extension in ('dbf', 'shp'):
                name = base + '.' + extension
                info = z.getinfo(name)
                if info.file_size > 256 * 1024 * 1024:
                    raise ValueError('layer_too_large')
                members[extension] = z.read(name)  # zipfile verifies each member's CRC.
                hashes[name] = hashlib.sha256(members[extension]).hexdigest()
            places.extend(extract_layer(members['dbf'], members['shp'], kind))
    places.sort(key=lambda p: p['id'])
    if len({p['id'] for p in places}) != len(places):
        raise ValueError('duplicate_facility_id')
    return {'version': 2, 'publishedAt': published_at, 'license': 'ODbL-1.0', 'attribution': '© OpenStreetMap contributors; extract by Geofabrik', 'source': {'url': SOURCE, 'coverageUrl': POLY, 'layersSha256': hashes}, 'coverage': parse_poly(poly_text), 'places': places}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, default=Path(__file__).resolve().parents[1] / 'apps/kinalert/web/data/nearby-thailand-v2.json')
    args = parser.parse_args()
    archive = RangeArchive(SOURCE)
    with urlopen(Request(POLY, headers={'User-Agent': AGENT}), timeout=30) as r:
        poly_text = r.read(1024 * 1024).decode('utf-8')
    result = build_catalog(archive, poly_text, archive.published_at)
    if len(result['places']) < 100:
        raise ValueError('unexpectedly_small_catalog')
    args.output.parent.mkdir(parents=True, exist_ok=True)
    temporary = args.output.with_suffix('.json.tmp')
    temporary.write_text(json.dumps(result, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')
    temporary.replace(args.output)
    print(json.dumps({'publishedAt': result['publishedAt'], 'places': len(result['places']), 'hospital': sum(p['type'] == 'hospital' for p in result['places']), 'police': sum(p['type'] == 'police' for p in result['places']), 'fire_station': sum(p['type'] == 'fire_station' for p in result['places']), 'downloadedBytes': archive.downloaded, 'catalogBytes': args.output.stat().st_size}))


if __name__ == '__main__':
    main()
