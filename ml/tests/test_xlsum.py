import io
import json
import tarfile
import tempfile
import unittest
from pathlib import Path
from ml.kinalert.xlsum import import_archive


def archive(path, entries):
    with tarfile.open(path, 'w:bz2') as tar:
        for name, data, kind in entries:
            info = tarfile.TarInfo(name); info.type = kind
            raw = json.dumps(data, ensure_ascii=False).encode() + b'\n' if data else b''
            info.size = len(raw) if kind == tarfile.REGTYPE else 0
            if kind == tarfile.SYMTYPE:
                info.linkname = '../escape'
            tar.addfile(info, io.BytesIO(raw) if info.size else None)


class ImportTests(unittest.TestCase):
    def test_imports_official_splits_as_data_only_and_records_hash(self):
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp)/'data.tar.bz2'
            archive(src, [(f'thai_{split}.jsonl', {'id':split,'text':'ข่าว '+split,'summary':'สรุป','title':'หัวข้อ','url':'https://www.bbc.com/thai/'+split},tarfile.REGTYPE) for split in ['train','val','test']])
            result = import_archive(src, Path(tmp)/'out')
            self.assertEqual(result['counts'], {'train':1,'validation':1,'test':1})
            self.assertEqual(len(result['sha256']),64)
            self.assertEqual(result['license'],'CC-BY-NC-SA-4.0')

    def test_rejects_traversal_and_symlinks_without_extracting(self):
        for name, kind in [('../escape.jsonl',tarfile.REGTYPE), ('thai_train.jsonl',tarfile.SYMTYPE)]:
            with tempfile.TemporaryDirectory() as tmp:
                src = Path(tmp)/'data.tar.bz2'
                archive(src,[(name,{'text':'x'},kind)])
                with self.assertRaises(ValueError):
                    import_archive(src,Path(tmp)/'out')
                self.assertFalse((Path(tmp)/'escape.jsonl').exists())

    def test_missing_or_cross_split_duplicate_data_cannot_claim_import_success(self):
        with tempfile.TemporaryDirectory() as tmp:
            src=Path(tmp)/'data.tar.bz2'
            item={'id':'same','text':'ข่าวเดียวกัน','summary':'สรุป','title':'หัวข้อ','url':'https://www.bbc.com/thai/same'}
            archive(src,[(f'thai_{s}.jsonl',item,tarfile.REGTYPE) for s in ['train','val','test']])
            with self.assertRaisesRegex(ValueError,'duplicate'):
                import_archive(src,Path(tmp)/'out')


if __name__ == '__main__':
    unittest.main()
