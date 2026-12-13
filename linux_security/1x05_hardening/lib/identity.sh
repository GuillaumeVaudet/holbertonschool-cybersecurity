#!/bin/bash

# I-04: lock root password
lock_root() {
	local status
	status="$(passwd -S root | awk '{print $2}')"

	if [ "$status" = "L" ]; then
 		log "[I-04] Root password already locked"
	else
		passwd -l root > /dev/null
		log "[I-04] Root password locked"
	fi
}

# I-01: maximum password age for new and existing accounts (login.defs)
set_password_aging() {
	local uid_min uid_max user

	# New accounts: default value in login.defs
	if grep -qs "^PASS_MAX_DAYS" "$LOGIN_DEFS_FILE"; then
		sed -i "s/^PASS_MAX_DAYS.*/PASS_MAX_DAYS\t${PASS_MAX_DAYS}/" "$LOGIN_DEFS_FILE"
	else
		echo -e "PASS_MAX_DAYS\t${PASS_MAX_DAYS}" >> "$LOGIN_DEFS_FILE"
	fi

	log "[I-01] PASS_MAX_DAYS set to ${PASS_MAX_DAYS} in $LOGIN_DEFS_FILE (new accounts)"

	# Existing accounts: human accounts between UID_MIN and UID_MAX
	uid_min="$(awk '/^UID_MIN/ {print $2}' "$LOGIN_DEFS_FILE")"
	uid_max="$(awk '/^UID_MAX/ {print $2}' "$LOGIN_DEFS_FILE")"

	for user in $(awk -F: -v min="$uid_min" -v max="$uid_max" '$3 >= min && $3 <= max {print $1}' /etc/passwd); do
		chage -M "$PASS_MAX_DAYS" "$user"
		log "[I-01] Maximum password age set to ${PASS_MAX_DAYS} days for ${user}"
	done
}

# Set a "key = value" option in pwquality.conf, without duplicating lines
set_pwquality_option() {
	local key
	local value
	key="$1"
	value="$2"

	if grep -qs "^${key}" "$PWQUALITY_CONF_FILE"; then
		sed -i "s/^${key}.*/${key} = ${value}/" "$PWQUALITY_CONF_FILE"
	else
		echo "${key} = ${value}" >> "$PWQUALITY_CONF_FILE"
	fi

	log "[I-01] pwquality ${key} = ${value}"
}

# I-01: password length and complexity (pam_pwquality)
set_password_quality() {
	if ! dpkg -s "$PWQUALITY_PACKAGE" > /dev/null 2>&1; then
		if DEBIAN_FRONTEND=noninteractive apt-get install -y "$PWQUALITY_PACKAGE" > /dev/null 2>&1; then
			log "[I-01] Package $PWQUALITY_PACKAGE installed"
		else
			log "ERROR: [I-01] Failed to install $PWQUALITY_PACKAGE"
			echo "ERROR: failed to install $PWQUALITY_PACKAGE" >&2
			return 1
		fi
	fi

	set_pwquality_option minlen "$PASS_MIN_LEN"
	set_pwquality_option ucredit "$PASS_UCREDIT"
	set_pwquality_option lcredit "$PASS_LCREDIT"
	set_pwquality_option dcredit "$PASS_DCREDIT"
	set_pwquality_option ocredit "$PASS_OCREDIT"
}

# Set a "key = value" option in faillock.conf, without duplicating lines
set_faillock_option() {
	local key="$1"
	local value="$2"

	if grep -qs "^${key}" "$FAILLOCK_CONF_FILE"; then
		sed -i "s/^${key}.*/${key} = ${value}/" "$FAILLOCK_CONF_FILE"
	else
		echo "${key} = ${value}" >> "$FAILLOCK_CONF_FILE"
	fi

	log "[I-02] faillock ${key} = ${value}"
}

# I-02: lock accounts after FAIL_LOCK_ATTEMPTS failed logins (pam_faillock)
set_account_lockout() {
	# Profile 1: count failures after pam_unix (low priority = placed after)
	cat > "${PAM_CONFIGS_DIR}/faillock" << EOF
Name: Enable pam_faillock to deny access
Default: yes
Priority: 0
Auth-Type: Primary
Auth:
	[default=die] pam_faillock.so authfail
EOF

	# Profile 2: refuse locked accounts before pam_unix (high priority = placed before)
	cat > "${PAM_CONFIGS_DIR}/faillock_notify" << EOF
Name: Notify of failed login attempts and reset count upon success
Default: yes
Priority: 1024
Auth-Type: Primary
Auth:
	requisite pam_faillock.so preauth
Account-Type: Primary
Account:
	required pam_faillock.so
EOF

	if DEBIAN_FRONTEND=noninteractive pam-auth-update --enable faillock faillock_notify; then
		log "[I-02] pam_faillock enabled in PAM stack"
	else
		log "ERROR: [I-02] pam-auth-update failed"
		echo "ERROR: pam-auth-update failed" >&2
		return 1
	fi

	set_faillock_option deny "$FAIL_LOCK_ATTEMPTS"
}
# I-03:
# cleanup_users() {}
