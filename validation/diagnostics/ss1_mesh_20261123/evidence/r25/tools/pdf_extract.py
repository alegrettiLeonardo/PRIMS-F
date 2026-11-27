"""Extract text per PDF page (index) -> OUT_DIR/page_NNN.txt + index.tsv. usage: pdf_extract.py PDF OUT_DIR"""
import sys, os, glob, hashlib
for p in glob.glob(os.path.expanduser('~/.local/lib/python3*/site-packages')):
    sys.path.append(p)
from pypdf import PdfReader
pdf, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
h = hashlib.sha256(open(pdf, 'rb').read()).hexdigest()
r = PdfReader(pdf)
n = len(r.pages)
with open(os.path.join(out, 'index.tsv'), 'w', encoding='utf-8') as idx:
    idx.write('sha256\t%s\npages\t%d\n' % (h, n))
    for i, pg in enumerate(r.pages):
        try:
            t = pg.extract_text() or ''
        except Exception as e:
            t = 'EXTRACT_ERROR %r' % e
        open(os.path.join(out, 'page_%03d.txt' % (i + 1)), 'w', encoding='utf-8').write(t)
        lines = [l.strip() for l in t.splitlines() if l.strip()]
        first = lines[0][:70] if lines else ''
        last = lines[-1][:40] if lines else ''
        idx.write('%d\t%d\t%s\t|| %s\n' % (i + 1, len(t), first, last))
print(h, n)
