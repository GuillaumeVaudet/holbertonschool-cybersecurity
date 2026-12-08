#!/bin/bash
ps h -eo pid,comm --sort -%cpu | head -1
