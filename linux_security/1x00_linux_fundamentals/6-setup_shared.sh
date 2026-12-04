#!/bin/bash
mkdir -p $1 && chown :$2 $1 && chmod u=rwx,g=rwxs,o=rxt $1
