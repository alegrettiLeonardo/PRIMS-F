#!/bin/bash
# R27 P-1.1: backup R26 state outside the VHDX + SHA-256 manifest + isolated restore test
set -u
W=~/Documentos/PRIMS-F-ss1-mesh-20261123
M=~/Documentos/PRIMS-F
RES=~/Documentos/PRIMS-F-ss1-mesh-results-20261123
BK=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r27-20261130/backup
B26=/mnt/c/Users/leonardoab/Documents/rotordin_frontend/artifacts/primsf-r26-20261128/backup
Q=$RES/r27; mkdir -p $Q/p_m1 $BK
O=$Q/p_m1
exec > >(tee $O/backup.log) 2>&1
date -Is
cd $W
HEAD=$(git rev-parse HEAD); echo "HEAD $HEAD"
# 1. incremental bundle on top of the verified R26 bundle (d8b8afc) -> main df7f201 / r27 branch
git bundle create $BK/r27_start.bundle d8b8afc..feature/r27-catenary-qualification-20261130 origin/main 2>&1 | tail -2 || true
# fallback when range is empty for one ref
[ -s $BK/r27_start.bundle ] || git bundle create $BK/r27_start.bundle d8b8afc..origin/main
git bundle verify $BK/r27_start.bundle 2>&1 | tail -2
git bundle verify $B26/r26_commits.bundle 2>&1 | tail -1
# 2. decks, fixtures, baselines, failed-case restart files (family A/B), binaries -> tarball
cd $RES
FAIL="T3C01 T3C03 T3C04 T3C05 T3C06 T3C07 T3C08 T3C09 T3C10 T3C11 T3C12 T3C13 T4C01 T4C02 T4C04 T4C05 T4C06 T4C09 T4C17"
LIST=$O/tar_list.txt; : > $LIST
find r26/decks fixtures -type f >> $LIST
for c in $FAIL; do find r26/runs -maxdepth 2 -path "*${c}*" \( -name 'restart*.dat' -o -name 'run_status.txt' -o -name '*.nml' -o -name 'checkpoint.dat' \) -type f 2>/dev/null >> $LIST; done
ls bin/prims_f_r26a bin/prims_f_r26_final bin/prims_f_r25_final >> $LIST 2>/dev/null
sort -u $LIST -o $LIST; wc -l < $LIST
tar -czf $BK/r26_decks_fixtures_bins.tar.gz -T $LIST
ls -la $BK
# 3. source manifest (sha256 of every tracked file in scr/ tests/ scripts/ Makefile at HEAD)
cd $W; git ls-files scr tests scripts Makefile | xargs -d '\n' sha256sum > $BK/SOURCE_SHA256_df7f201.txt; wc -l < $BK/SOURCE_SHA256_df7f201.txt
# 4. isolated restore test: shared clone + R26 bundle fetch + r27 bundle fetch + sparse checkout + build + hash compare
R=$Q/restore_test; rm -rf $R; mkdir -p $R
git clone -q --shared -n $M $R/repo
cd $R/repo
git fetch -q $B26/r26_commits.bundle 'refs/heads/*:refs/remotes/b26/*' 2>&1 | tail -1
git fetch -q $BK/r27_start.bundle 'refs/*:refs/remotes/b27/*' 2>&1 | tail -1
git for-each-ref refs/remotes/b26 refs/remotes/b27 --format='%(refname) %(objectname)'
git sparse-checkout set --no-cone /scr /Makefile /tests /scripts >/dev/null 2>&1
git checkout -q $HEAD && echo "restored HEAD $(git rev-parse HEAD)"
git fsck --no-dangling --connectivity-only 2>&1 | tail -2; echo "fsck rc=$?"
( make -s > $R/build.log 2>&1 ); echo "build rc=$?"
a=$(sha256sum bin/prims_f | cut -c1-64); b=$(sha256sum $RES/bin/prims_f_r26_final | cut -c1-64)
echo "restored binary $a"; echo "r26_final       $b"; [ "$a" = "$b" ] && echo "RESTORE_BINARY_IDENTICAL PASS" || echo "RESTORE_BINARY_IDENTICAL FAIL"
cd $W; for f in scr/*.f90 Makefile; do x=$(sha256sum $f | cut -c1-64); y=$(sha256sum $R/repo/$f | cut -c1-64); [ "$x" = "$y" ] || echo "DIFF $f"; done; echo "source compare done"
# 5. manifest of backup dir
cd $BK; sha256sum r27_start.bundle r26_decks_fixtures_bins.tar.gz SOURCE_SHA256_df7f201.txt > MANIFEST_SHA256.txt; cat MANIFEST_SHA256.txt
(cd $B26 && sha256sum -c SHA256SUMS 2>&1 | tail -3)
date -Is
