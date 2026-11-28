import collections
import hashlib
import re
import unicodedata
from .seeds import SEEDS, BACKGROUNDS, TAILS, REQUESTS

LABELS = ['medical', 'police', 'fire']


def _is_combining_mark(character):
    return unicodedata.category(character).startswith('M')


def normalize(text):
    return ' '.join(unicodedata.normalize('NFC', text).lower().split())


def passage_candidates(text, *, max_chunk_chars=None, overlap_chars=None):
    """Return source spans; optional bounded overlapping windows handle long unpunctuated speech."""
    result = []
    for match in re.finditer(r'[^\n.!?。]+[.!?。]?', text):
        raw = match.group(); trimmed = raw.strip()
        if not trimmed:
            continue
        start = match.start() + len(raw) - len(raw.lstrip())
        end = start + len(trimmed)
        if not max_chunk_chars or end - start <= max_chunk_chars:
            result.append({'start': start, 'end': end, 'text': text[start:end]})
            continue
        overlap = overlap_chars if overlap_chars is not None else max_chunk_chars // 3
        if overlap <= 0 or overlap >= max_chunk_chars:
            raise ValueError('invalid_window_overlap')
        cursor = start
        while cursor < end:
            limit = min(cursor + max_chunk_chars, end)
            if limit < end:
                boundary = text.rfind(' ', cursor + max_chunk_chars // 2, limit)
                if boundary > cursor:
                    limit = boundary
            chunk_start = cursor
            while chunk_start > start and _is_combining_mark(text[chunk_start]):
                chunk_start -= 1
            while chunk_start < limit and text[chunk_start].isspace():
                chunk_start += 1
            chunk_end = limit
            while chunk_end < end and _is_combining_mark(text[chunk_end]):
                chunk_end += 1
            while chunk_end > chunk_start and text[chunk_end - 1].isspace():
                chunk_end -= 1
            if chunk_start < chunk_end:
                result.append({'start': chunk_start, 'end': chunk_end,
                               'text': text[chunk_start:chunk_end]})
            if limit >= end:
                break
            cursor = max(cursor + 1, limit - overlap)
            while cursor < end and text[cursor].isspace():
                cursor += 1
    return result


def multi_granularity_candidates(text):
    """Create deduplicated 120/80/40-codepoint windows for Thai ASR text without punctuation."""
    candidates = {}
    for limit in (120, 80, 40):
        for candidate in passage_candidates(text, max_chunk_chars=limit, overlap_chars=limit // 3):
            candidates[(candidate['start'], candidate['end'])] = candidate
    return [candidates[key] for key in sorted(candidates)]


def build_dataset():
    rows = []
    for mask, splits in SEEDS.items():
        labels = [label for label in LABELS if label in mask.split(',')]
        for split, seeds in splits.items():
            for index, event in enumerate(seeds):
                group = hashlib.sha256((mask+'|'+event).encode()).hexdigest()[:16]
                tags = ['multi_agency'] if len(labels) > 1 else ['single_agency' if labels else 'no_recommendation']
                if any(w in event for w in ['ไม่ได้','ไม่มี','ไม่ใช่']): tags += ['negation']
                if any(w in event for w in ['เมื่อวาน','ปีก่อน','หลายปีก่อน']): tags += ['past_event']
                if any(w in event for w in ['ทดสอบ','ซ้อม','นิยาย','ละคร','ตัวอย่าง','สมมติ','ข่าว']): tags += ['hypothetical_or_report']
                for variant in range(24):
                    role = 'self' if variant % 2 == 0 else 'witness'
                    prefix = ('ข้อความของฉัน: ' if variant % 4 < 2 else 'ฉันขอแจ้งว่า ') if role == 'self' else ('เหตุที่ฉันพบเห็น: ' if variant % 4 < 2 else 'ฉันขอแจ้งเรื่องที่พบว่า ')
                    fact = prefix+event
                    pieces = [BACKGROUNDS[(variant//2+index)%len(BACKGROUNDS)], fact]
                    request = REQUESTS[(variant//4+index)%len(REQUESTS)] if variant % 4 != 0 else None
                    if request: pieces.append(request)
                    pieces.append(TAILS[(variant//4+variant+index)%len(TAILS)])
                    # Position varied independently of labels; shared wrappers are disclosed.
                    if variant % 3 == 1: pieces[0], pieces[1] = pieces[1], pieces[0]
                    if variant % 3 == 2: pieces.reverse()
                    text = '\n'.join(pieces)
                    def span(value):
                        start=text.index(value)
                        return {'start':start,'end':start+len(value),'text':value}
                    row = {'id':f'ka-{group}-{variant:02}', 'scenario_group':group,
                           'split':split,'text':text,'reporter_role':role,'agency_ids':labels,
                           'summary_spans':[span(fact)],'requested_help_spans':[span(request)] if request else [],
                           'source':'synthetic_programmatic','review_status':'pending_human_review',
                           'tags':tags,'seed_fact':event,'presentation_variant':'linebreak'}
                    rows.append(row)
                    inline_text = text.replace('\n', ' ')
                    inline = dict(row)
                    inline['id'] = row['id'] + '-inline'
                    inline['text'] = inline_text
                    inline['presentation_variant'] = 'inline'
                    inline['tags'] = tags + ['single_line_speech_shape']
                    for field in ['summary_spans', 'requested_help_spans']:
                        inline[field] = []
                        for source_span in row[field]:
                            inline_start = inline_text.index(source_span['text'])
                            inline[field].append({'start':inline_start,
                                                  'end':inline_start+len(source_span['text']),
                                                  'text':source_span['text']})
                    rows.append(inline)
    return rows


def validate_records(rows):
    seen, seen_text, groups = set(), {}, {}
    counts = collections.Counter()
    for row in rows:
        if row['id'] in seen: raise ValueError('duplicate_id')
        key = normalize(row['text'])
        split=row['split']; group=row['scenario_group']
        presentation = row.get('presentation_variant', 'linebreak')
        if presentation not in ['linebreak', 'inline']:
            raise ValueError('invalid_presentation_variant')
        if key in seen_text:
            previous = seen_text[key]
            if (previous['group'] != group or previous['split'] != split or
                    presentation in previous['variants'] or
                    {presentation, *previous['variants']} != {'linebreak', 'inline'}):
                raise ValueError('duplicate_text_outside_paired_format_variant')
            previous['variants'].add(presentation)
        else:
            seen_text[key] = {'group': group, 'split': split, 'variants': {presentation}}
        seen.add(row['id'])
        if split not in ['train','validation','test']: raise ValueError('invalid_split')
        if group in groups and groups[group] != split: raise ValueError('group_leakage')
        groups[group]=split; counts[split]+=1
        if row['reporter_role'] not in ['self','witness'] or not set(row['agency_ids']) <= set(LABELS): raise ValueError('invalid_label')
        if row['review_status'] != 'pending_human_review': raise ValueError('unverified_review_claim')
        for field in ['summary_spans','requested_help_spans']:
            for span in row[field]:
                if not (0 <= span['start'] < span['end'] <= len(row['text'])) or row['text'][span['start']:span['end']] != span['text']:
                    raise ValueError('invalid_source_span')
    variants = collections.Counter(row.get('presentation_variant', 'linebreak') for row in rows)
    return {'rows':len(rows),'groups':len(groups),'splits':dict(counts),
            'synthetic_only':True,'human_verified_rows':0,
            'presentation_variants':dict(variants),
            'evaluation_scope':'synthetic scenario-group heldout; presentation templates shared across splits; paired line-break/inline variants stay in same scenario group'}
