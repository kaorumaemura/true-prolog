% interpreters: a prolog interpreter with cut and exceptions written in prolog, running programs, and itself
:- dynamic(cl/2).
r(( app([],L,L) :- true )).
r(( app([H|T],L,[H|R]) :- app(T,L,R) )).
r(( rev([],[]) :- true )).
r(( rev([H|T],R) :- rev(T,S), app(S,[H],R) )).
r(( q(N,Qs) :- rng(1,N,Ns), sel(Ns,[],Qs) )).
r(( rng(N,N,[N]) :- ! )).
r(( rng(M,N,[M|T]) :- M < N, M1 is M+1, rng(M1,N,T) )).
r(( sel([],Qs,Qs) :- true )).
r(( sel(Un,Safe,Qs) :- del(Q,Un,Un1), \+ att(Q,1,Safe), sel(Un1,[Q|Safe],Qs) )).
r(( del(X,[X|T],T) :- true )).
r(( del(X,[H|T],[H|R]) :- del(X,T,R) )).
r(( att(X,N,[Y|_]) :- ( X is Y+N ; X is Y-N ) )).
r(( att(X,N,[_|Ys]) :- N1 is N+1, att(X,N1,Ys) )).
r(( mx(X,Y,Z) :- X >= Y, !, Z = X )).
r(( mx(_,Y,Y) :- true )).
r(( cnt(0) :- ! )).
r(( cnt(N) :- N1 is N-1, cnt(N1) )).
r(( tst(X) :- catch(bad(X),E,(X = caught(E))) )).
r(( bad(1) :- throw(oops) )).
r(( bad(_) :- X is foo+1, X = X )).
r(( ite(X,Y) :- ( X > 5 -> Y = big ; X > 2 -> Y = mid ; Y = small ) )).
r(( nn(X) :- \+ \+ X = 1, var(X) )).
r(( all(L) :- findall(X-Y,(app(X,Y,[1,2,3])),L) )).
% the interpreter: s(Goal,Cut) , Cut is bound to cut when ! was run
s(true,_) :- !.
s(!,_).
s(!,cut) :- !.
s((A,B),C) :- !, s(A,CA), ( CA == cut -> !, C = cut ; s(B,C) ).
s((A->B;D),C) :- !, ( s(A,_) -> s(B,C) ; s(D,C) ).
s((A->B),C) :- !, ( s(A,_) -> s(B,C) ).
s((A;B),C) :- !, ( s(A,C) ; s(B,C) ).
s(\+ A,_) :- !, \+ s(A,_).
s(call(A),_) :- !, s(A,_).
s(findall(T,G,L),_) :- !, findall(T,s(G,_),L0), L = L0.
s(catch(G,E,R),_) :- !, catch(s(G,_),E,s(R,_)).
s(throw(E),_) :- !, throw(E).
s(G,_) :- predicate_property(G,built_in), !, call(G).
s(G,_) :- functor(G,N,A), functor(H,N,A), findall(H-B,cl(H,B),Cs), try(Cs,G).
try([H-B|T],G) :- ( T == [] -> H = G, s(B,C), ( C == cut -> true ; true ) ; ( H = G, s(B,C), ( C == cut -> ! , fail ; true ) ; try(T,G) ) ).
% simpler and right interpreter with cut by catch and throw of choice level: solve(G,Depth)
v(true,_) :- !.
v((A,B),K) :- !, v(A,K), v(B,K).
v(!,K) :- !, ( true ; throw(cut(K)) ).
v((A->B;C),K) :- !, ( n(A) -> v(B,K) ; v(C,K) ).
v((A->B),K) :- !, ( n(A) -> v(B,K) ).
v((A;B),K) :- !, ( v(A,K) ; v(B,K) ).
v(\+ A,_) :- !, \+ n(A).
v(findall(T,G,L),_) :- !, findall(T,n(G),L).
v(catch(G,E,R),K) :- !, catch(n(G),E,(nocut(E),v(R,K))).
v(throw(E),_) :- !, throw(E).
v(G,_) :- predicate_property(G,built_in), !, call(G).
v(G,_) :- gensym(k,K), catch((cl(G,B),v(B,K)),cut(K),fail).
nocut(E) :- ( nonvar(E), E = cut(_) -> throw(E) ; true ).
n(G) :- gensym(k,K), catch(v(G,K),cut(K),fail).
load :- retractall(cl(_,_)), forall(r((H:-B)),assertz(cl(H,B))).
show(T,G) :- ( catch(findall(T,n(G),L),E,(L = ex(E))) -> true ; L = none ), ( L = ex(error(X,_)) -> write(X) ; write(L) ), nl.
main :- load, numlist(1,30,L30), show(R,rev(L30,R)), show(Q,q(5,Q)), show(Z,mx(3,2,Z)), show(Z,mx(2,3,Z)), show(x,cnt(300)), show(X,(X=1,tst(X))), show(E,catch(bad(1),E,true)), show(E,catch(bad(2),error(E,_),true)), show(Y,ite(9,Y)), show(Y,(member(I,[1,3,7]),ite(I,Y))), show(X,nn(X)), show(L,all(L)), show(U,undefined_thing(U)), show(A-B,(app(A,B,[1,2]),!)), show(A-B,(app(A,B,[1,2]),(A=[_|_],!;fail))),
  findall(Qs,q8(8,Qs),Sols), length(Sols,N8), write(N8), nl.
q8(N,Qs) :- numlist(1,N,Ns), sel8(Ns,[],Qs).
sel8([],Q,Q).
sel8(U,S,Q) :- select(X,U,U1), \+ at8(X,1,S), sel8(U1,[X|S],Q).
at8(X,N,[Y|_]) :- ( X =:= Y+N ; X =:= Y-N ), !.
at8(X,N,[_|T]) :- N1 is N+1, at8(X,N1,T).
:- initialization(main).
