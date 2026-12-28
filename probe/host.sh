#!/bin/sh
D=$(cd "$(dirname "$0")/.." && pwd)
exec "$D/python/bin/SproutSaver" -u "$D/host/host.py" "$@"
