#!/bin/bash

# Set an SSH parameter persistently, without duplicating lines
set_sshd_option() {
	local option
	local value
	option="$1"
	value="$2"

	if grep -qs "^$option" "$SSHD_CONF_FILE"; then
		sed -i "s/^${option}.*/${option} ${value}/" "$SSHD_CONF_FILE"
	else
		echo "${option} ${value}" >> "$SSHD_CONF_FILE"
	fi

	log "[SSH] ${option} set to ${value}"
}

# S-01, S-02: disable password auth and root login, enable public key auth
harden_ssh() {
	cp "$SSHD_CONF_FILE" "${SSHD_CONF_FILE}.bak"

	set_sshd_option Port "$SSH_PORT"
	set_sshd_option PasswordAuthentication no
	set_sshd_option PubkeyAuthentication yes
	set_sshd_option PermitRootLogin no
	set_sshd_option AllowUsers "${ALLOWED_SSH_USERS[*]}"
	
	if sshd -t -f "$SSHD_CONF_FILE"; then
		log "[SSH] Configuration syntax valid"
	else
		cp "${SSHD_CONF_FILE}.bak" "$SSHD_CONF_FILE"
		log "ERROR: [SSH] Invalid configuration, backup restored"
		echo "ERROR: invalid sshd configuration, backup restored" >&2
		return 1
	fi
}
