% CLP(FD) benchmarks
:- use_module(library(clpfd)).
t(N,G) :- statistics(cputime,A), ( call(G) -> true ; write(failed), nl ), statistics(cputime,B), C is round((B-A)*1000), write(N), write(' '), write(C), nl.
queens(N,Qs) :- length(Qs,N), Qs ins 1..N, safe(Qs).
safe([]).
safe([Q|Qs]) :- no(Q,Qs,1), safe(Qs).
no(_,[],_).
no(Q,[P|Ps],D) :- Q #\= P, abs(Q-P) #\= D, D1 is D+1, no(Q,Ps,D1).
q8 :- findall(Q,(queens(8,Q),label(Q)),L), length(L,92).
q20 :- queens(20,Q), labeling([ff],Q).
send :- L = [S,E,N,D,M,O,R,Y], L ins 0..9, S*1000+E*100+N*10+D+M*1000+O*100+R*10+E #= M*10000+O*1000+N*100+E*10+Y, M #\= 0, S #\= 0, all_different(L), label(L).
send20 :- ( between(1,20,_), send, fail ; true ).
sudoku(Rs) :- append(Rs,Vs), Vs ins 1..9, maplist(all_distinct,Rs), transpose(Rs,Cs), maplist(all_distinct,Cs), Rs = [A,B,C,D,E,F,G,H,I], blk(A,B,C), blk(D,E,F), blk(G,H,I).
blk([],[],[]).
blk([A,B,C|X],[D,E,F|Y],[G,H,I|Z]) :- all_distinct([A,B,C,D,E,F,G,H,I]), blk(X,Y,Z).
su :- P = [[_,_,_,_,_,_,_,_,_],[_,_,_,_,_,3,_,8,5],[_,_,1,_,2,_,_,_,_],[_,_,_,5,_,7,_,_,_],[_,_,4,_,_,_,1,_,_],[_,9,_,_,_,_,_,_,_],[5,_,_,_,_,_,_,7,3],[_,_,2,_,1,_,_,_,_],[_,_,_,_,4,_,_,_,9]], sudoku(P), append(P,V), labeling([ff],V).
magic :- L = [A,B,C,D,E,F,G,H,I], L ins 1..9, all_different(L), A+B+C #= 15, D+E+F #= 15, G+H+I #= 15, A+D+G #= 15, B+E+H #= 15, C+F+I #= 15, A+E+I #= 15, C+E+G #= 15, findall(L,label(L),R), length(R,8).
knap :- L = [A,B,C,D], L ins 0..20, 5*A+7*B+3*C+11*D #=< 100, V #= 8*A+11*B+4*C+17*D, once(labeling([max(V)],L)).
pyth :- findall(A-B-C,([A,B,C] ins 1..60, A #=< B, A*A+B*B #= C*C, label([A,B,C])),L), length(L,26).
eqb([],[]).
eqb([X|T],[B|R]) :- B #<==> X #= 1, eqb(T,R).
reif :- length(L,12), L ins 0..1, eqb(L,Bs), sum(Bs,#=,6), findall(x,label(L),R), length(R,924).
main :- t(queens8,q8), t(queens20,q20), t(send20,send20), t(magic,magic), t(knap,knap), t(pyth,pyth), t(reif,reif), t(sudoku,su).
