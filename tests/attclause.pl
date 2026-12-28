% clauses added after attributed variables were used: head and body of clause/2 must share variables
:- use_module(library(clpfd)).
:- dynamic p/1, q/2, r/1.
t(G) :- ( catch(G,E,(print(E),nl)) -> true ; write(no), nl ).
use(1) :- freeze(X,true), X = 1.
use(2) :- dif(X,a), X = b.
use(3) :- nb_setval(k,[foo]), nb_getval(k,_), nb_setval(k,[]).
use(4) :- X in 1..3, X = 2.
s(I) :- write(I), nl, retractall(p(_)), retractall(q(_,_)), retractall(r(_)),
    assertz((p(X) :- X == ao)), assertz((q(X1,Y1) :- r(Y1), \+ X1 = Y1, ( X1 = f(Z1) -> r(Z1) ; true ))), asserta((r(X2) :- m:r2(X2))),
    clause(p(A),B), ( B = (A1==ao), A1 == A -> write(same) ; write(differ) ), nl,
    listing(p/1), listing(q/2),
    clause(r(C),D), ( D = (_:r2(C1)), C1 == C -> write(same) ; write(differ) ), nl,
    ( retract((p(V) :- V == ao)) -> write(gone) ; write(left) ), nl.
:- t(s(0)).
:- between(1,4,I), t(use(I)), t(s(I)), fail ; true.
