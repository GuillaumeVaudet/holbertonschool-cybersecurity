#!/bin/bash
ps h -e -o pid,comm --sort -%cpu | head -1
