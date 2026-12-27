#!/bin/sh
# 長めのプログラムを 1 本ずつ動かす。run.sh = *.out とくらべる / run.sh swi = SWI とくらべる / run.sh save = 今の答えを保存
cd "$(dirname "$0")" || exit 1; r=0; T=$(mktemp -d); trap 'rm -r "$T"' EXIT; N='s/_G\{0,1\}[0-9][0-9]*/_/g'
ms() { echo $(( $(date +%s%N) / 1000000 )); }
for f in *.pl; do b=${f%.pl}
  a=$(ms); timeout -k 1 30 ../../tpl -q $f -t halt </dev/null 2>&1 | sed "$N" >$T/a; t="$(( $(ms) - a )) ms"
  if [ "$1" = save ]; then cp $T/a $b.out; continue; fi
  if [ "$1" = swi ]; then a=$(ms); timeout -k 1 30 swipl -q $f </dev/null 2>&1 | sed "$N" >$T/b; t="$t, SWI $(( $(ms) - a )) ms"; else cp $b.out $T/b; fi
  if diff -B $T/a $T/b; then echo "$b: OK ($(wc -l < $T/a) lines, $t)"; else echo "$b: NG"; r=1; fi
done; exit $r
