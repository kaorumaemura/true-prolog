% random tests: compare libraries and tabling with simple definitions. prints ok for each group
:- use_module(library(assoc)).
:- set_random(seed(7)).
rep(N,G) :- forall(between(1,N,I),( G -> true ; write(failed(I,G)), nl )).
t(N,K,G) :- rep(K,G), write(N), write(' ok'), nl.
key(K) :- X is random(40), nth0(Y,[X,f(X),a],K0), Y =:= X mod 2, !, K = K0.
assoc :- N is random(60), step(N,t,[],T,L), is_assoc(T), assoc_to_list(T,P), msort(L,P).
step(0,T,L,T,L) :- !.
step(N,T0,L0,T,L) :- key(K), ( 0 is random(3), get_assoc(K,T0,V) -> del_assoc(K,T0,V,T1), selectchk(K-V,L0,L1) ; put_assoc(K,T0,N,T1), ( selectchk(K-_,L0,L2) -> true ; L2 = L0 ), L1 = [K-N|L2] ),
  ( is_assoc(T1) -> true ; write(bad(T1)), nl ), N1 is N-1, step(N1,T1,L1,T,L).
heap :- findall(P-x,(between(1,30,_),P is random(50)),L), list_to_heap(L,H), heap_to_list(H,S), msort(L,S).
sets :- rs(A), rs(B), ord_union(A,B,U), append(A,B,C), sort(C,U), ord_subtract(A,B,D), findall(X,(member(X,A),\+ memberchk(X,B)),D), ord_intersection(A,B,I), findall(X,(member(X,A),memberchk(X,B)),I), ord_symdiff(A,B,S), ord_subtract(U,I,S).
rs(S) :- findall(X,(between(1,15,_),X is random(25)),L), sort(L,S).
:- dynamic e/2.
:- table p/2, q/2.
p(X,Y) :- e(X,Y).
p(X,Y) :- p(X,Z), p(Z,Y).
q(X,Y) :- e(X,Z), q2(Z,Y).
q(X,Y) :- e(X,Y).
:- table q2/2.
q2(X,Y) :- q(X,Y).
q2(X,Y) :- e(Y,X), q(X,Y).
graph(N,M) :- abolish_all_tables, retractall(e(_,_)), forall(between(1,M,_),(X is random(N),Y is random(N),( e(X,Y) -> true ; assertz(e(X,Y)) ))).
clo(X,S) :- findall(Y,e(X,Y),L), sort(L,S0), grow(S0,S).
grow(S0,S) :- findall(Y,(member(X,S0),e(X,Y)),L), append(S0,L,L1), sort(L1,S1), ( S1 == S0 -> S = S0 ; grow(S1,S) ).
tab :- graph(12,16), X is random(12), clo(X,S), findall(Y,p(X,Y),L), sort(L,S), findall(Y,q(X,Y),L2), sort(L2,S), forall(between(0,11,Z),(clo(Z,S1),findall(Y,p(Z,Y),L3),sort(L3,S1))).
% cyclic: two graphs as terms, compare with bisimulation of finite unfolding
cyc :- length(V,4), mk(V,V), V = [A,B|_], ( A == B -> E = yes ; E = no ), unf(12,A,A1), unf(12,B,B1), ( A1 == B1 -> E1 = yes ; E1 = no ), E == E1, copy_term(V,W), W == V, ( A = B -> E == yes ; E == no ), findall(V,true,[W2]), W2 = V.
mk([],_).
mk([X|T],V) :- I is random(4), J is random(4), nth0(I,V,P), nth0(J,V,Q), F is random(2), ( F =:= 0 -> X = f(P,Q) ; X = g(P) ), !, mk(T,V).
mk([_|T],V) :- mk(T,V).
unf(0,_,x) :- !.
unf(N,T,U) :- N1 is N-1, ( T = f(A,B) -> unf(N1,A,A1), unf(N1,B,B1), U = f(A1,B1) ; T = g(A) -> unf(N1,A,A1), U = g(A1) ; U = v ).
% each cleanup runs exactly once
cln :- nb_setval(n,0), nb_setval(m,0), catch(( between(1,5,_), nest(4), 0 is random(4) -> true ; true ),_,true), nb_getval(n,N), nb_getval(m,M), N =:= M.
inc(K) :- nb_getval(K,V), V1 is V+1, nb_setval(K,V1).
nest(0) :- !, X is random(4), ( X =:= 0 -> throw(x) ; X =:= 1 -> fail ; X =:= 2 -> true ; member(_,[a,b,c]) ).
nest(N) :- N1 is N-1, setup_call_cleanup(inc(n),nest(N1),(numlist(1,50,L),sum_list(L,_),inc(m))), ( 0 is random(3) -> ! ; true ).
:- t(assoc,300,assoc), t(heap,200,heap), t(sets,300,sets), t(tab,60,tab), t(cyc,300,cyc), t(cln,1500,cln).
