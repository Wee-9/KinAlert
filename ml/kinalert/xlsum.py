"""Import XL-Sum as bounded JSONL data; never extract or execute archive code."""
import hashlib
import json
import tarfile
from pathlib import Path, PurePosixPath

SOURCE = 'https://huggingface.co/datasets/csebuetnlp/xlsum/resolve/main/data/thai_XLSum_v2.0.tar.bz2'


def import_archive(archive, output):
    archive, output = Path(archive), Path(output)
    if not archive.is_file() or archive.stat().st_size > 100_000_000:
        raise ValueError('missing_or_oversize_archive')
    rows = {s: [] for s in ['train', 'validation', 'test']}
    ids, texts = set(), set()
    with tarfile.open(archive, 'r:bz2') as tar:
        total = 0
        for member in tar:
            path = PurePosixPath(member.name)
            if path.is_absolute() or '..' in path.parts or '\\' in member.name:
                raise ValueError('unsafe_archive_path')
            if member.isdir():
                continue
            if not member.isfile() or member.size > 250_000_000:
                raise ValueError('unsafe_archive_member')
            total += member.size
            if total > 512_000_000:
                raise ValueError('oversize_expanded_archive')
            suffix = path.name.removesuffix('.jsonl').rsplit('_', 1)[-1]
            split = {'train': 'train', 'val': 'validation', 'validation': 'validation', 'test': 'test'}.get(suffix)
            if not split or not path.name.endswith('.jsonl'):
                raise ValueError('unexpected_archive_member')
            with tar.extractfile(member) as stream:
                for line in stream:
                    if len(line) > 2_000_000:
                        raise ValueError('oversize_record')
                    row = json.loads(line)
                    if not isinstance(row, dict) or any(not isinstance(row.get(k), str) or not row[k].strip() for k in ['id', 'text', 'summary', 'title', 'url']):
                        raise ValueError('invalid_record')
                    text_hash = hashlib.sha256(' '.join(row['text'].split()).encode()).hexdigest()
                    if row['id'] in ids or text_hash in texts:
                        raise ValueError('duplicate_record_across_or_within_splits')
                    ids.add(row['id']); texts.add(text_hash)
                    if len(ids) > 20_000:
                        raise ValueError('too_many_records')
                    rows[split].append(row)
    if any(not rows[s] for s in rows):
        raise ValueError('missing_official_split')
    result = {'source': SOURCE, 'license': 'CC-BY-NC-SA-4.0', 'research_only': True,
              'sha256': hashlib.sha256(archive.read_bytes()).hexdigest(), 'archive_bytes': archive.stat().st_size,
              'counts': {s: len(v) for s, v in rows.items()}, 'original_splits_preserved': True}
    output.mkdir(parents=True, exist_ok=True)
    for split, values in rows.items():
        with (output/(split+'.jsonl')).open('w', encoding='utf-8', newline='\n') as f:
            for row in values:
                f.write(json.dumps(row, ensure_ascii=False)+'\n')
    (output/'provenance.json').write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding='utf-8')
    return result
