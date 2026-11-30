#!/bin/bash
# exit 0 if a NEW run may start: C: free >= LAUNCH_MIN_MB (default 17408 MB = 5 GiB emergency floor + 12 GiB pagefile growth)
a=$(df --output=avail -BM /mnt/c | tail -1 | tr -dc 0-9); [ "$a" -ge "${LAUNCH_MIN_MB:-17408}" ]
