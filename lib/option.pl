:- module(option,[merge_options/3,meta_options/3,option/2,option/3,select_option/3,select_option/4]).
:- meta_predicate meta_options(1,:,?).
opt(T,N,V) :- must_be(compound,T), T =.. [N,V].
find(N,[H|T],V) :- ( nonvar(H), one(H,N,V0) -> V = V0 ; find(N,T,V) ).
one(H,N,V) :- ( H = (N0=V0) -> N0 == N, V = V0 ; compound(H), functor(H,N,1), arg(1,H,V) ).
option(O,L) :- ( compound(O), O =.. [N,V] -> find(N,L,V0), V = V0 ; memberchk(O,L) ).
option(O,L,D) :- opt(O,N,V), ( find(N,L,V0) -> V = V0 ; V = D ).
select_option(O,L,R) :- opt(O,N,V), sel(L,N,V0,R0), !, V = V0, R = R0.
select_option(O,L,R,D) :- opt(O,N,V), ( sel(L,N,V0,R0) -> V = V0, R = R0 ; V = D, R = L ).
sel([H|T],N,V,R) :- ( nonvar(H), one(H,N,V0) -> V = V0, R = T ; R = [H|R1], sel(T,N,V,R1) ).
merge_options(New,Old,M) :- canon(New,N), canon(Old,O), drop(O,N,O1), append(N,O1,L), sort(L,M).
canon(L,C) :- maplist(can,L,C0), sort(C0,C).
can(X,Y) :- ( X = (N=V) -> Y =.. [N,V] ; Y = X ).
drop([],_,[]).
drop([H|T],N,R) :- functor(H,F,A), functor(G,F,A), ( memberchk(G,N) -> R = R1 ; R = [H|R1] ), drop(T,N,R1).
meta_options(P,M:L,R) :- maplist(mo(P,M),L,R).
mo(P,M,X,Y) :- ( X =.. [N,V], call(P,N), \+ ( nonvar(V), V = _:_ ) -> Y =.. [N,M:V] ; Y = X ).
