#!/bin/sh
# 起動の引数・#!・終了コード・[user]・残った制約・listing（run.sh から呼ぶ）
P=$(cd .. && pwd)/tpl; D=$(mktemp -d); trap 'rm -r "$D"' EXIT; cd "$D" || exit 1; ln -s "$P" tpl; PATH=$D:$PATH
printf ':- initialization(main, main).\nmain(A) :- print(A), nl.\n' >a.pl
printf 'x(1).\n' >b.pl
{ echo '#!/usr/bin/env tpl'; cat a.pl; } >s; chmod +x s
printf ':- initialization(main, main).\nmain :- foo_x.\n' >e.pl; printf ':- initialization(main, main).\nmain :- fail.\n' >f.pl
printf ':- initialization(main, main).\nmain :- halt(7).\n' >h.pl
printf 'm :- current_prolog_flag(argv,V), print(V), nl.\n' >m.pl
cat >l.pl <<'X'
:- dynamic d/1.
d(1).
a(X, Y) :- b(X), ( X > 1 -> Y = 2 ; \+ X = 3 ), !.
a(_, 'Q z').
b(1).
g --> [x], g.
g --> [].
h(X) => X = 1.
:- table t/2.
t(X,Y) :- t(X,Z), b(Z), Y = Z.
t(1,2).
X
r() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[$?]"; }
r tpl a.pl x y; r tpl a.pl -- x y; r tpl a.pl b.pl -x --y=1; r tpl a.pl x -- y; r tpl a.pl data.txt b.pl; r tpl b.pl a.pl x; r tpl a.pl
r ./s x -v -q b.pl; r ./s; r tpl e.pl; r tpl f.pl; r tpl h.pl
r tpl -q m.pl -g m -t halt -- a b; r tpl -q -g fail; r tpl -q -g 'throw(x)'; r tpl nofile.pl -q
for i in a/2 b g//0 h/1 t/2 d/1 nai/1; do r tpl -q l.pl -g "listing($i)" -t halt; done
tpl -q 2>&1 <<'X'
[user].
zz(1).
zz(X) :- X > 1,
  X < 5.
end_of_file.
zz(3).
listing(zz/1).
dif(X,a).
freeze(X,write(a)).
use_module(library(clpfd)).
X in 1..5, X #> 3.
X #= Y+2, Z = f(X).
dif(X,Y), X = f(Z).
when(ground(X+Y),true).
put_attr(X,foo,bar).
when((nonvar(X);nonvar(Y)),true), Y = 1.
when((nonvar(X);ground(Y+Z)),true).
L=[A|_], A #> 0, A #< 3.
_X #> 3.
X = f(Y,Z,Y).
X = Y, Z = g(X,_W).
X = f(X,Y).
X
