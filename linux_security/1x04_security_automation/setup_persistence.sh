#!/bin/bash
cp sentinel.service /etc/systemd/system/ && sentinel.timer /etc/systemd/system/ && systemctl daemon-reload && systemctl enable sentinel.timer && systemctl start sentinel.timer
