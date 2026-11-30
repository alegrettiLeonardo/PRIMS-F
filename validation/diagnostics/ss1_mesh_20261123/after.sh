#!/bin/bash
# Run a command after no process matches a pattern (use a bracketed first
# character, e.g. '[d]ecks/X.nml', so the pattern does not match this script).
# Usage: after.sh PATTERN CMD [ARGS...]
pat=$1; shift
while pgrep -f "$pat" > /dev/null; do sleep 30; done
exec "$@"
