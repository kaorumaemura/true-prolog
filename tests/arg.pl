% arg/3 in compiled clauses. each a/1 must give the same answers as call/1 of the same goal
:- initialization(main).
main :- forall(clause_no(I), ( catch(findall(R,t(I,R),L),error(E,_),L=err(E)), print(I-L), nl )), rnd(3000).
clause_no(I) :- between(1,34,I).
:- dynamic(nothing/0).
t(1,X) :- arg(1,f(a,b),X).
t(2,X) :- arg(3,f(a,b),X).
t(3,X) :- arg(0,f(a,b),X).
t(4,X) :- arg(-1,f(a,b),X).
t(5,X) :- arg(_,_,X).
t(6,X) :- arg(1,_,X).
t(7,X) :- arg(1,abc,X).
t(8,X) :- arg(a,f(a),X).
t(9,X) :- arg(1.0,f(a),X).
t(10,X) :- arg(100000000000000000000,f(a),X).
t(11,X) :- arg(-100000000000000000000,f(a),X).
t(12,N-X) :- arg(N,f(a,b,c),X).
t(13,N-X) :- arg(N,[a,b],X).
t(14,X) :- arg(2,[a,b],X).
t(15,N) :- arg(N,f(a,b,a),a).
t(16,N-Y) :- arg(N,f(g(1),b,g(2)),g(Y)).
t(17,X) :- T = f(_,b), arg(1,T,z), X = T.
t(18,X) :- arg(N,f(a,b,c),_), !, X = N.
t(19,N-A-B-C) :- A = p(C), B = q(A), C = 5, arg(N,f(a,b),_).
t(20,X) :- ( arg(N,f(a,b),b) -> X = yes(N) ; X = no ).
t(21,X) :- ( arg(5,f(a,b),_) -> X = yes ; X = no ).
t(22,X) :- \+ arg(3,f(a,b),_), X = ok.
t(23,N-M) :- ( arg(N,f(a,b),_), arg(M,g(x,y),_) ; N = z, M = z ).
t(24,X) :- arg(1,X,a), X = f(_).
t(25,X) :- X = f(X1,X2), arg(1,X,X2), X1 = 7.
t(26,X) :- arg(1,f(T),T), T = 3, X = T.
t(27,X) :- freeze(V,V > 1), arg(N,f(1,2,3),V), X = N-V.
t(28,X) :- freeze(V,V > 1), arg(1,f(V),2), arg(1,f(V),X).
t(29,X) :- freeze(V,V > 1), arg(1,f(V),1), X = bad.
t(30,X) :- freeze(N,N > 1), arg(N,f(a,b,c),X).
t(31,X) :- arg(1,f("s",1.5),X), arg(2,f("s",1.5),1.5).
t(32,X) :- g(2,f(a,b),X).
t(33,X) :- g(_,f(a,b),X).
t(34,X) :- h(3,f(a,b),X).
% tests come first: choice point is made late
g(N,T,X) :- arg(N,T,Y), Y == b, !, X = first(N).
g(N,T,X) :- X = second(N,T).
h(N,T,X) :- arg(N,T,Y), X = in(Y).
h(N,T,X) :- X = out(N,T).

% random goals: compiled clause and call/1
rnd(0) :- !, write(done), nl.
rnd(K) :- mk(N,T,X), functor(T,_,A), Z = z(K,T),
  findall(r(N,T,X,Z,A),c(N,T,X,Z,A),L1), G = arg(N,T,X), findall(r(N,T,X,Z,A),call(G),L2),
  ( L1 =@= L2 -> true ; print(bad(N,T,X,L1,L2)), nl ),
  findall(r(N,T,X,U,V),d(N,T,X,U,V),L3), findall(r(N,T,X,U,V),(call(arg(N,T,X)),call(arg(U,T,V))),L4),
  ( L3 =@= L4 -> true ; print(bad2(N,T,X)), nl ),
  K1 is K-1, rnd(K1).
c(N,T,X,_,_) :- arg(N,T,X).
d(N,T,X,U,V) :- arg(N,T,Y), Y = X, W = w(Y,N), arg(U,T,V), W = w(_,_).
mk(N,T,X) :- random_between(1,5,A), length(As,A), el(As,V), T =.. [f|As],
  random_between(0,8,R), ( R > 6 -> true ; N = R ), e(X,V).
el([],_).
el([H|T],V) :- e(H,V), el(T,V).
e(X,V) :- random_between(0,6,R), ( R = 0 -> X = V ; R = 1 -> true ; R = 2 -> X = g(V) ; R = 3 -> X = g(_) ; R = 4 -> X = [a] ; X = R ).
