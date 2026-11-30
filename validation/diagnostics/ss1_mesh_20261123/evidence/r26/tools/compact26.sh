#!/bin/bash
# usage: compact26.sh RUN_DIR [MIN_KB]   lossless compaction of a FINISHED R26 run (no solver process may use it).
# Every *.csv larger than MIN_KB (default 2048) except monitor.csv is gzip -6 compressed; the original is removed ONLY
# after the decompressed stream hashes identical to it. Manifest COMPACTION.tsv: name, bytes, sha256(original),
# bytes_gz, sha256(gz). Existing results of earlier rounds are never passed to this script (R26 runs only).
set -u; d=$1; min=${2:-2048}
case "$d" in */r26/runs/*) ;; *) echo "refused: not an R26 run dir: $d"; exit 2;; esac
for p in $(pgrep -f "^[^ ]*bin/prims_f"); do tr '\0' ' ' < /proc/$p/cmdline | grep -q "$(basename $d)" && { echo "refused: solver running on $d"; exit 3; }; done
m=$d/COMPACTION.tsv; [ -f $m ] || echo -e "file\tbytes\tsha256\tbytes_gz\tsha256_gz" > $m
for f in $d/*.csv; do
  [ -f "$f" ] || continue; b=$(basename $f); [ "$b" = monitor.csv ] && continue
  sz=$(stat -c %s $f); [ $sz -gt $((min * 1024)) ] || continue
  h=$(sha256sum < $f | cut -d' ' -f1)
  gzip -6 -c $f > $f.gz.tmp && h2=$(gzip -dc $f.gz.tmp | sha256sum | cut -d' ' -f1)
  if [ "$h" = "$h2" ]; then mv $f.gz.tmp $f.gz; rm $f; echo -e "$b\t$sz\t$h\t$(stat -c %s $f.gz)\t$(sha256sum < $f.gz | cut -d' ' -f1)" >> $m
  else echo "MISMATCH $b: original kept"; rm -f $f.gz.tmp; fi
done
awk -F'\t' 'NR>1{a+=$2; b+=$4; n++} END{if(n) printf "compacted %d files %.1f MB -> %.1f MB (ratio %.2f)\n", n, a/1048576, b/1048576, a/b}' $m
