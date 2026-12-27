#!/bin/sh
# 使い方: tests/run.sh        前に確かめた答え（*.out）とくらべる
#         tests/run.sh save   今の答えを *.out に保存する
cd "$(dirname "$0")" || exit 1
N='s/<stream>([^)]*)/S/g; s/'"'"'$stream'"'"'([0-9]*)/S/g; s/_G[0-9][0-9]*/_/g'; r=0
for f in *.txt; do
  b=${f%.txt}
  o=$(timeout 60 ../tpl -q harness.pl -g "run('$f')" -t halt 2>/dev/null </dev/null | sed "$N")
  if [ "$1" = save ]; then printf '%s\n' "$o" > "$b.out"; echo "$b: saved"
  elif printf '%s\n' "$o" | diff - "$b.out"; then echo "$b: OK ($(wc -l < "$b.out"))"; else echo "$b: NG"; r=1; fi
done
o=$(timeout 60 ../tpl -q prog.pl -t halt 2>&1 </dev/null | sed "$N")
if [ "$1" = save ]; then printf '%s\n' "$o" > prog.out
elif printf '%s\n' "$o" | diff - prog.out; then echo "prog: OK"; else echo "prog: NG"; r=1; fi
exit $r
