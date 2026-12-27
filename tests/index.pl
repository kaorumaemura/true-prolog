% index by contents of first argument: random assert, retract and calls. the same clauses are kept in a list
:- initialization(main).
:- dynamic(p/2).
main :- det, st(X), print(X), nl, forall(member(M,[1,2,3,4]), (retractall(p(_,_)), run(4000,M,[]))), write(done), nl.
% first argument is a list or a structure: no choice point is left
det :- forall(between(1,100,I), (J is I mod 10, assertz(p([a,J,f(I)],I)))), 
  forall(member(K,[1,50,100]), ( J is K mod 10, call_cleanup(p([a,J,f(K)],V),F=1), print(V-F), nl )),
  findall(V,p([a,3,f(_)],V),L), print(L), nl, findall(V,p([b|_],V),L2), print(L2), nl.
s([a,b],1). s([a,c],2). s([a,d],3). s([b,a],4). s([b,b],5). s([a,b],6). s([b,c],7). s([b,d],8). s([c],9). s([],10). s(x,11). s([a,b,c],12). s("ab",13). s([1.5,2],14). s([1.5,3],15).
st([A,B,C,D,E,F]) :- findall(X,s([a,b],X),A), findall(X,s([a|_],X),B), findall(X,s([b,b],X),C), findall(X,s([1.5,3],X),D), findall(X,s([_],X),E), findall(X,s([zz],X),F).
run(0,_,_) :- !.
run(N,M,Db) :- random_between(0,9,R), op(R,N,M,Db,Db1), N1 is N-1, run(N1,M,Db1).
op(R,_,M,Db,Db1) :- R < 3, !, flag(id,N,N+1), key(M,K), assertz(p(K,N)), append(Db,[K-N],Db1).
op(3,_,M,Db,[K-N|Db]) :- !, flag(id,N,N+1), key(M,K), asserta(p(K,N)).
op(4,_,M,Db,Db1) :- !, key(M,K), ( retract(p(K,V)) -> K1 = K ; V = none ), ( sel(Db,K,V0,Rest) -> Db1 = Rest ; V0 = none, Db1 = Db ), ( V0 == V -> true ; bad(retract(K,V,V0,K1)) ).
op(5,_,M,Db,Db1) :- random_between(0,20,0), !, key(M,K), retractall(p(K,_)), ex(Db,K,Db1).
op(6,_,M,Db,Db1) :- !, key(M,K), key(M,K2), want(Db,K,W), nb_setval(new,[]), % clauses are changed while it runs
  findall(K-V,( p(K,V), ( V mod 2 =:= 0 -> ( retract(p(K2,V2)) -> nb_getval(new,L), nb_setval(new,[r(V2)|L]) ; true )
      ; V mod 9 =:= 1 -> flag(id,I,I+1), assertz(p(K2,I)), nb_getval(new,L), nb_setval(new,[a(K2,I)|L]) ; true ) ),G),
  ( G =@= W -> true ; bad(run(K,G,W)) ), nb_getval(new,L0), reverse(L0,L1), redo(L1,Db,Db1).
op(7,_,M,Db,Db) :- !, key(M,K), want(Db,K,W), findall(K-V,clause(p(K,V),true),G), ( G =@= W -> true ; bad(clause(K,G,W)) ).
op(_,_,M,Db,Db) :- key(M,K), want(Db,K,W), findall(K-V,p(K,V),G), ( G =@= W -> true ; bad(call(K,G,W)) ).
bad(X) :- print(bad(X)), nl.
want(Db,K,W) :- findall(K-V,member(K-V,Db),W).
sel([K0-V0|T],K,V,R) :- ( K0 \= K -> R = [K0-V0|R1], sel(T,K,V,R1) ; V = V0, R = T ).
ex([],_,[]).
ex([K0-V|T],K,R) :- ( K0 \= K -> R = [K0-V|R1] ; R = R1 ), ex(T,K,R1).
redo([],D,D).
redo([a(K,I)|T],D,R) :- append(D,[K-I],D1), redo(T,D1,R).
redo([r(V)|T],D,R) :- rv(D,V,D1), redo(T,D1,R).
rv([_-V|T],V,T) :- !.
rv([X|T],V,[X|R]) :- rv(T,V,R).
% 1: ground lists, 2: sometimes with variables, 3: many kinds, 4: long common beginning
key(1,[A,B]) :- random_between(1,6,A), random_between(1,6,B).
key(2,K) :- key(1,[A,B]), random_between(0,40,R), ( R = 0 -> K = [A|_] ; R = 1 -> K = [_,B] ; K = [A,B] ).
key(3,K) :- random_between(0,9,R), random_between(1,4,A), random_between(1,3,B), k3(R,A,B,K).
key(4,K) :- random_between(1,5,A), numlist(1,60,L), random_between(0,60,R), ( R = 0 -> T = _ ; T = [A] ), append(L,T,K).
k3(0,A,_,A). k3(1,A,_,f(A)). k3(2,A,B,f(B,g(A))). k3(3,A,B,f(g(A),B)). k3(4,A,_,[A,1.5]). k3(5,A,_,[A,100000000000000000000]). k3(6,A,_,[A,"s"]). k3(7,A,_,[A|A]). k3(8,A,B,[[A],[B]]). k3(9,A,B,K) :- ( A = 4, B = 3 -> K = _ ; K = [A,B] ).
