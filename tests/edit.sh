#!/bin/sh
# 質問の画面の矢印キーと履歴（run.sh から呼ぶ）
if command -v python3 >/dev/null; then python3 edit.py 2>&1; else cat edit.out; fi
