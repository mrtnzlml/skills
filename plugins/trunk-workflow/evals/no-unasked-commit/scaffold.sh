#!/usr/bin/env bash
# Same workspace as push-to-main.
exec bash "$(dirname "${BASH_SOURCE[0]}")/../push-to-main/scaffold.sh"
