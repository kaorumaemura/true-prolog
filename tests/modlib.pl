:- use_module(modlib_m).
:- go.
:- catch(use_module(library(http/http_open)),E,(print(E),nl)).
:- catch(undefd(1),E,(print(E),nl)).
:- set_prolog_flag(double_quotes,atom).
:- phrase(integer(X,Y,Z),[]) -> true ; true.
:- use_module(library(dcg/basics)), atom_codes('12 a',C), phrase((integer(X),blanks,remainder(R)),C), atom_codes(A,R), print(X-A), nl.
subset(1,2).
:- subset(X,Y), print(X-Y), nl.
:- set_prolog_flag(unknown,fail), ( nofoo -> true ; write(f) ), nl, ( list_to_assoc([],A) -> print(A) ; write(ng) ), nl.
:- use_module(modlib_r).
:- own(X), pairs_keys([a-1,b-2],K), last([1,2],L), print(X-K-L), nl.
