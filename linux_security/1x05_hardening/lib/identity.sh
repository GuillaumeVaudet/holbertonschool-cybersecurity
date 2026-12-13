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

# I-01: maximum password age for new accounts (login.defs)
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

# I-01
# set_password_quality() {}

# I-02:
# set_account_lockout() {}

# I-03:
# cleanup_users() {}
