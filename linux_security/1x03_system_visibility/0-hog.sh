#!/bin/bash
ps h -eo pid,pcpu,comm --sort -%cpu | head -1
