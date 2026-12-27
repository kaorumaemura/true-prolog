% symbolic algebra: derivative, simplify, integrate polynomials, rational matrices, polynomials
d(X,X,1) :- !.
d(C,_,0) :- atomic(C), !.
d(A+B,X,DA+DB) :- !, d(A,X,DA), d(B,X,DB).
d(A-B,X,DA-DB) :- !, d(A,X,DA), d(B,X,DB).
d(A*B,X,DA*B+A*DB) :- !, d(A,X,DA), d(B,X,DB).
d(A/B,X,(DA*B-A*DB)/B^2) :- !, d(A,X,DA), d(B,X,DB).
d(A^N,X,N*A^M*DA) :- integer(N), !, M is N-1, d(A,X,DA).
d(sin(A),X,cos(A)*DA) :- !, d(A,X,DA).
d(cos(A),X,-(sin(A)*DA)) :- !, d(A,X,DA).
d(exp(A),X,exp(A)*DA) :- !, d(A,X,DA).
d(log(A),X,DA/A) :- !, d(A,X,DA).
d(-A,X,-DA) :- d(A,X,DA).
simp(E,S) :- s1(E,E1), ( E1 == E -> S = E ; simp(E1,S) ).
s1(E,E) :- atomic(E), !.
s1(E,S) :- E =.. [F|As], maplist(s1,As,Bs), E1 =.. [F|Bs], ( r(E1,S) -> true ; S = E1 ).
r(X+0,X). r(0+X,X). r(X-0,X). r(X*1,X). r(1*X,X). r(_*0,0). r(0*_,0). r(X/1,X). r(0/_,0). r(_^0,1). r(X^1,X). r(-(-X),X). r(0-X,-X). r(-0,0).
r(A+B,C) :- integer(A), integer(B), C is A+B.
r(A-B,C) :- integer(A), integer(B), C is A-B.
r(A*B,C) :- integer(A), integer(B), C is A*B.
r(-A,B) :- integer(A), B is -A.
r(X-X,0). r(X+X,2*X). r(X*X,X^2).
r(X*N,N*X) :- integer(N), \+ integer(X).
r(N*(M*X),K*X) :- integer(N), integer(M), K is N*M.
r(X*(N*Y),N*(X*Y)) :- integer(N), \+ integer(X).
r(X+ -Y,X-Y). r(X- -Y,X+Y). r(X*X^N,X^M) :- integer(N), M is N+1. r(N*X+M*X,K*X) :- integer(N), integer(M), K is N+M.
nth(0,E,_,E) :- !.
nth(N,E,X,R) :- d(E,X,D), simp(D,S), N1 is N-1, nth(N1,S,X,R).
ev(X,X,V,V) :- !.
ev(N,_,_,N) :- number(N), !.
ev(E,X,V,R) :- E =.. [F|As], evs(As,X,V,Bs), G =.. [F|Bs], R is G.
evs([],_,_,[]).
evs([A|T],X,V,[B|S]) :- ev(A,X,V,B), evs(T,X,V,S).
% polynomials: list of Coef-Exp, big numbers
pm(P,Q,R) :- findall(E-C,(member(A-I,P),member(B-J,Q),E is I+J,C is A*B),L), keysort(L,S), coll(S,R).
coll([],[]).
coll([E-C],[C-E]) :- !.
coll([E-A,E-B|T],R) :- !, C is A+B, coll([E-C|T],R).
coll([E-C|T],[C-E|R]) :- coll(T,R).
pow(_,0,[1-0]) :- !.
pow(P,N,R) :- N mod 2 =:= 0, !, M is N//2, pow(P,M,Q), pm(Q,Q,R).
pow(P,N,R) :- M is N-1, pow(P,M,Q), pm(P,Q,R).
% rationals q(N,D), gaussian elimination on Hilbert matrix
q(N,D,q(A,B)) :- G is gcd(N,D)*sign(D), A is N//G, B is D//G.
qa(q(A,B),q(C,D),R) :- N is A*D+C*B, M is B*D, q(N,M,R).
qs(q(A,B),q(C,D),R) :- N is A*D-C*B, M is B*D, q(N,M,R).
qm(q(A,B),q(C,D),R) :- N is A*C, M is B*D, q(N,M,R).
qd(q(A,B),q(C,D),R) :- N is A*D, M is B*C, q(N,M,R).
hil(N,Rs) :- findall(R,(between(1,N,I),findall(q(1,D),(between(1,N,J),D is I+J-1),R)),Rs).
det([],q(1,1)).
det(Rs,D) :- select([P|Ps],Rs,Rest), P \= q(0,_), !, elim(Rest,P,Ps,R1), det(R1,D1), qm(P,D1,D).
elim([],_,_,[]).
elim([[A|As]|T],P,Ps,[Bs|R]) :- qd(A,P,F), row(As,Ps,F,Bs), elim(T,P,Ps,R).
row([],[],_,[]).
row([A|As],[P|Ps],F,[B|Bs]) :- qm(F,P,X), qs(A,X,B), row(As,Ps,F,Bs).
main :- ( member(E,[x^3+2*x,sin(x)*cos(x),exp(x^2),log(x^2+1),x/(x+1),(x+1)^5,sin(cos(x))]), d(E,x,D), simp(D,S), write(E), write(' -> '), write(S), nl, ev(S,x,2,V), W is round(V*1000000), write(W), nl, fail ; true ),
  nth(4,x^6+sin(x),x,R), write(R), nl, nth(5,x*exp(x),x,R5), term_size1(R5,Z), write(Z), nl,
  pow([1-0,1-1,3-2],25,P), length(P,L), nth0(25,P,C), write(L-C), nl, foldl([A-_,X0,X1]>>(X1 is X0+A),P,0,Sum), Sum =:= 5^25, write(ok), nl,
  forall(between(1,9,N),(hil(N,H),det(H,q(_,Den)),write(Den),nl)).
term_size1(T,1) :- atomic(T), !.
term_size1(T,N) :- T =.. [_|As], maplist(term_size1,As,Ns), sum_list(Ns,M), N is M+1.
:- initialization(main).
