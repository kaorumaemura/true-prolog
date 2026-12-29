% プログラムのとちゅうに書いた trace
foo(X) :- trace, Y is X+1, write(Y), nl, bar(Y).
bar(X) :- X > 1, baz(X).
baz(_).
top1 :- foo(3), write(ato), nl, baz(1), notrace, baz(2).
loop(N) :- N > 3, !.
loop(N) :- ( N =:= 2 -> trace ; true ), baz(N), N1 is N+1, loop(N1).
c(X) :- trace, member(X,[1,2,3]), X > 1, !, baz(X).
c(9).
m(X) :- member(X,[1,2]), trace, baz(X).
w(X) :- foo(X), Z = [1,2,3], length(Z,_), forall(member(A,Z),(A>0)).
er :- trace, X is foo+1, baz(X).
ca :- catch(er,_,true), baz(c).
fr(X) :- freeze(X,baz(X)), trace, X = 1, baz(k).
:- dynamic dd/1.
dd(X) :- trace, X = 1, baz(X).
q(X,Y) :- ( X = 1, trace ; X = 2 ), ( Y = a, ! ; Y = b ), baz(Y).
deep(0) :- trace, baz(fin).
deep(N) :- N > 0, M is N-1, deep(M), write(N), nl.
ul :- trace, nai_yo(1).
lc :- trace, append(X,[c],[a,b,c]), maplist(baz,X), atom_length(abc,_).
