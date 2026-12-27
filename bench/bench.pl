% portable benchmarks. bench(Name,Times)
app([],L,L).
app([H|T],L,[H|R]) :- app(T,L,R).
nrev([],[]).
nrev([H|T],R) :- nrev(T,RT), app(RT,[H],R).
range(N,N,[N]) :- !.
range(M,N,[M|T]) :- M < N, M1 is M+1, range(M1,N,T).
loop(0,_) :- !.
loop(N,G) :- \+ \+ callb(G), N1 is N-1, loop(N1,G).
callb(nrev) :- range(1,30,L), nrev(L,_).
callb(tak) :- tak(18,12,6,_).
callb(fib) :- fib(23,_).
callb(queens) :- range(1,8,L), findall(Q,queens(L,Q),Qs), len(Qs,0,92).
callb(qsort) :- qs([27,74,17,33,94,18,46,83,65,2,32,53,28,85,99,47,28,82,6,11,55,29,39,81,90,37,10,0,66,51,7,21,85,27,31,63,75,4,95,99,11,28,61,74,18,92,40,53,59,8],_,[]).
callb(deriv) :- ops8, divide10, log10, times10.
callb(zebra) :- zebra(_).
callb(prime) :- range(2,2000,L), sift(L,P), len(P,0,303).
callb(assert) :- as(2000), use(2000).
callb(atoms) :- at(2000).
callb(findall) :- range(1,1000,L), findall(X-Y,(mem(X,L),Y is X*X),R), len(R,0,1000).
callb(crypt) :- crypt.
callb(count) :- count(0,100000).
callb(poly) :- poly.
len([],N,N).
len([_|T],A,N) :- A1 is A+1, len(T,A1,N).
mem(X,[X|_]).
mem(X,[_|T]) :- mem(X,T).
count(N,N) :- !.
count(M,N) :- M1 is M+1, count(M1,N).
tak(X,Y,Z,A) :- X =< Y, !, Z = A.
tak(X,Y,Z,A) :- X1 is X-1, Y1 is Y-1, Z1 is Z-1,
    tak(X1,Y,Z,A1), tak(Y1,Z,X,A2), tak(Z1,X,Y,A3), tak(A1,A2,A3,A).
fib(0,0) :- !.
fib(1,1) :- !.
fib(N,F) :- N1 is N-1, N2 is N-2, fib(N1,F1), fib(N2,F2), F is F1+F2.
queens(Ns,Qs) :- queens(Ns,[],Qs).
queens([],Qs,Qs).
queens(U,S,Qs) :- sel(Q,U,U1), \+ attack(Q,S), queens(U1,[Q|S],Qs).
attack(X,Xs) :- attack(X,1,Xs).
attack(X,N,[Y|_]) :- X is Y+N.
attack(X,N,[Y|_]) :- X is Y-N.
attack(X,N,[_|Ys]) :- N1 is N+1, attack(X,N1,Ys).
sel(X,[X|T],T).
sel(X,[H|T],[H|R]) :- sel(X,T,R).
qs([X|L],R,R0) :- part(L,X,L1,L2), qs(L2,R1,R0), qs(L1,R,[X|R1]).
qs([],R,R).
part([X|L],Y,[X|L1],L2) :- X =< Y, !, part(L,Y,L1,L2).
part([X|L],Y,L1,[X|L2]) :- part(L,Y,L1,L2).
part([],_,[],[]).
ops8 :- d((x+1)*((^(x,2)+2)*(^(x,3)+3)),x,_).
divide10 :- d(((((((((x/x)/x)/x)/x)/x)/x)/x)/x)/x,x,_).
log10 :- d(log(log(log(log(log(log(log(log(log(log(x)))))))))),x,_).
times10 :- d(((((((((x*x)*x)*x)*x)*x)*x)*x)*x)*x,x,_).
d(U+V,X,DU+DV) :- !, d(U,X,DU), d(V,X,DV).
d(U-V,X,DU-DV) :- !, d(U,X,DU), d(V,X,DV).
d(U*V,X,DU*V+U*DV) :- !, d(U,X,DU), d(V,X,DV).
d(U/V,X,(DU*V-U*DV)/(^(V,2))) :- !, d(U,X,DU), d(V,X,DV).
d(^(U,N),X,DU*N*(^(U,N1))) :- !, integer(N), N1 is N-1, d(U,X,DU).
d(log(U),X,DU/U) :- !, d(U,X,DU).
d(X,X,1) :- !.
d(_,_,0).
right(X,Y,[X,Y|_]).
right(X,Y,[_|T]) :- right(X,Y,T).
next(X,Y,L) :- right(X,Y,L).
next(X,Y,L) :- right(Y,X,L).
zebra(O) :- H = [h(_,norwegian,_,_,_),_,h(_,_,_,milk,_),_,_],
    mem(h(red,english,_,_,_),H), mem(h(green,_,_,coffee,_),H), mem(h(_,spanish,dog,_,_),H), mem(h(_,ukrainian,_,tea,_),H),
    right(h(ivory,_,_,_,_),h(green,_,_,_,_),H), mem(h(_,_,snails,_,winston),H), mem(h(yellow,_,_,_,kools),H),
    next(h(_,_,_,_,chesterfield),h(_,_,fox,_,_),H), next(h(_,_,_,_,kools),h(_,_,horse,_,_),H),
    mem(h(_,_,_,orange_juice,luckystrike),H), mem(h(_,japanese,_,_,parliament),H), next(h(_,norwegian,_,_,_),h(blue,_,_,_,_),H),
    mem(h(_,O,zebra,_,_),H).
sift([],[]).
sift([P|Xs],[P|Ps]) :- rem(Xs,P,Ys), sift(Ys,Ps).
rem([],_,[]).
rem([X|Xs],P,Ys) :- 0 is X mod P, !, rem(Xs,P,Ys).
rem([X|Xs],P,[X|Ys]) :- rem(Xs,P,Ys).
:- dynamic(fact/2).
as(0) :- !.
as(N) :- assertz(fact(N,x)), N1 is N-1, as(N1).
use(0) :- !.
use(N) :- retract(fact(N,_)), N1 is N-1, use(N1).
at(0) :- !.
at(N) :- number_codes(N,L), atom_codes(A,[0'a|L]), atom_length(A,_), atom_concat(A,b,B), atom_chars(B,_), N1 is N-1, at(N1).
crypt :- mem(A,[1,2,3,4,5,6,7,8,9]), mem(B,[0,2,4,6,8]), mem(C,[1,2,3,4,5,6,7,8,9]), mem(D,[1,2,3,4,5,6,7,8,9]), mem(E,[1,3,5,7,9]),
    X is (A*100+B*10+C)*(D*10+E), X =:= 7*12345, !.
crypt.
poly :- p1(P), pow(12,P,_).
p1(p(x,[t(0,1),t(1,p(y,[t(0,1),t(1,p(z,[t(0,1),t(1,1)]))]))])).
pow(0,_,1) :- !.
pow(N,P,R) :- M is N-1, pow(M,P,R0), pmul(P,R0,R).
padd(p(V,T1),p(V,T2),p(V,T)) :- !, tadd(T1,T2,T).
padd(p(V1,T1),p(V2,T2),p(V1,T)) :- V1 @< V2, !, add0(T1,p(V2,T2),T).
padd(P,p(V,T2),p(V,T)) :- !, add0(T2,P,T).
padd(p(V,T1),C,p(V,T)) :- !, add0(T1,C,T).
padd(A,B,C) :- C is A+B.
add0([t(0,C)|T],P,[t(0,D)|T]) :- !, padd(C,P,D).
add0(T,P,[t(0,P)|T]).
tadd([],X,X) :- !.
tadd(X,[],X) :- !.
tadd([t(E,C1)|X],[t(E,C2)|Y],[t(E,C)|Z]) :- !, padd(C1,C2,C), tadd(X,Y,Z).
tadd([t(E1,C1)|X],[t(E2,C2)|Y],[t(E1,C1)|Z]) :- E1 < E2, !, tadd(X,[t(E2,C2)|Y],Z).
tadd(X,[t(E,C)|Y],[t(E,C)|Z]) :- tadd(X,Y,Z).
pmul(p(V,T1),p(V,T2),p(V,T)) :- !, tmul(T1,T2,T).
pmul(p(V1,T1),p(V2,T2),p(V1,T)) :- V1 @< V2, !, cmul(T1,p(V2,T2),T).
pmul(P,p(V,T2),p(V,T)) :- !, cmul(T2,P,T).
pmul(p(V,T1),C,p(V,T)) :- !, cmul(T1,C,T).
pmul(A,B,C) :- C is A*B.
cmul([],_,[]).
cmul([t(E,C)|T],P,[t(E,D)|R]) :- pmul(C,P,D), cmul(T,P,R).
tmul([],_,[]) :- !.
tmul([t(E,C)|X],T2,T) :- one(T2,E,C,P1), tmul(X,T2,P2), tadd(P1,P2,T).
one([],_,_,[]).
one([t(E1,C1)|X],E,C,[t(E2,C2)|Y]) :- E2 is E1+E, pmul(C1,C,C2), one(X,E,C,Y).
time_ms(T) :- statistics(runtime,[T|_]).
b(G,N) :- time_ms(T0), loop(N,G), time_ms(T1), T is T1-T0, write(G), write(' '), write(T), nl.
all :- b(nrev,100000), b(tak,200), b(fib,200), b(queens,200), b(qsort,50000), b(deriv,300000), b(zebra,500), b(prime,200), b(assert,200), b(atoms,500), b(findall,2000), b(crypt,300), b(count,500), b(poly,300).
