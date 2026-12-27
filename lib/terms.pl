:- module(terms,[foldsubterms/4,foldsubterms/5,mapargs/3,mapsubterms/3,mapsubterms_var/3,same_functor/2,same_functor/3,same_functor/4,subsumes/2,subsumes_chk/2,term_factorized/3,term_size/2,term_subsumer/3,variant/2]).
:- meta_predicate foldsubterms(3,?,?,?), foldsubterms(4,?,?,?,?), mapargs(2,?,?), mapsubterms(2,?,?), mapsubterms_var(2,?,?).
subsumes_chk(G,S) :- subsumes_term(G,S).
subsumes(G,S) :- subsumes_term(G,S), G = S.
variant(A,B) :- A =@= B.
term_size(T,N) :- ts(T,0,N).
ts(T,N0,N) :- ( compound(T) -> functor(T,_,A), N1 is N0+A+1, T =.. [_|As], foldl(ts,As,N1,N) ; string(T) -> string_length(T,L), N is N0+L//8+3 ; float(T) -> N is N0+1 ; N = N0 ).
same_functor(A,B) :- same_functor(A,B,_,_).
same_functor(A,B,N) :- same_functor(A,B,_,N).
same_functor(A,B,F,N) :- ( nonvar(A) -> functor(A,F,N), functor(B,F,N) ; functor(B,F,N), functor(A,F,N) ).
mapargs(G,T,U) :- T =.. [F|As], maplist(G,As,Bs), U =.. [F|Bs].
mapsubterms(G,T,U) :- ( var(T) -> U = T ; ms(G,T,U) ).
mapsubterms_var(G,T,U) :- ms(G,T,U).
ms(G,T,U) :- ( call(G,T,U0) -> U = U0 ; compound(T) -> T =.. [F|As], ( G = _ -> msl(As,G,Bs) ), U =.. [F|Bs] ; U = T ).
msl([],_,[]).
msl([A|As],G,[B|Bs]) :- ( var(A) -> B = A ; ms(G,A,B) ), msl(As,G,Bs).
foldsubterms(G,T,S0,S) :- ( nonvar(T), call(G,T,S0,S1) -> S = S1 ; compound(T) -> T =.. [_|As], foldl(foldsubterms(G),As,S0,S) ; S = S0 ).
foldsubterms(G,T,U,S0,S) :- ( nonvar(T), call(G,T,U0,S0,S1) -> U = U0, S = S1 ; compound(T) -> T =.. [F|As], foldl(foldsubterms(G),As,Bs,S0,S), U =.. [F|Bs] ; U = T, S = S0 ).
term_subsumer(A,B,G) :- lgg(A,B,G,[],_).
lgg(A,B,G,S0,S) :- ( A == B -> G = A, S = S0 ; compound(A), compound(B), functor(A,F,N), functor(B,F,N) -> A =.. [_|As], B =.. [_|Bs], lggs(As,Bs,Gs,S0,S), G =.. [F|Gs]
    ; member(s(A1,B1,G1),S0), A1 == A, B1 == B -> G = G1, S = S0 ; S = [s(A,B,G)|S0] ).
lggs([],[],[],S,S).
lggs([A|As],[B|Bs],[G|Gs],S0,S) :- lgg(A,B,G,S0,S1), lggs(As,Bs,Gs,S1,S).
% each compound term that is found twice (or contains itself) gets a variable
term_factorized(T,F,S) :- '$vt_new'(V), call_cleanup(( subs([T],V), tf(T,V,F,[],B) ),'$vt_free'(V)), fin(B,S).
subs([],_).
subs([T|Q],V) :- ( compound(T) -> '$vt_add'(V,T,I,N), ( N =:= 1 -> T =.. [_|As], append(As,Q,Q1) ; '$vt_set'(V,I,many), Q1 = Q ) ; Q1 = Q ), subs(Q1,V).
tf(T,V,F,B0,B) :- ( \+ compound(T) -> F = T, B = B0 ; '$vt_find'(V,T,I), '$vt_get'(V,I,many) -> ( memberchk(I-(X=_),B0) -> F = X, B = B0 ; tfa(T,V,G,[I-(F=G)|B0],B) ) ; tfa(T,V,F,B0,B) ).
tfa(T,V,F,B0,B) :- T =.. [N|As], tfs(As,V,Fs,B0,B), F =.. [N|Fs].
tfs([],_,[],B,B).
tfs([A|As],V,[F|Fs],B0,B) :- tf(A,V,F,B0,B1), tfs(As,V,Fs,B1,B).
fin(B,S) :- reverse(B,R), pairs_values(R,S).
