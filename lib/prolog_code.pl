:- module(prolog_code,[comma_list/2,extend_goal/3,head_name_arity/3,is_control_goal/1,is_predicate_indicator/1,mkconj/3,mkdisj/3,most_general_goal/2,pi_head/2,semicolon_list/2]).
comma_list(C,L) :- ( nonvar(C) -> cl(C,L,[]) ; lc(L,C) ).
cl(C,L0,L) :- ( nonvar(C), C = (A,B) -> cl(A,L0,L1), cl(B,L1,L) ; L0 = [C|L] ).
lc([X],X) :- !.
lc([X|T],(X,R)) :- lc(T,R).
semicolon_list(C,L) :- ( nonvar(C) -> sl(C,L,[]) ; ls(L,C) ).
sl(C,L0,L) :- ( nonvar(C), C = (A;B) -> sl(A,L0,L1), sl(B,L1,L) ; L0 = [C|L] ).
ls([X],X) :- !.
ls([X|T],(X;R)) :- ls(T,R).
mkconj(A,B,C) :- ( A == true -> C = B ; B == true -> C = A ; C = (A,B) ).
mkdisj(A,B,C) :- ( ( A == false ; A == fail ) -> C = B ; ( B == false ; B == fail ) -> C = A ; ( A == true ; B == true ) -> C = true ; C = (A;B) ).
is_control_goal(G) :- var(G), !, fail.
is_control_goal(G) :- memberchk(G,[(_,_),(_;_),(_->_),(_*->_),\+_]).
is_predicate_indicator(P) :- nonvar(P), ( P = M:Q -> atom(M), is_predicate_indicator(Q) ; ( P = N/A ; P = N//A ), atom(N), integer(A), A >= 0 ), !.
head_name_arity(H,N,A) :- functor(H,N,A).
most_general_goal(G,X) :- ( G = M:G1 -> X = M:X1, most_general_goal(G1,X1) ; functor(G,N,A), functor(X,N,A) ).
extend_goal(G,As,G1) :- ( As == [] -> G1 = G ; G = M:G2 -> G1 = M:G3, extend_goal(G2,As,G3) ; G =.. L, append(L,As,L1), G1 =.. L1 ).
pi_head(P,H) :- ( ( nonvar(P), P = M:P1 ; nonvar(H), H = M:_ ) -> P = M:P1, H = M:H1, pi_head(P1,H1) ; nonvar(H) -> functor(H,N,A), P = N/A ; P = N/A -> functor(H,N,A) ; P = N//A0, A is A0+2, functor(H,N,A) ).
