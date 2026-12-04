#!/bin/bash
mkdir -p $1 && chgrp $2 $1 && chmod u=rwx,g=rwxs,o=rxt $1
