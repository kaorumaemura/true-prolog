:- table path/2, fib/2, conn(_,_), a/1, b/1, c/1, left/1, w/1, sp(_,_,min), sp2(_,_,lattice(sh/3)), cnt(_,sum), mx(_,max), lst(_,last), fst(_,first), expr//1, r/2, ack/3, big/2, sg/2.
edge(1,2). edge(2,3). edge(3,1). edge(3,4). edge(5,6).
path(X,Y) :- path(X,Z), edge(Z,Y).
path(X,Y) :- edge(X,Y).
conn(X,Y) :- conn(X,Z), conn(Z,Y).
conn(X,Y) :- edge(X,Y).
fib(0,0). fib(1,1).
fib(N,F) :- N > 1, N1 is N-1, N2 is N-2, fib(N1,F1), fib(N2,F2), F is F1+F2.
a(X) :- b(X). a(1).
b(X) :- c(X). b(X) :- a(Y), Y < 5, X is Y+1.
c(X) :- a(X). c(X) :- b(Y), Y < 7, X is Y+2.
left(X) :- left(X).
w(X) :- edge(X,Y), \+ edge(Y,_).
e(a,b,3). e(b,c,4). e(a,c,9). e(c,a,1). e(c,d,1).
sp(X,Y,C) :- e(X,Y,C).
sp(X,Y,C) :- sp(X,Z,A), e(Z,Y,B), C is A+B.
sp2(X,Y,[X,Y]) :- e(X,Y,_).
sp2(X,Y,P) :- sp2(X,Z,P0), e(Z,Y,_), append(P0,[Y],P).
sh(A,B,C) :- length(A,N), length(B,M), ( M < N -> C = B ; C = A ).
cnt(x,1). cnt(x,2). cnt(y,5).
mx(x,1). mx(x,3). mx(x,2).
lst(x,1). lst(x,3). lst(x,2).
fst(x,1). fst(x,3). fst(x,2).
expr(X) --> expr(Y), "+", term(Z), { X is Y+Z }.
expr(X) --> term(X).
term(X) --> [C], { C >= 0'0, C =< 0'9, X is C-0'0 }.
r(X,Y) :- r(Y,X). r(1,2). r(f(A),A).
ack(0,N,M) :- M is N+1.
ack(M,0,R) :- M > 0, M1 is M-1, ack(M1,1,R).
ack(M,N,R) :- M > 0, N > 0, N1 is N-1, M1 is M-1, ack(M,N1,R1), ack(M1,R1,R).
ed(X,Y) :- between(1,300,X), Y is X mod 300+1.
big(X,Y) :- ed(X,Y).
big(X,Y) :- big(X,Z), Z1 is Z mod 300+1, Y = Z1.
par(X,Y) :- between(2,200,X), Y is X//2.
sg(X,X) :- between(1,200,X).
sg(X,Y) :- par(X,A), sg(A,B), par(Y,B).
s(T,G) :- findall(T,G,L0), sort(L0,L), length(L,N), ( N > 30 -> write(N) ; writeq(L) ), nl.
:- s(X-Y,path(X,Y)), s(Y,path(1,Y)), s(Y,path(5,Y)), s(X-Y,conn(X,Y)), s(Y,conn(2,Y)).
:- fib(300,F), write(F), nl.
:- s(X,a(X)), s(X,b(X)), s(X,c(X)), s(X,left(X)), s(X,w(X)).
:- s(X-Y-C,sp(X,Y,C)), s(X-L,(sp2(a,X,P),length(P,L))), s(X-Y,cnt(X,Y)), s(X-Y,mx(X,Y)), s(X-Y,lst(X,Y)), s(X-Y,fst(X,Y)).
:- atom_codes('1+2+3',L), s(X,phrase(expr(X),L)).
:- s(X-Y,r(X,Y)), s(Y,r(1,Y)).
:- ack(2,30,X), write(X), nl.
:- s(X-Y,big(X,Y)), s(X-Y,sg(X,Y)).
:- catch(fib(a,_),error(E,_),(write(E),nl)), fib(20,F), write(F), nl.
:- abolish_all_tables, s(Y,path(1,Y)).
:- once(path(1,X)), ( X > 0 -> write(ok) ; true ), nl.
