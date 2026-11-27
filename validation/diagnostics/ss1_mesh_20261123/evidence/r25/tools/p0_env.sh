#!/bin/bash
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r25
D=/mnt/c/Users/leonardoab/Downloads
ls -l "$D/Montgomery_Thesis_2002.pdf" "$D/Montgomery_Thesis_2002 (1).pdf"
sha256sum "$D/Montgomery_Thesis_2002.pdf" "$D/Montgomery_Thesis_2002 (1).pdf"
cd $S && python3 -I $S/pdf_extract.py "$D/Montgomery_Thesis_2002.pdf" $S/montgomery_txt
df -m / /mnt/c | tail -2
free -m | head -2
cd ~/Documentos/PRIMS-F-ss1-mesh-20261123 && git status --short | wc -l && git log --oneline -1 && ls AGENTS.md 2>&1
