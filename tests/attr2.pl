% GC と属性・WAKE の組み合わせ
queens(N,Qs) :- length(Qs,N), con(Qs), numlist(1,N,L), lab(Qs,L).
con([]). con([Q|Qs]) :- con(Q,Qs,1), con(Qs).
con(_,[],_). con(Q,[R|Rs],D) :- when((nonvar(Q),nonvar(R)), (Q =\= R, abs(Q-R) =\= D)), D1 is D+1, con(Q,Rs,D1).
lab([],_). lab([Q|Qs],L) :- member(Q,L), lab(Qs,L).
q1 :- queens(8,Q), print(Q), nl.
q2 :- findall(Q,queens(6,Q),L), print(L), nl.
sieve(N) :- numlist(2,N,L), sv(L,P), length(P,K), print(K), nl.
sv([],[]). sv([H|T],[H|R]) :- freeze(S,true), S = T, fl(T,H,T1), sv(T1,R).
fl([],_,[]). fl([X|T],H,R) :- freeze(Y,( Y =:= 0 -> R = R1 ; R = [X|R1] )), Y is X mod H, fl(T,H,R1).
gen(0,[]) :- !. gen(N,[N|T]) :- N1 is N-1, freeze(T,true), freeze(T0,gen(N1,T0)), T0 = T.
g :- gen(20000,L), length(L,N), print(N), nl.
prod(N,[N|T]) :- freeze(T,(N1 is N+1, prod(N1,T))).
take(0,_,S,S) :- !. take(N,[X|T],A,S) :- N1 is N-1, A1 is A+X, take(N1,T,A1,S).
lz :- prod(1,L), take(100000,L,0,S), print(S), nl.
cut1(X,Y,Z) :- X = 1, !, Z = Y. cut1(_,_,no).
c1 :- freeze(X,(garbage_collect,fail)), cut1(X,f(a,b),Z), print(Z), nl.
c2 :- freeze(X,(garbage_collect,member(Y,[1,2,3]))), findall(Y-Z,cut1(X,f(Y),Z),L), print(L), nl.
h(X,Y,Z,g(W),V) :- W = Y, integer(X), V = s(Z,Y,W,X), !.
h(_,_,_,_,none).
c3 :- freeze(W,(numlist(1,50,L),garbage_collect,L=[_|_])), h(1,7,k(P,P),g(W),V), print(V), nl.
s1 :- T = f(a,b,c), ( setarg(1,T,z), setarg(2,T,g(_)), garbage_collect, print(T), nl, fail ; garbage_collect, print(T), nl ).
s2 :- T = c(0), ( between(1,1000,_), T = c(N), N1 is N+1, nb_setarg(1,T,N1), fail ; print(T), nl ).
s3 :- b_setval(v,1), ( b_setval(v,f(X)), garbage_collect, b_getval(v,Y), print(Y), nl, X = 1, fail ; b_getval(v,Y), print(Y), nl ).
s4 :- T = c([]), ( member(X,[1,2,3]), T = c(L), nb_setarg(1,T,[f(X,_)|L]), garbage_collect, fail ; T = c([f(A,_),f(B,_)|R]), print(A-B), length(R,K), print(K), nl ).
ex :- freeze(X,throw(oops)), catch((X = 1, true),oops,(print(var(X)),nl)), ( var(X) -> print(still) ; print(bound) ), nl.
nd :- freeze(X,true), freeze(X,member(X,[a,b])), findall(X,( X = _, member(X,[a,b,c]) ),L), print(L), nl.
all :- q1,q2,sieve(300),g,lz,c1,c2,c3,s1,s2,s3,s4,ex,nd.
