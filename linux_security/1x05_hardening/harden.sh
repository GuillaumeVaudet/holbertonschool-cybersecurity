#!/bin/bash

# Fail-safe: stop immediately if not run as root.
if [ "$EUID" -ne 0 ]; then
	echo "Error: must be run as root" >&2
	exit 1
fi

# Write a timestamped entry to /var/log/hardening.log.
log() {
	local timestamp=$(date -u +%FT%TZ)
	local message="$1"

	echo "[$timestamp] $message" >> /var/log/hardening.log
}

log "Hardening framework initialized"

# Absolute path of the directory containing this script.
script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

config_file="${script_directory}/config/harden.cfg"

# Check if harden.cfg exists.
if [ ! -f "$config_file" ]; then
	echo "Error: configuration file not found: $config_file" >&2
	log "Error: configuration file not found: $config_file"
	exit 1
fi

source "$config_file"

for name in "network" "ssh" "identity" "system"; do
	file="${script_directory}/lib/${name}.sh"
	if [ ! -f "$file" ]; then
		echo "Error: library file not found: $file" >&2
		log "Error: library file not found: $file"
		exit 1
	fi
	source "$file"
done

configure_firewall
harden_kernel
harden_ssh
lock_root
set_password_aging
set_password_quality
