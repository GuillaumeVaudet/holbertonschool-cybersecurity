#!/bin/bash
ss -t4lnH | awk '{print $4}' | cut -d: -f2 | sort -n
