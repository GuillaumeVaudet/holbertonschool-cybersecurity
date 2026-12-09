#!/bin/bash
lsof -iTCP:$1 -sTCP:LISTEN -nP | awk 'NR>1 {print $1}'
