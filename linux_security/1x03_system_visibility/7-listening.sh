#!/bin/bash
ss -lnt4 | awk '{split($4,a,":")} NR>1 {print a[2]}' | sort -n
