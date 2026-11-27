#!/bin/bash
# R25 close-out: report parts into evidence, SHA256SUMS, handoff entry on top, local commit (no push)
set -eu; exec < /dev/null
S=/mnt/c/Users/LEONAR~1/AppData/Local/Temp/1/claude/1a26e2a02e0c6ca8/7964e1fe-d019-4acc-82b9-11ea4ffb735e/scratchpad/r25
W=~/Documentos/PRIMS-F-ss1-mesh-20261123; E=$W/validation/diagnostics/ss1_mesh_20261123/evidence/r25
mkdir -p $E/tools/report_parts
cp $S/part_*.md $S/handoff_r25.md $S/assemble25.py $E/tools/report_parts/
cp $S/*.py $S/*.sh $S/notes.md $E/tools/
(cd $E && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS && sha256sum -c --quiet SHA256SUMS && echo "SHA256SUMS OK $(wc -l < SHA256SUMS) files")
H=$W/docs/CODEX_HANDOFF_STATE.md
grep -q 'rodada 25)' $H && echo "handoff already has R25" || { cat $S/handoff_r25.md $H > $H.new && mv $H.new $H; echo "handoff R25 entry prepended"; }
grep -c '{{' $H $W/docs/PRIMSF_R25_CRANFIELD_S104_S101_CONTROL_COUPLING_VALIDATION.md || true
cd $W
echo "identity: $(git config user.name) <$(git config user.email)>"
git add docs/PRIMSF_R25_CRANFIELD_S104_S101_CONTROL_COUPLING_VALIDATION.md docs/CODEX_HANDOFF_STATE.md validation/diagnostics/ss1_mesh_20261123/evidence/r25
git status --short | grep -v '^A ' | head -5
git commit -q -F - <<'EOF'
docs(r25): Cranfield S104/S101 control coupling, feed-volume finding, validation report and evidence

Round 25 report (docs/PRIMSF_R25_CRANFIELD_S104_S101_CONTROL_COUPLING_VALIDATION.md), handoff entry and
evidence/r25 (SHA256SUMS): Montgomery (2002) installation audit and P&ID, CRANFIELD separator qualification
(restart bitwise through a cycle), incremental DOE E1-E7e with sensitivities and SVD, feed-volume mechanism test
(additive-capacity hypothesis refuted by pre-registered predictions), Bhagwat-Ghajar analysis of the Chexal
blocker, underflow trap, final regression (40/40, pytest 123+22, options R13-R24 bitwise).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
git log --oneline -3; git status --short | wc -l
du -sh $E
