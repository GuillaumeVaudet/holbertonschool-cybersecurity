#!/bin/bash
chown root:$2 $1 && chmod 2750 $1 && printf "$1/*.log {\n\tcreate 0640 root www-data\n}\n" > /etc/logrotate.d/app
