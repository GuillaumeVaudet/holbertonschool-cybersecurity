#!/bin/bash

# N-01, N-02: write the firewall policy file
configure_firewall() {
	local path_directory
	path_directory="$(dirname "${FIREWALL_RULES_FILE}")"

	mkdir -p "$path_directory"

	cat > "$FIREWALL_RULES_FILE" << EOF
DEFAULT_INPUT=$DEFAULT_INPUT
DEFAULT_OUTPUT=$DEFAULT_OUTPUT
ALLOW_TCP=$SSH_PORT
ALLOW_TCP=$ALLOW_HTTP
ALLOW_TCP=$ALLOW_HTTPS
EOF

	log "[N-01] Firewall policy written to $FIREWALL_RULES_FILE (input: $DEFAULT_INPUT, output: $DEFAULT_OUTPUT)"
	log "[N-02] Allowed TCP ports: $SSH_PORT, $ALLOW_HTTP, $ALLOW_HTTPS"
}

# Set a kernel parameter persistenly, without duplicating lines
set_sysctl() {
	local param
	local value
	param="$1"
	value="$2"

	if grep -qs "^${param}" "$SYSCTL_CONF_FILE"; then
		sed -i "s/^${param}.*/${param} = ${value}/" "$SYSCTL_CONF_FILE"
	else
		echo "$param = $value" >> "$SYSCTL_CONF_FILE"
	fi
	log "[N-03] ${param} = ${value} written to $SYSCTL_CONF_FILE"
}

# N-03: disable IP forwarding and ignore ping request
harden_kernel() {
	set_sysctl "net.ipv4.ip_forward" 0
	set_sysctl "net.ipv4.icmp_echo_ignore_all" 1
}
