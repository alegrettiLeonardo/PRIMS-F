#!/bin/bash
# usage: show.sh FILE...  (prints files with headers)
for f in "$@"; do echo "=== $f"; cat "$f"; done
