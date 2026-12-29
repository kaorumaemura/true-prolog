#!/bin/sh
# trace（run.sh から呼ぶ）。前半 = ポートの表示（trace_m はプログラムのとちゅうに書いた trace）、後半 = ほかの試験の質問を trace の中で動かし、ふつうに動かしたときと同じ答えか見る
../tpl -q trace_p.pl <trace_q.in 2>&1
../tpl -q trace_m.pl <trace_m.in 2>&1
T=$(mktemp -d); trap 'rm -r "$T"' EXIT; N='s/_G[0-9][0-9]*/_/g; s/'\''$clause'\''([0-9]*)/C/g; s/<stream>([^)]*)/S/g'
sed "s/^sols(G,N) :- call(G)/sols(G,N) :- nb_setval('\$trace',leap), trace:top(G)/" harness.pl >"$T/h.pl"
# h2: とちゅうで trace が呼ばれたのと同じにして動かす
sed "s/^sols(G,N) :- call(G)/sols(G,N) :- debug, call(G)/" harness.pl >"$T/h2.pl"
for f in core iso must cleanup lib cyclic string global clpfd; do
  { ../tpl -q harness.pl -g "run('$f.txt')" -t halt 2>/dev/null </dev/null | sed "$N" >"$T/$f.a"; } &
  { ../tpl -q "$T/h.pl" -g "use_module(library(trace)),run('$f.txt')" -t halt 2>/dev/null </dev/null | sed "$N" >"$T/$f.b"; } &
  { ../tpl -q "$T/h2.pl" -g "run('$f.txt')" -t halt 2>/dev/null </dev/null | sed "$N" >"$T/$f.c"; } &
done; wait
for f in core iso must cleanup lib cyclic string global clpfd; do diff "$T/$f.a" "$T/$f.b" && diff "$T/$f.a" "$T/$f.c" && echo "$f: same"; done
