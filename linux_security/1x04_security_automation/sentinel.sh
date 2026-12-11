#!/bin/bash
[ -f sentinel.conf ] || exit 1

source sentinel.conf

[ -n "$SERVICES" ] || exit 1
[ -n "$FILES_TO_WATCH" ] || exit 1
[ -n "$ALLOWED_PORTS" ] || exit 1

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

check_integrity() {
	for file in "${FILES_TO_WATCH[@]}"; do
		base=$(basename "$file")
		gold="/var/backups/sentinel/$base.gold"

		hash_file=$(md5sum "$file" | awk '{print $1}')
		hash_gold=$(md5sum "$gold" | awk '{print $1}')

		if [ "$hash_file" = "$hash_gold" ]; then
			echo "OK: $file integrity verified"
		else
			cp "$gold" "$file"
			echo "FIXED: Restored $file"
		fi
	done
}

check_ports() {
	for port in $(ss -ltn4 | awk '{split($4,a,":")} NR>1 {print a[2]}'); do
		allowed=0

		for allowed_port in "${ALLOWED_PORTS[@]}"; do
			if [ "$port" = "$allowed_port" ]; then
				allowed=1
			fi
		done
		if [ "$allowed" = 0 ]; then
			kill -9 $(ss -ltnp "sport = :$port" | grep -o 'pid=[0-9]*' | cut -d= -f2)
			echo "ALERT: Killed rogue process on port $port"
		fi
	done
}

check_services
check_integrity
check_ports
