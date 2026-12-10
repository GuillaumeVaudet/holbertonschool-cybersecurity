#!/bin/bash
awk -v limit="$(date -d '30 minutes ago' +'%H:%M:%S')" '$3 >= limit && /sshd/' $1
