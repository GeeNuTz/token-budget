#!/usr/bin/env bash
# One entry point for the collector, used by both the widget and the systemd timer.
# The absolute node path matters: GUI sessions and systemd units do not inherit the
# shell PATH that has linuxbrew in it, which is how the timer silently died with 127.
NODE="/home/linuxbrew/.linuxbrew/bin/node"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec "$NODE" "$DIR/src/collect.mjs" "$@"
