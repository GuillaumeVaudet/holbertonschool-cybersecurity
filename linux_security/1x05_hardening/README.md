# Hardening — STIG-2024 Automation Framework

`harden.sh` is a modular Bash automation tool that turns a fresh **Ubuntu 22.04** server into a hardened **bastion host**, compliant with the internal **STIG-2024** security policy of DataFortress Inc.

The tool is built to be:

- **Modular**: logic is split into libraries, values are isolated in a configuration file.
- **Idempotent**: running it several times gives the same result, without duplicating configuration lines.
- **Traceable**: every action is logged with a timestamp and the Rule ID it applies.
- **Fail-safe**: it refuses to start without root privileges and validates critical files before applying them.

> **Status:** work in progress. See [Progress](#progress) and [Remaining Work](#remaining-work).

---

## Table of Contents

- [Project Structure](#project-structure)
- [Requirements](#requirements)
- [Usage](#usage)
- [Architecture (Task 0)](#architecture-task-0)
- [Configuration](#configuration)
- [Hardening Policy (Task 1)](#hardening-policy-task-1)
  - [Network Domain](#network-domain-libnetworksh)
  - [SSH Domain](#ssh-domain-libsshsh)
  - [Identity Domain](#identity-domain-libidentitysh)
  - [System Domain](#system-domain-libsystemsh)
- [Testing Methodology](#testing-methodology)
- [Known Limitations](#known-limitations)
- [Progress](#progress)
- [Remaining Work](#remaining-work)
- [Author](#author)

---

## Project Structure

```
1x05_hardening/
├── harden.sh              # Entry point: root check, logging, loading, orchestration
├── config/
│   └── harden.cfg         # All policy values (ports, users, paths, packages...)
├── lib/
│   ├── network.sh         # Firewall policy file and kernel parameters (N-01 to N-03)
│   ├── ssh.sh             # SSH daemon hardening (S-01, S-02)
│   ├── identity.sh        # Password policy, lockout, root, accounts (I-01 to I-04)
│   └── system.sh          # Packages: updates, removal, installation (H-01 to H-03)
└── README.md
```

---

## Requirements

- Ubuntu 22.04 LTS (target system)
- Bash
- Root privileges
- Network access for package installation (`apt-get`)

---

## Usage

```bash
sudo ./harden.sh
```

The script can be launched from any directory: all internal paths are resolved from the script's own location.

Logs are written to `/var/log/hardening.log`:

```bash
sudo cat /var/log/hardening.log
```

---

## Architecture (Task 0)

### Execution flow of `harden.sh`

```
1. Fail-safe: exit immediately if not run as root
2. Define log()
3. Log "Hardening framework initialized"
4. Resolve the absolute path of the script directory
5. Check and load config/harden.cfg
6. Check and load each library in lib/
7. Call the hardening functions
```

### Design choices

**Root check first.**
Without root privileges, some commands would succeed and others would fail with `Permission denied`, leaving the server in a half-configured, inconsistent state. Checking root before any action guarantees that the script either runs completely or does nothing. This check uses `$EUID` (effective user ID, `0` for root). Its error message is sent to standard error (`>&2`) so it stays visible even if the standard output is redirected to a file. It cannot be logged: writing to `/var/log/` itself requires root.

**`log()` defined before loading the configuration.**
The log file has an absolute path and does not depend on the configuration. Defining `log()` early allows the script to log loading errors, such as a missing configuration file or library.

**"Hardening framework initialized" is always the first log entry.**
The policy requires it to be the first log. It is written right after `log()` is defined, so it comes first in every run, including runs that fail while loading files.

**Absolute script directory.**
A relative path like `config/harden.cfg` is resolved from the *current working directory*, not from the script's location. The script computes its own directory once:

```bash
script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
```

`dirname` removes the file name from the path, `cd` enters that directory inside a subshell, and `pwd` prints its absolute path. Every other path is built from this value.

**`log()` lives in `harden.sh`, not in `lib/`.**
Logging belongs to the framework, like the root check and the file loading. The four libraries are reserved for business logic, as listed in the deliverables.

**Library names are written in `harden.sh`.**
The loop `for name in network ssh identity system` is not considered hardcoding: these names describe the program structure imposed by the specification, not configuration values an administrator would change.

### Logging format

```
[2026-12-13T23:30:37Z] Hardening framework initialized
[2026-12-14T07:13:06Z] [I-01] Maximum password age set to 90 days for kali
```

- Timestamp in **ISO 8601**, in **UTC** (`date -u +%FT%TZ`), so logs from servers in different time zones can be correlated.
- Each entry is prefixed with the **Rule ID** it applies (`[N-01]`, `[S-02]`, `[I-04]`...), for traceability from the policy to the code and the logs.

---

## Configuration

All values come from `config/harden.cfg`. No port, path or account name is hardcoded in the libraries.

| Variable | Value | Rule | Purpose |
|---|---|---|---|
| `SSH_PORT` | `2222` | S-01 | Custom SSH port |
| `ALLOWED_SSH_USERS` | `("student")` | S-01 | Users allowed to connect through SSH |
| `SSHD_CONF_FILE` | `/etc/ssh/sshd_config` | S-01, S-02 | SSH daemon configuration file |
| `FIREWALL_RULES_FILE` | `/etc/hardening/firewall.rules` | N-01 | Firewall policy file |
| `DEFAULT_INPUT` | `deny` | N-01 | Default policy for incoming traffic |
| `DEFAULT_OUTPUT` | `allow` | N-01 | Default policy for outgoing traffic |
| `ALLOW_HTTP` | `80` | N-02 | Allowed HTTP port |
| `ALLOW_HTTPS` | `443` | N-02 | Allowed HTTPS port |
| `SYSCTL_CONF_FILE` | `/etc/sysctl.conf` | N-03 | Persistent kernel parameters |
| `LOGIN_DEFS_FILE` | `/etc/login.defs` | I-01 | Default values for accounts |
| `PASS_MIN_LEN` | `12` | I-01 | Minimum password length |
| `PASS_MAX_DAYS` | `90` | I-01 | Maximum password age |
| `PASS_UCREDIT` / `LCREDIT` / `DCREDIT` / `OCREDIT` | `-1` | I-01 | At least one uppercase, lowercase, digit, special character |
| `PWQUALITY_CONF_FILE` | `/etc/security/pwquality.conf` | I-01 | Password quality settings |
| `PWQUALITY_PACKAGE` | `libpam-pwquality` | I-01 | Package providing `pam_pwquality` |
| `FAIL_LOCK_ATTEMPTS` | `5` | I-02 | Failed attempts before lockout |
| `FAILLOCK_CONF_FILE` | `/etc/security/faillock.conf` | I-02 | Lockout settings |
| `PAM_CONFIGS_DIR` | `/usr/share/pam-configs` | I-02 | PAM profiles directory |
| `PACKAGES_TO_REMOVE` | `telnet ftp netcat-traditional` | H-02 | Packages to uninstall |
| `PACKAGES_TO_INSTALL` | `auditd fail2ban` | H-03 | Packages to install |

---

## Hardening Policy (Task 1)

### Common technique: idempotent edits

Most rules modify **existing system files** that contain other settings. These files cannot be rewritten entirely, and appending lines with `>>` on every run would create duplicates or contradictory values.

Each library uses the same pattern:

```
if an active line for this option exists (grep -qs "^option"):
    replace the whole line (sed -i "s/^option.*/option value/")
else:
    append the line (>>)
```

- The `^` anchor ignores commented default lines (for example `#PermitRootLogin prohibit-password`).
- `grep -s` hides the error when the file does not exist, and `>>` then creates it.
- Running the script twice leaves exactly one line per option.

Files **fully owned by the tool** (the firewall policy file and the PAM profiles) are rewritten entirely with `>`, which is idempotent by nature.

### Network Domain (`lib/network.sh`)

| Rule | Function | Implementation |
|---|---|---|
| N-01 | `configure_firewall` | Writes `DEFAULT_INPUT` and `DEFAULT_OUTPUT` to `/etc/hardening/firewall.rules` |
| N-02 | `configure_firewall` | Writes one `ALLOW_TCP=` line per allowed port (SSH, HTTP, HTTPS) |
| N-03 | `harden_kernel`, `set_sysctl` | Sets `net.ipv4.ip_forward = 0` and `net.ipv4.icmp_echo_ignore_all = 1` in `/etc/sysctl.conf` |

**Firewall policy file.**
`/etc/hardening/` is a directory created by this tool (`mkdir -p`, idempotent). The file format follows the structure given in the specification. No program reads it automatically: it is a written policy that a firewall tool could later translate into real rules. As stated in the specification, the firewall service itself is not activated in the lab environment. The file is written with a heredoc and `>`, so it is fully regenerated on each run.

**Kernel parameters.**
- `net.ipv4.ip_forward = 0`: a bastion must not route traffic between networks. If compromised, it could otherwise be used as a gateway to the internal network.
- `net.ipv4.icmp_echo_ignore_all = 1`: the server no longer answers `ping`, which makes basic network discovery harder.

The values are written to `/etc/sysctl.conf` and **not** applied with `sysctl -w`: a runtime change is lost at reboot, while the file is read at every boot. The lab is a container that shares the host's kernel, so runtime kernel changes are not reliable there anyway.

### SSH Domain (`lib/ssh.sh`)

| Rule | Directive | Value |
|---|---|---|
| S-01 | `PasswordAuthentication` | `no` |
| S-01 | `PubkeyAuthentication` | `yes` |
| S-02 | `PermitRootLogin` | `no` |
| — | `Port` | `$SSH_PORT` |
| — | `AllowUsers` | `${ALLOWED_SSH_USERS[*]}` |

**Why.**
Password authentication can be brute-forced remotely, while an SSH key cannot be guessed. Disabling direct root login forces administrators to connect with their own account and use `sudo`, so every action is tied to a person.

**Safety mechanism.**
1. The configuration file is backed up (`cp sshd_config sshd_config.bak`) before any change.
2. After the changes, the syntax is validated with `sshd -t -f "$SSHD_CONF_FILE"`.
   - `-t` tests the configuration without applying it.
   - `-f` makes sure the **modified file** is tested. Without it, `sshd -t` always reads `/etc/ssh/sshd_config`.
3. If the test fails, the backup is restored, the error is logged and the function returns `1`.

A broken `sshd_config` can prevent `sshd` from restarting and lock the administrator out of the server: this validation is the "safely" part of the project objectives.

**Applying the configuration.**
In production, `sshd` must be reloaded (`systemctl reload ssh`) for the changes to take effect. In the lab, `sshd` is PID 1 of the container: restarting it would stop the whole container. As allowed by the specification, the script saves and validates the configuration without restarting the service.

### Identity Domain (`lib/identity.sh`)

| Rule | Function | Implementation |
|---|---|---|
| I-04 | `lock_root` | `passwd -l root`, only if `passwd -S root` does not already report `L` |
| I-01 | `set_password_aging` | `PASS_MAX_DAYS` in `/etc/login.defs` + `chage -M` on existing human accounts |
| I-01 | `set_password_quality` | Installs `libpam-pwquality` if needed, sets `minlen` and credits in `pwquality.conf` |
| I-02 | `set_account_lockout` | Enables `pam_faillock` through `pam-auth-update` profiles, sets `deny` in `faillock.conf` |
| I-03 | `cleanup_users` | **Not implemented yet** |

**I-04 — Root password lock.**
`passwd -l` adds a `!` in front of the password hash in `/etc/shadow`: no password can match it anymore. Administrators still use `sudo`, which asks for *their own* password. SSH key login for root is blocked separately by S-02. The current state is checked first so the log states whether the password was locked or already locked.

**I-01 — Password aging: two parts.**
`PASS_MAX_DAYS` in `/etc/login.defs` only applies to accounts **created after** the change. Existing accounts keep their old value (`99999` by default). The function therefore also runs `chage -M` on every existing human account, i.e. every account whose UID is between `UID_MIN` and `UID_MAX`. Both bounds are read from `/etc/login.defs` instead of being hardcoded.

**I-01 — Password quality.**
Complexity is enforced by the PAM module `pam_pwquality` when a password is changed. A settings file is useless if the module is not installed or not called by PAM, so the function installs `libpam-pwquality` when it is missing (`apt-get install -y` with `DEBIAN_FRONTEND=noninteractive` to avoid interactive prompts). The package registers `pam_pwquality.so` in `common-password` by itself. Negative credit values (`-1`) mean "at least one character of this type".

**I-02 — Account lockout: why `pam-auth-update`.**
`pam_faillock` must be placed at precise positions around `pam_unix.so` in `common-auth`. Editing this file manually is risky:
- `pam_unix.so` uses a jump such as `[success=1 default=ignore]`. Inserting a line without recalculating the jump makes it land on the wrong line, and lockout can silently stop working.
- On Ubuntu, the `common-*` files are generated by `pam-auth-update`, which can overwrite manual changes later.

The tool writes two profiles in `/usr/share/pam-configs/`, following the CIS Benchmark for Ubuntu 22.04, and lets `pam-auth-update` place the lines and compute the jumps:
- `faillock_notify` (priority 1024, placed **before** `pam_unix`): `preauth` refuses already-locked accounts, and adds `pam_faillock` to the account stack.
- `faillock` (priority 0, placed **after** `pam_unix`): `authfail` counts the failed attempt.

### System Domain (`lib/system.sh`)

**Not implemented yet.** Planned rules:
- H-01: update repositories and upgrade packages non-interactively.
- H-02: remove `telnet` and `ftp` (clear-text protocols) and `netcat-traditional` (its `-e` option opens a remote shell in one command).
- H-03: install `auditd` (kernel-level audit logging) and `fail2ban` (bans IP addresses after repeated failures, complementary to `pam_faillock`, which locks accounts).

---

## Testing Methodology

Every function is tested on a local **Kali Linux VM** first, then on the remote lab.

- A **VM snapshot** is taken before testing risky rules (SSH, PAM, accounts).
- Risky files are tested on a **copy** first (for example `SSHD_CONF_FILE="/tmp/sshd_config.test"` during local tests).
- **Idempotence**: each function is run twice, and the number of lines is checked (`grep -c "^Port"` must return `1`).
- **Correction**: a wrong value is injected manually, then the script must restore the expected value (for example `net.ipv4.ip_forward = 1` → `0`).
- **Failure path**: an invalid value (`SSH_PORT=abc`) is injected to check that `sshd -t` fails and the backup is restored.
- **Functional checks**, not just file checks:
  - `passwd` with a weak password must be refused (run as a regular user: when root changes a password, `pam_pwquality` only warns by default).
  - `sudo sshd -T` shows the **effective** SSH configuration, after all included files are read.
  - `passwd -S root` shows the real state of the root password.

---

## Known Limitations

- **SSH backup is overwritten on every run.** The second run backs up an already-hardened file, so the original configuration is lost. Planned fix: keep a one-time backup of the original, plus a temporary copy used only to roll back a failed syntax check.
- **SSH: the first value wins.** `sshd_config` starts with `Include /etc/ssh/sshd_config.d/*.conf`, and `sshd` keeps the first value it reads for each directive. A conflicting value in an included file would override the hardened one. The effective configuration must be verified with `sshd -T`.
- **Appended lines must stay outside `Match` blocks.** New directives are appended at the end of `sshd_config`. This is safe as long as the file has no active `Match` block, since lines after a `Match` only apply to that block.
- **`/etc/sysctl.conf` on recent Debian-based systems.** Recent Debian releases (and Kali) no longer ship this file and read `/etc/sysctl.d/*.conf` instead. The target (Ubuntu 22.04) still reads `/etc/sysctl.conf`, as required by the specification. The script creates the file if it does not exist.
- **Error propagation.** Functions return `1` on critical errors, but `harden.sh` does not check these return codes yet.
- **Code duplication.** `set_sysctl`, `set_sshd_option`, `set_pwquality_option`, `set_faillock_option` and part of `set_password_aging` share the same logic. Planned: a single generic function taking the file and the line format as arguments.

---

## Progress

| Task | Rule | Status |
|---|---|---|
| 0 | Architecture, root check, logging, loading | ✅ Done and tested |
| 1 | N-01, N-02 — Firewall policy file | ✅ Done and tested |
| 1 | N-03 — Kernel parameters | ✅ Done and tested |
| 1 | S-01, S-02 — SSH hardening | ✅ Done and tested on a copy of `sshd_config` |
| 1 | I-04 — Root password lock | ✅ Done and tested |
| 1 | I-01 — Password aging | ✅ Done and tested |
| 1 | I-01 — Password quality | ✅ Done and tested (weak password refused) |
| 1 | I-02 — Account lockout | 🟡 Implemented, **not tested yet** |
| 1 | I-03 — Unauthorized users cleanup | ⏳ To do |
| 1 | H-01 to H-03 — System packages | ⏳ To do |
| 2 | Audit report | ⏳ To do |

---

## Remaining Work

**Task 1**
- [ ] Test I-02: check the line order in `common-auth` (`preauth` before `pam_unix`, `authfail` after), then a functional test with 5 wrong passwords (`su - <user>`), and unlock with `faillock --user <user> --reset`.
- [ ] I-03: delete accounts with UID > 1000 that are not in the `sudo` or `wheel` group. Safeguards to implement:
  - upper bound `UID_MAX` read from `/etc/login.defs` (excludes `nobody`, UID 65534);
  - strict `> 1000` as written in the policy (the account with UID 1000 is kept);
  - never delete an account listed in `ALLOWED_SSH_USERS`;
  - log every deleted account (needed for the report count).
- [ ] H-01 to H-03 in `lib/system.sh`.
- [ ] Fix the SSH backup overwrite.
- [ ] Factorize the "set option" functions into a generic helper.

**Task 2 — Audit report**
- [ ] Generate `audit_report.txt` in the current directory at the end of the run.
- [ ] Report the **real state** of the system (for example `sshd -T`, `passwd -S root`, contents of the policy files), not the commands that were run.
- [ ] Use log levels `[INFO]`, `[WARN]`, `[ERROR]`, and counts (for example *"3 unauthorized users removed"*).
- [ ] Make `harden.sh` check the return code of each function and report non-critical errors.

**Before submission**
- [ ] Set `SSHD_CONF_FILE` back to `/etc/ssh/sshd_config`.
- [ ] Remove temporary test calls from `harden.sh`.
- [ ] Run the full script twice on the lab and compare the results.

---

## Author

**Guillaume Vaudet** — [GuillaumeVaudet](https://github.com/GuillaumeVaudet)
Holberton School — Cybersecurity program
