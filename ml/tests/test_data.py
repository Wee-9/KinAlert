import copy
import unittest
from ml.kinalert.data import build_dataset, validate_records, passage_candidates


class DatasetTests(unittest.TestCase):
    def test_reproducible_group_split_and_exact_source_spans(self):
        rows = build_dataset()
        self.assertEqual(rows, build_dataset())
        self.assertGreaterEqual(len(rows), 1000)
        stats = validate_records(rows)
        self.assertEqual(set(stats['splits']), {'train', 'validation', 'test'})
        self.assertGreaterEqual(stats['groups'], 60)
        for row in rows:
            self.assertEqual(row['source'], 'synthetic_programmatic')
            self.assertEqual(row['review_status'], 'pending_human_review')
            self.assertTrue(row['summary_spans'])
            for span in row['summary_spans'] + row['requested_help_spans']:
                self.assertEqual(row['text'][span['start']:span['end']], span['text'])

    def test_group_duplicate_and_bad_span_are_rejected(self):
        rows = build_dataset()
        group = next(r for r in rows if r['split'] == 'train')
        other = copy.deepcopy(group); other['id'] += '-copy'; other['split'] = 'test'
        with self.assertRaisesRegex(ValueError, 'group|duplicate'):
            validate_records(rows + [other])
        broken = copy.deepcopy(rows[:1]); broken[0]['summary_spans'][0]['start'] += 1
        with self.assertRaisesRegex(ValueError, 'span'):
            validate_records(broken)

    def test_unreviewed_labels_and_unseen_lexical_groups_remain_truthful(self):
        rows = build_dataset()
        self.assertTrue(all(r['review_status'] != 'human_verified' for r in rows))
        for split in ['train', 'validation', 'test']:
            subset = [r for r in rows if r['split'] == split]
            for agency in ['medical', 'police', 'fire']:
                self.assertTrue(any(agency in r['agency_ids'] for r in subset))
                self.assertTrue(any(agency not in r['agency_ids'] for r in subset))
        self.assertTrue(any('negation' in r['tags'] for r in rows))
        self.assertTrue(any(len(r['agency_ids']) > 1 for r in rows))

    def test_candidates_preserve_unicode_offsets_and_request_context(self):
        text = '🙂 ข้อความประกอบ\nพบคนล้ม แต่ฉันไม่ได้บาดเจ็บ\nช่วยโทรกลับหน่อย'
        spans = passage_candidates(text)
        self.assertEqual([s['text'] for s in spans], ['🙂 ข้อความประกอบ', 'พบคนล้ม แต่ฉันไม่ได้บาดเจ็บ', 'ช่วยโทรกลับหน่อย'])
        for span in spans:
            self.assertEqual(text[span['start']:span['end']], span['text'])


if __name__ == '__main__':
    unittest.main()
