#!/usr/bin/env python3
"""usage: pdfgrep.py FILE.pdf PATTERN [context_chars]  -> page number and context of each regex match (pypdf)"""
import sys, re
from pypdf import PdfReader
f, pat = sys.argv[1], sys.argv[2]; ctx = int(sys.argv[3]) if len(sys.argv) > 3 else 300
r = PdfReader(f)
for i, p in enumerate(r.pages):
    t = p.extract_text() or ''
    for m in re.finditer(pat, t):
        a = max(0, m.start() - ctx); b = min(len(t), m.end() + ctx)
        print(f'--- page {i+1} (pdf index) ---'); print(t[a:b].replace('\n', ' '))
