#!/bin/bash
ps -p $1 h -o ppid | awk '{print $1}'
