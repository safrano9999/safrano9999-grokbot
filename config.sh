#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
umask 077
[[ $# -le 1 ]] || { echo "Aufruf: $0 [--show]" >&2; exit 2; }
case "${1:-}" in
    ""|--show) ;;
    *) echo "Aufruf: $0 [--show]" >&2; exit 2 ;;
esac
exec ./config/config.sh --settings-only "$@"
