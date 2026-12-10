#!/bin/bash
[ -f sentinel.conf ] || exit 1 && source sentinel.conf && [ -n "$SERVICES" ] && [ -n "$FILES_TO_MATCH" ] || exit 1
