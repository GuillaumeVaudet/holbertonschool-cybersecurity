#!/bin/bash
[ -f sentinel.conf ] || exit 1

source sentinel.conf

[ -n "$SERVICES" ] || exit 1
[ -n "$FILES_TO_WATCH" ] || exit 1

check_services() {
	for svc in "${SERVICES[@]}"; do
		if pgrep -f "$svc" > /dev/null; then
			echo "OK: $svc is running"
		else
			if eval "$svc" 2>/dev/null; then
				echo "FIXED: Restarted $svc"
			else
				echo "ERROR: Failed to restart $svc"
			fi
		fi
	done
}

check_services
