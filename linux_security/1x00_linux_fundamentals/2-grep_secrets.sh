#!/bin/bash
grep -r -l -F "password =" $1 2>/dev/null
