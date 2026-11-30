#!/bin/bash
# usage: prio27b.sh NAME script.sh [args]   priority SEQ job: holds the launch lock (all other waiters block on it) until
# occupancy < MAXLIGHT (same occupancy rule as slot27b: SEQ tokens + solvers not descending from a token, cap 4),
# registers its token, releases the lock, runs the script in background (detached), logs to logs/NAME.bg.log.
Q=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27; G=$Q/guard; n=$1; shift
cat > $Q/jobs/prio_$n.sh <<EOS
#!/bin/bash
G=$G
exec 9> \$G/launch.lock; flock 9
occ() { local s=0 f p a i
  for f in \$G/seq/*; do [ -f "\$f" ] || continue; p=\$(basename \$f); kill -0 \$p 2>/dev/null && s=\$((s+1)) || rm -f \$f; done
  for p in \$(pgrep -f "^[^ ]*bin/prims_f"); do
    a=\$p; for i in \$(seq 1 25); do a=\$(awk '{print \$4}' /proc/\$a/stat 2>/dev/null); [ -z "\$a" ] || [ "\$a" -le 1 ] && break; [ -f \$G/seq/\$a ] && { a=SEQ; break; }; done
    [ "\$a" = SEQ ] || s=\$((s+1))
  done; echo \$s; }
while true; do
  if [ -f \$G/STOP_EMERGENCY ] || [ -f \$G/STOP_PREVENTIVE ] || ! pgrep -f '[g]uard27.sh' > /dev/null; then sleep 30; continue; fi
  mx=\$(cat \$G/MAXLIGHT 2>/dev/null || echo 0); [ "\$mx" -gt 4 ] && mx=4
  [ "\$(occ)" -lt "\$mx" ] && break; sleep 10
done
( bash $* ) 9>&- &
pid=\$!; echo "\$(date -Is) prio $n" > \$G/seq/\$pid
flock -u 9; exec 9>&-
wait \$pid; rm -f \$G/seq/\$pid
EOS
setsid nohup bash $Q/jobs/prio_$n.sh > $Q/logs/$n.bg.log 2>&1 < /dev/null &
sleep 3; echo "priority job $n started (waiting for a slot)"
