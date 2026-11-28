#!/bin/bash
exec < /dev/null
for p in $(pgrep -f 'PS_(LINEAR|STEP)'); do pp=$(ps -o ppid= -p $p | tr -d ' '); echo "kill $p (parent $pp: $(ps -o args= -p $pp | cut -c1-80))"; kill $p 2>/dev/null; done
sleep 2; pgrep -af 'PS_LINEAR|PS_STEP' | grep -v pgrep | head -3; echo done
