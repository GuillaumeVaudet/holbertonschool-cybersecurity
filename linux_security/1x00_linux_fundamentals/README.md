# Linux Fundamentals
This project is about developing **operational fluency** the ability to think in terms of filesystems, permissions, processes, and remote access.

## Requirements
- All scripts will be tested on `Kali Linux`, `ParrotOS` or `Ubuntu 22.04*`
- A `README.md` file at the root of the project directory is **mandatory**
- All our files should end with a new line

## Bash Scripting
- All scripts must be executable (`chmod+x`)
- The first line of all our files should be exactly `#!/bin/bash`
- All our scripts should be exactly two lines long (`$ wc -l file` should print 2)
- All our files should end with a new line
- Pipe and logical operators are encouraged
- Scripts must produce **clean output** (no debug messages unless specified)

## Workflow Requirements
- Scripts must be developed **locally** on our machine
- Scripts must be deployed to the target using `scp`
- **Scripts must be executed on the remote machine** using `ssh <user>@<host>`

## Learning Objectives

### Core Competencies
- **The Linux Filesystem Hierarchy** - What lives in `/etc`, `/var`, `/home`, `/usr`, and why it matters for security
- **The Permission Model** - How `rwx` bits work for User, Group, and Others, and what each combination actually allows
- **Octal vs. Symbollic Notation** - Converting between `chmod 755` and `chmod u=rwx,go=rx` fluently
- **The Special Bits** - What SUID, SGID, and Sticky Bit do, and why SUID on the wrong binary is a critical vulnerability

### Operational Skills
- **Remote Workflow** - Managing servers exclusively through SSH/SCP without interactive access
- **Precision Searching** - Using `find` with complex criteria (type, size, time, permissions) to locate specific files
- **Pattern Matching** - Using `grep`and regular expressions to extract information from files
- **Access Control List (ACLs)** - Granting granular permissions beyond the traditional owner/group/other model

## Security Mindset
- **Audit Before You fix** - Why blind remediation is dangerous and how to assess before acting
- **Least Privilege** - The principle that users and processes should have minimum necessary permissions
- **Defense in Depth** - Why permissions are one layer in a multi-layered security strategy

