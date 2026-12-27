:- module(mm,[go/0]).
:- use_module(library(assoc)).
:- use_module(library(yall)).
subset(x,y).
:- table reach/2.
reach(X,Y) :- reach(X,Z), ed(Z,Y).
reach(X,Y) :- ed(X,Y).
ed(1,2). ed(2,1).
go :- subset(A,B), write(A-B), nl, findall(Y,reach(1,Y),L0), sort(L0,L), write(L), nl, maplist([X,Y1]>>dbl(X,Y1),[1,2],M), write(M), nl, list_to_ord_set([b,a],S), write(S), nl, last([1,2],Q), write(Q), nl.
dbl(X,Y) :- Y is X*2.
