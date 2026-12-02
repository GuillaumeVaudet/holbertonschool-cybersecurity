#!/bin/bash
grep -Rl -F "password =" $1 2>/dev/null
