"""Package the reviewed UI boards as a lossless two-page PDF and delivery ZIP."""
from pathlib import Path
import hashlib
import json
import shutil
import struct
import zipfile

from pypdf import PdfReader
from reportlab.lib.utils import ImageReader
from reportlab.pdfgen import canvas

ROOT = Path(__file__).resolve().parents[3]
DESIGN = ROOT / 'docs' / 'ui' / 'kinalert-final'
PDF_DIR = ROOT / 'output' / 'pdf'
PACKAGE = ROOT / 'output' / 'kinalert-ui-final'
PDF_PATH = PDF_DIR / 'KinAlert-UI-Final.pdf'
ZIP_PATH = ROOT / 'output' / 'kinalert-ui-final.zip'
BOARDS = [DESIGN / 'kinalert-final-sender.png', DESIGN / 'kinalert-final-receiver.png']

def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def main():
    for image in BOARDS:
        header = image.read_bytes()[:24]
        assert header[:8] == b'\x89PNG\r\n\x1a\n', image
        width, height = struct.unpack('>II', header[16:24])
        assert width >= 1000 and height >= 1000 and width == height, (image, width, height)
        print(f'{image.name}: {width}x{height}')
    PDF_DIR.mkdir(parents=True, exist_ok=True)
    PACKAGE.mkdir(parents=True, exist_ok=True)
    document = canvas.Canvas(str(PDF_PATH), pagesize=(720, 720), pageCompression=1)
    document.setTitle('KinAlert - Final UI Design')
    document.setAuthor('KinAlert')
    document.setSubject('12-screen UI design; sender and family recipient flows; synthetic AI demo')
    for index, image in enumerate(BOARDS, start=1):
        document.bookmarkPage(f'board-{index}')
        document.addOutlineEntry('Sender flow 01-06' if index == 1 else 'Family recipient flow 07-12', f'board-{index}')
        document.drawImage(ImageReader(str(image)), 0, 0, width=720, height=720, preserveAspectRatio=True, mask='auto')
        document.showPage()
    document.save()
    reader = PdfReader(str(PDF_PATH))
    assert len(reader.pages) == 2
    assert reader.metadata.title == 'KinAlert - Final UI Design'
    assert reader.metadata.author == 'KinAlert'
    assert 'resq' not in str(reader.metadata).lower()
    for page in reader.pages:
        assert tuple(float(v) for v in page.mediabox) == (0.0, 0.0, 720.0, 720.0)
        assert len(page.images) == 1
    sources = [*BOARDS, PDF_PATH, DESIGN / 'README-th.md']
    assert 'resq' not in (DESIGN / 'README-th.md').read_text(encoding='utf-8').lower()
    for source in sources:
        target = PACKAGE / source.name
        shutil.copyfile(source, target)
        assert sha256(source) == sha256(target)
    manifest = {
        'title': 'KinAlert - Final UI Design',
        'date': '2026-11-01',
        'screen_count': 12,
        'pdf_pages': 2,
        'status': 'final_design_artifacts',
        'ai_status': 'synthetic_demo_only; actual_incidents_use_original_text_and_rules',
        'files': [{'name': p.name, 'bytes': p.stat().st_size, 'sha256': sha256(p)} for p in sources],
    }
    (PACKAGE / 'manifest.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    expected = {p.name for p in sources} | {'manifest.json'}
    assert all('resq' not in name.lower() for name in expected)
    with zipfile.ZipFile(ZIP_PATH, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
        for name in sorted(expected):
            archive.write(PACKAGE / name, arcname=name)
    with zipfile.ZipFile(ZIP_PATH) as archive:
        assert set(archive.namelist()) == expected
        assert archive.testzip() is None
        for item in manifest['files']:
            assert hashlib.sha256(archive.read(item['name'])).hexdigest() == item['sha256']
        for name in ['README-th.md', 'manifest.json']:
            assert 'resq' not in archive.read(name).decode('utf-8').lower()
    print('PDF: 2 pages, 720x720 pt, one image per page')
    print('ZIP: 5 files, CRC and SHA256 verified')
    print('Brand check: KinAlert metadata, filenames, README and manifest verified')
    print(PDF_PATH)
    print(ZIP_PATH)

if __name__ == '__main__':
    main()
