#!/bin/bash
ps -eo stat,pid | awk '$1 ~ /Z/ {print $2}'
