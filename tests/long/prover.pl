% resolution prover with clausal form, a tableau prover, and a propositional solver
:- op(100,fy,~). :- op(500,xfy,&). :- op(500,xfy,v). :- op(550,xfy,=>>). :- op(560,xfx,<=>>).
nnf(A<=>>B,N) :- !, nnf((A=>>B)&(B=>>A),N).
nnf(A=>>B,N) :- !, nnf(~A v B,N).
nnf(A&B,X&Y) :- !, nnf(A,X), nnf(B,Y).
nnf(A v B,X v Y) :- !, nnf(A,X), nnf(B,Y).
nnf(all(X,A),all(X,B)) :- !, nnf(A,B).
nnf(ex(X,A),ex(X,B)) :- !, nnf(A,B).
nnf(~(~A),N) :- !, nnf(A,N).
nnf(~(A<=>>B),N) :- !, nnf(~((A=>>B)&(B=>>A)),N).
nnf(~(A=>>B),N) :- !, nnf(A & ~B,N).
nnf(~(A&B),N) :- !, nnf(~A v ~B,N).
nnf(~(A v B),N) :- !, nnf(~A & ~B,N).
nnf(~all(X,A),ex(X,B)) :- !, nnf(~A,B).
nnf(~ex(X,A),all(X,B)) :- !, nnf(~A,B).
nnf(A,A).
sk(all(X,A),Vs,N0,N,B) :- !, copy_term(X-A-Vs,X1-A1-Vs), sk(A1,[X1|Vs],N0,N,B).
sk(ex(X,A),Vs,N0,N,B) :- !, copy_term(X-A-Vs,X1-A1-Vs), atom_concat(sk,N0,F), X1 =.. [F|Vs], N1 is N0+1, sk(A1,Vs,N1,N,B).
sk(A&B,Vs,N0,N,X&Y) :- !, sk(A,Vs,N0,N1,X), sk(B,Vs,N1,N,Y).
sk(A v B,Vs,N0,N,X v Y) :- !, sk(A,Vs,N0,N1,X), sk(B,Vs,N1,N,Y).
sk(A,_,N,N,A).
% free variable tableau with iterative deepening
prove((A&B),Un,Ls,D) :- !, prove(A,[B|Un],Ls,D).
prove((A v B),Un,Ls,D) :- !, prove(A,Un,Ls,D), prove(B,Un,Ls,D).
prove(all(X,A),Un,Ls,D) :- !, D > 0, D1 is D-1, copy_term(X-A,X1-A1), X1 = X1, append(Un,[all(X,A)],Un1), prove(A1,Un1,Ls,D1).
prove(L,_,Ls,_) :- ( L = ~N -> true ; N = ~L ), member(M,Ls), unify_with_occurs_check(M,N).
prove(L,[N|Un],Ls,D) :- prove(N,Un,[L|Ls],D).
requant(A,A1) :- sk1(A,A1).
sk1(A,B) :- gsk(A,[],0,_,B).
gsk(all(X,A),Vs,N0,N,all(X1,B)) :- !, cp(X,A,Vs,X1,A1), gsk(A1,[X1|Vs],N0,N,B).
gsk(ex(X,A),Vs,N0,N,B) :- !, cp(X,A,Vs,X1,A1), atom_concat(s,N0,F), X1 =.. [F|Vs], N1 is N0+1, gsk(A1,Vs,N1,N,B).
gsk(A&B,Vs,N0,N,X&Y) :- !, gsk(A,Vs,N0,N1,X), gsk(B,Vs,N1,N,Y).
gsk(A v B,Vs,N0,N,X v Y) :- !, gsk(A,Vs,N0,N1,X), gsk(B,Vs,N1,N,Y).
gsk(A,_,N,N,A).
cp(X,A,Vs,X1,A1) :- copy_term(X-A-Vs,X1-A1-Vs).
theorem(F,Max,D) :- nnf(~F,N), requant(N,S), between(1,Max,D), \+ \+ prove(S,[],[],D), !.
t(1,p v ~p).
t(2,((p=>>q)=>>p)=>>p).
t(3,(p=>>q) <=>> (~q=>>(~p))).
t(4,all(X,p(X)) =>> ex(Y,p(Y))).
t(5,ex(X,(d(X) =>> all(Y,d(Y))))).
t(6,all(X,p(X)=>>q(X)) & all(X,p(X)) =>> all(X,q(X))).
t(7,ex(Y,all(X,r(X,Y))) =>> all(X,ex(Y,r(X,Y)))).
t(8,all(X,ex(Y,r(X,Y))) =>> ex(Y,all(X,r(X,Y)))).
t(9,~ex(X,all(Y,(f(X,Y) <=>> ~f(Y,Y))))).
t(10,(all(X,all(Y,all(Z,r(X,Y)&r(Y,Z)=>>r(X,Z)))) & all(X,all(Y,r(X,Y)=>>r(Y,X))) & all(X,ex(Y,r(X,Y)))) =>> all(X,r(X,X))).
t(11,(all(X,(f(X)=>>(g(X)v h(X)))) & ex(X,(f(X)& ~g(X)))) =>> ex(X,h(X)& f(X))).
t(12,ex(X,ex(Y,all(Z,((f(X,Y)=>>(f(Y,Z)&f(Z,Z)))&((f(X,Y)&g(X,Y))=>>(g(X,Z)&g(Z,Z)))))))).
% DPLL
dpll(Cs,M) :- dp(Cs,[],M).
dp([],M,M) :- !.
dp(Cs,M0,M) :- \+ memberchk([],Cs), ( member([L],Cs) -> true ; Cs = [[L0|_]|_], ( L = L0 ; neg(L0,L) ) ), asg(Cs,L,Cs1), dp(Cs1,[L|M0],M).
neg(-A,A) :- !.
neg(A,-A).
asg([],_,[]).
asg([C|Cs],L,R) :- ( memberchk(L,C) -> R = R1 ; neg(L,N), rm(C,N,C1), R = [C1|R1] ), asg(Cs,L,R1).
rm([],_,[]).
rm([X|T],N,R) :- ( X == N -> R = R1 ; R = [X|R1] ), rm(T,N,R1).
php(N,Cs) :- N1 is N+1, findall(C,(between(1,N1,I),findall(x(I,J),between(1,N,J),C)),A), findall([-x(I,J),-x(K,J)],(between(1,N,J),between(1,N1,I),between(1,N1,K),I<K),B), append(A,B,Cs).
queens(N,Cs) :- findall(C,(between(1,N,I),findall(q(I,J),between(1,N,J),C)),A), findall([-q(I,J),-q(K,L)],(between(1,N,I),between(1,N,J),between(I,N,K),between(1,N,L),(I,J)\==(K,L),at(I,J,K,L)),B), append(A,B,Cs).
at(I,J,K,L) :- ( I =:= K ; J =:= L ; abs(I-K) =:= abs(J-L) ), !.
main :- t(N,F), write(N), write(' '), ( theorem(F,6,D) -> write(proved(D)) ; write(open) ), nl, fail.
main :- php(4,C), ( dpll(C,_) -> write(sat) ; write(unsat) ), nl, queens(6,Q), length(Q,N), write(N), nl, dpll(Q,M), findall(q(I,J),member(q(I,J),M),L), sort(L,S), write(S), nl.
:- initialization(main).
