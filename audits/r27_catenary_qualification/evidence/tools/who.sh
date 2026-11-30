#!/bin/bash
G=~/Documentos/PRIMS-F-ss1-mesh-results-20261123/r27/guard
for p in $(pgrep -f "^[^ ]*bin/prims_f"); do
  a=$p; tok=-; for i in $(seq 1 25); do a=$(awk '{print $4}' /proc/$a/stat 2>/dev/null); [ -z "$a" ] || [ "$a" -le 1 ] && break; [ -f $G/seq/$a ] && { tok=$a; break; }; done
  echo "$p token=$tok $(tr '\0' ' ' < /proc/$p/cmdline | cut -c1-90) cwd=$(readlink /proc/$p/cwd)"
done
