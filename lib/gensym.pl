:- module(gensym,[gensym/2,reset_gensym/0,reset_gensym/1]).
:- dynamic num/2.
gensym(B,S) :- ( retract(num(B,N0)) -> true ; N0 = 0 ), N is N0+1, assertz(num(B,N)), atom_concat(B,N,S).
reset_gensym(B) :- retractall(num(B,_)).
reset_gensym :- retractall(num(_,_)).
