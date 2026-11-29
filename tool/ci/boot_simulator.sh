#!/usr/bin/env bash
# Boots the first available iPhone simulator of the newest iOS runtime and
# writes its UDID to $GITHUB_OUTPUT as `udid`. An optional argument picks
# only iPhones whose name contains it, e.g. "Pro Max" for the 6.9-inch App
# Store screenshots (T45).
set -euo pipefail

filter="${1:-}"
udid="$(xcrun simctl list devices available -j | FILTER="$filter" python3 -c '
import json, os, sys
want = os.environ["FILTER"]
devices = json.load(sys.stdin)["devices"]
for runtime in sorted(devices, reverse=True):
    if "iOS" not in runtime:
        continue
    for d in devices[runtime]:
        if d["name"].startswith("iPhone") and want in d["name"]:
            print(d["udid"])
            sys.exit(0)
sys.exit(1)
')"
xcrun simctl boot "$udid" || true
xcrun simctl bootstatus "$udid" -b
echo "udid=$udid" >> "${GITHUB_OUTPUT:?}"
