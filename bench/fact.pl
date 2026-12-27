% factorial of big numbers: simple recursion, accumulator, and splitting the range in halves
f1(0,1) :- !.
f1(N,F) :- M is N-1, f1(M,G), F is N*G.
f2(N,F) :- f2(N,1,F).
f2(0,F,F) :- !.
f2(N,A,F) :- B is A*N, M is N-1, f2(M,B,F).
f3(N,F) :- pr(1,N,F).
pr(A,A,A) :- !.
pr(A,B,P) :- M is (A+B)//2, M1 is M+1, pr(A,M,X), pr(M1,B,Y), P is X*Y.
t(G,N) :- H =.. [G,N,F], statistics(runtime,[A|_]), call(H), statistics(runtime,[B|_]), T is B-A, write(time(G,N,T)), write(' '), nl, nb(F).
nb(_).
p(G,N) :- H =.. [G,N,F], call(H), write(F), nl.
times :- t(f1,1000), t(f1,10000), t(f2,10000), t(f3,10000), t(f1,30000), t(f3,100000), t(f3,1000000).
