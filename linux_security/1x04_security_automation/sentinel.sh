#!/bin/bash
[ -f sentinel.conf ] || exit 1

source sentinel.conf

[ -n "$SERVICES" ] || exit 1
[ -n "$FILES_TO_WATCH" ] || exit 1
[ -n "$ALLOWED_PORTS" ] || exit 1

log() {
local timestamp=$(date -u +%FT%TZ)
local component="$1"
local target="$2"
local status="$3"
local details="$4"

printf "{\"timestamp\":\"%s\",\"component\":\"%s\",\"target\":\"%s\",\"status\":\"%s\",\"details\":\"%s\"}\n" \
"$timestamp" "$component" "$target" "$status" "$details" >> /var/log/sentinel.log
}

check_services() {
	local svc

	for svc in "${SERVICES[@]}"; do
		if pgrep -f "$svc" > /dev/null; then
			echo "OK: $svc is running"
			log "SERVICE" "$svc" "OK" "$svc is running"
		else
			if eval "$svc" 2>/dev/null; then
				echo "FIXED: Restarted $svc"
				log "SERVICE" "$svc" "FIXED" "Restarted $svc"
			else
				echo "ERROR: Failed to restart $svc"
				log "SERVICE" "$svc" "ALERT" "Failed to restart $svc"
			fi
		fi
	done
}

check_integrity() {
	local file base gold hash_file hash_gold

	for file in "${FILES_TO_WATCH[@]}"; do
		base=$(basename "$file")
		gold="/var/backups/sentinel/$base.gold"

		hash_file=$(md5sum "$file" | awk '{print $1}')
		hash_gold=$(md5sum "$gold" | awk '{print $1}')

		if [ "$hash_file" = "$hash_gold" ]; then
			echo "OK: $file integrity verified"
			log "INTEGRITY" "$file" "OK" "$file integrity verified"
		else
			cp "$gold" "$file"
			echo "FIXED: Restored $file"
			log "INTEGRITY" "$file" "FIXED" "Restored $file"
		fi
	done
}

check_ports() {
local port allowed allowed_port

for port in $(ss -lntp | awk 'NR>1 {split($4,a,":"); print a[2]}'); do
	allowed=false

	for allowed_port in "${ALLOWED_PORTS[@]}"; do
		if [ "$port" = "$allowed_port" ]; then
			allowed=true
		fi
	done

	if [ "$allowed" = false ]; then
		if ss -K sport = ":$port" > /dev/null 2>&1; then
			echo "ALERT: Killed rogue process on port $port"
			log "PORT" "$port" "ALERT" "Killed rogue process on port $port"
		fi
	fi
done
}

check_services
check_integrity
check_ports
