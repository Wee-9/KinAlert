"""Merge a dated OpenAEDMap Thailand AED extract into the nearby catalog."""

import argparse
import copy
from datetime import datetime, timezone
import hashlib
import json
import math
from pathlib import Path
from urllib.request import Request, urlopen

SOURCE = 'https://openaedmap.org/api/v1/countries/TH.geojson'
MAX_BYTES = 5 * 1024 * 1024


def text(value, limit):
    if not isinstance(value, str):
        return ''
    # Bound UTF-16 length as well, matching the browser's string limits.
    return value.strip().encode('utf-16-le')[:limit * 2].decode('utf-16-le', errors='ignore').strip()


def normalize_aeds(payload):
    if not isinstance(payload, dict) or payload.get('type') != 'FeatureCollection' or not isinstance(payload.get('features'), list) or len(payload['features']) > 100000:
        raise ValueError('invalid_aed_collection')
    places, seen = [], set()
    for feature in payload['features']:
        if not isinstance(feature, dict) or feature.get('type') != 'Feature' or not isinstance(feature.get('properties'), dict):
            raise ValueError('invalid_aed_feature')
        tags = feature['properties']
        if tags.get('emergency') != 'defibrillator' or any(tags.get(k) == 'yes' or tags.get(k + ':emergency') for k in ('disused', 'abandoned', 'demolished', 'construction')):
            continue
        geometry = feature.get('geometry')
        coordinates = geometry.get('coordinates') if isinstance(geometry, dict) else None
        if not isinstance(geometry, dict) or geometry.get('type') != 'Point' or not isinstance(coordinates, list) or len(coordinates) != 2 or not all(isinstance(n, (int, float)) and not isinstance(n, bool) and math.isfinite(n) for n in coordinates):
            raise ValueError('invalid_aed_geometry')
        longitude, latitude = coordinates
        if abs(latitude) > 90 or abs(longitude) > 180:
            raise ValueError('invalid_aed_coordinates')
        osm_type, osm_id = tags.get('@osm_type'), tags.get('@osm_id')
        if osm_type not in ('node', 'way', 'relation') or not isinstance(osm_id, int) or isinstance(osm_id, bool) or not 0 < osm_id <= 2**53 - 1:
            raise ValueError('invalid_aed_osm_identity')
        key = f'osm:{osm_type}:{osm_id}'
        if key in seen:
            raise ValueError('duplicate_aed_id')
        seen.add(key)
        name = text(tags.get('name:th'), 200) or text(tags.get('name'), 200) or 'จุด AED (ไม่ระบุชื่อ)'
        row = {'id': key, 'type': 'aed', 'name': name, 'latitude': latitude, 'longitude': longitude}
        fields = {
            'access': text(tags.get('access'), 100),
            'openingHours': text(tags.get('opening_hours'), 300),
            'locationDescription': text(tags.get('defibrillator:location:th'), 300) or text(tags.get('defibrillator:location'), 300) or text(tags.get('defibrillator:location:en'), 300),
        }
        row.update({key: value for key, value in fields.items() if value})
        places.append(row)
    return sorted(places, key=lambda p: p['id'])


def merge_catalog(base, raw, retrieved_at):
    stamp = datetime.fromisoformat(retrieved_at.replace('Z', '+00:00'))
    if stamp.tzinfo is None or base.get('version') != 2 or base.get('license') != 'ODbL-1.0' or not isinstance(base.get('places'), list):
        raise ValueError('invalid_aed_merge_input')
    aeds = normalize_aeds(json.loads(raw))
    if not aeds:
        raise ValueError('empty_aed_extract')
    result = copy.deepcopy(base)
    result['version'] = 3
    result['attribution'] = '© OpenStreetMap contributors; extracts by Geofabrik and OpenAEDMap'
    result['source']['aed'] = {'url': SOURCE, 'retrievedAt': retrieved_at, 'sha256': hashlib.sha256(raw).hexdigest(), 'recordCount': len(aeds), 'license': 'ODbL-1.0'}
    result['places'].extend(aeds)
    if len({p['id'] for p in result['places']}) != len(result['places']):
        raise ValueError('duplicate_merged_facility_id')
    result['places'].sort(key=lambda p: p['id'])
    return result


def main():
    root = Path(__file__).resolve().parents[1]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--base', type=Path, default=root / 'apps/kinalert/web/data/nearby-thailand-v2.json')
    parser.add_argument('--output', type=Path, default=root / 'apps/kinalert/web/data/nearby-thailand-v3.json')
    args = parser.parse_args()
    if args.output.resolve() == args.base.resolve() or args.output.name in ('nearby-thailand.json', 'nearby-thailand-v2.json'):
        raise ValueError('refuse_to_overwrite_legacy_catalog')
    request = Request(SOURCE, headers={'User-Agent': 'KindAlert-catalog/1.0 (+https://resq-family-pilot.resq-family-2b2c333a.workers.dev)', 'Accept': 'application/geo+json'})
    with urlopen(request, timeout=30) as response:
        raw = response.read(MAX_BYTES + 1)
    if len(raw) > MAX_BYTES:
        raise ValueError('aed_extract_too_large')
    retrieved_at = datetime.now(timezone.utc).isoformat(timespec='seconds').replace('+00:00', 'Z')
    result = merge_catalog(json.loads(args.base.read_text(encoding='utf-8')), raw, retrieved_at)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    temporary = args.output.with_suffix('.json.tmp')
    temporary.write_text(json.dumps(result, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')
    temporary.replace(args.output)
    print(json.dumps({'version': 3, 'total': len(result['places']), 'aed': result['source']['aed']['recordCount'], 'aedRetrievedAt': retrieved_at, 'sourceSha256': result['source']['aed']['sha256'], 'catalogBytes': args.output.stat().st_size}))


if __name__ == '__main__':
    main()
