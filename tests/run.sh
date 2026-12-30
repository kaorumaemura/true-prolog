#!/bin/sh
# 使い方: tests/run.sh        前に確かめた答え（*.out）とくらべる（全部を同時に動かす）
#         tests/run.sh save   今の答えを *.out に保存する
cd "$(dirname "$0")" || exit 1
N='s/<stream>([^)]*)/S/g; s/'"'"'$stream'"'"'([0-9]*)/S/g; s/_G[0-9][0-9]*/_/g'
T=$(mktemp -d); trap 'rm -r "$T"' EXIT
one() {
  if [ -f "$1.txt" ]; then timeout 60 ../tpl -q harness.pl -g "run('$1.txt')" -t halt 2>"$T/$1.err" </dev/null
  elif [ -f "$1.sh" ]; then timeout 60 sh "$1.sh"
  else timeout 60 ../tpl -q "$1.pl" -t halt 2>&1 </dev/null; fi | sed "$N" > "$T/$1"
}
L="cleanup clpfd core cyclic iso lib must string prog tabling random modlib global load read copy arg index rational attclause cmdline wopt occurs edit trace complex"; r=0
for b in $L; do one $b & done; wait
for b in $L; do
  if [ "$1" = save ]; then cp "$T/$b" "$b.out"; echo "$b: saved"
  elif diff "$T/$b" "$b.out"; then echo "$b: OK ($(wc -l < "$b.out"))"; else echo "$b: NG"; r=1; fi
  if grep -q "Sanitizer\|runtime error" "$T/$b" "$T/$b.err" 2>/dev/null; then echo "$b: memory error"; grep -h "Sanitizer\|runtime error" "$T/$b" "$T/$b.err" | sort | uniq -c | head -5; r=1; fi
done
exit $r
