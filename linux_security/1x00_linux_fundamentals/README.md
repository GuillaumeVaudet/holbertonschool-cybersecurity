# Linux Fundamentals
This project is about developing **operational fluency**: the ability to think in terms of filesystems, permissions, processes, and remote access.

## Requirements
- All scripts will be tested on `Kali Linux`, `ParrotOS` or `Ubuntu 22.04+`
- A `README.md` file at the root of the project directory is **mandatory**
- All our files should end with a new line

## Bash Scripting
- All scripts are executable (`chmod +x`)
- The first line of all our files should be exactly `#!/bin/bash`
- Each script is exactly two lines long (`$ wc -l file` should print 2)
- Pipes and logical operators are encouraged
- Scripts must produce **clean output** (no debug messages unless specified)

## Workflow Requirements
- Scripts must be developed **locally** on our machine
- Scripts must be deployed to the target using `scp`
- **Scripts must be executed on the remote machine** using `ssh <user>@<host>`

## Learning Objectives

### Core Competencies
- **The Linux Filesystem Hierarchy** - What lives in `/etc`, `/var`, `/home`, `/usr`, and why it matters for security
- **The Permission Model** - How `rwx` bits work for User, Group, and Others, and what each combination actually allows
- **Octal vs. Symbolic Notation** - Converting between `chmod 755` and `chmod u=rwx,go=rx` fluently
- **The Special Bits** - What SUID, SGID, and Sticky Bit do, and why SUID on the wrong binary is a critical vulnerability

### Operational Skills
- **Remote Workflow** - Managing servers exclusively through SSH/SCP without interactive access
- **Precision Searching** - Using `find` with complex criteria (type, size, time, permissions) to locate specific files
- **Pattern Matching** - Using `grep` and regular expressions to extract information from files
- **Access Control Lists (ACLs)** - Granting granular permissions beyond the traditional owner/group/other model

### Security Mindset
- **Audit Before You Fix** - Why blind remediation is dangerous and how to assess before acting
- **Least Privilege** - The principle that users and processes should have minimum necessary permissions
- **Defense in Depth** - Why permissions are one layer in a multi-layered security strategy

## Files
| File | Description |
| ---- | ----------- |
| `0-its_me` | Prints the name of the current user. |
| `1-find_complex.sh` | Finds files in a directory modified in the last 7 days, larger than 1 MB, excluding `.gz` archives. |
| `2-grep_secrets.sh` | Lists the files in a directory that contain the string password =`. |
| `̀3-stats.sh  | Dsiplays the user who owns the most files in a directory. |
| `4-suid_hunter.sh` | Finds all files with the SUID bit set in a directory. |
| `̀5-unlock.sh | Removes the immutable attribute from a file, then deletes it. |
| `6-setup_shared` | Creates a shared group directory with the SGID and sticky bits set. |
| `7-audit_geteway.sh` | Creates a wrapper script that reads a secret files and allows a user to run it with sudo without a password. |
| `8-log_policy.sh` | Assigns a log directory to a group with the SGID bit and configures logrotate to keep this group on a new log files. |
| `*-flag.txt` | Flags obtained on the lab for each task. |
