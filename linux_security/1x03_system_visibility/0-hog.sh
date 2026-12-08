#!/bin/bash
ps h -eo pid,pcpu,comm --sort=-pcpu | head -1
