% portable sudoku solver: always fill the cell which has the fewest candidates.
% no library is used, so that it runs on many systems
puzzle(easy,     [5,3,0,0,7,0,0,0,0, 6,0,0,1,9,5,0,0,0, 0,9,8,0,0,0,0,6,0, 8,0,0,0,6,0,0,0,3, 4,0,0,8,0,3,0,0,1, 7,0,0,0,2,0,0,0,6, 0,6,0,0,0,0,2,8,0, 0,0,0,4,1,9,0,0,5, 0,0,0,0,8,0,0,7,9]).
puzzle(hard2010, [0,0,5,3,0,0,0,0,0, 8,0,0,0,0,0,0,2,0, 0,7,0,0,1,0,5,0,0, 4,0,0,0,0,5,3,0,0, 0,1,0,0,7,0,0,0,6, 0,0,3,2,0,0,0,8,0, 0,6,0,5,0,0,0,0,9, 0,0,4,0,0,0,0,3,0, 0,0,0,0,0,9,7,0,0]).
puzzle(hard2012, [8,0,0,0,0,0,0,0,0, 0,0,3,6,0,0,0,0,0, 0,7,0,0,9,0,2,0,0, 0,5,0,0,0,7,0,0,0, 0,0,0,0,4,5,7,0,0, 0,0,0,1,0,0,0,3,0, 0,0,1,0,0,0,0,6,8, 0,0,8,5,0,0,0,1,0, 0,9,0,0,0,0,4,0,0]).
puzzle(clues17,  [0,0,0,0,0,0,0,1,0, 4,0,0,0,0,0,0,0,0, 0,2,0,0,0,0,0,0,0, 0,0,0,0,5,0,4,0,7, 0,0,8,0,0,0,3,0,0, 0,0,1,0,9,0,0,0,0, 3,0,0,4,0,0,2,0,0, 0,5,0,1,0,0,0,0,0, 0,0,0,8,0,6,0,0,0]).

ap([],L,L).
ap([H|T],L,[H|R]) :- ap(T,L,R).

% board: 81 variables. Rs, Cs, Bs: used digits as bits, arguments 1..9
solve(Nums,Vs) :- mk(Nums,0,Es,Fixed,Vs), S0 = s(0,0,0,0,0,0,0,0,0), fix(Fixed,S0,S0,S0,R,C,B), run(Es,R,C,B).
mk([],_,[],[],[]).
mk([N|Ns],I,Es,Fs,[V|Vs]) :- R is I // 9 + 1, C is I mod 9 + 1, B is (R-1) // 3 * 3 + (C-1) // 3 + 1, I1 is I+1, mk1(N,R,C,B,V,Es,Fs,E1,F1), mk(Ns,I1,E1,F1,Vs).
mk1(0,R,C,B,V,[e(R,C,B,V)|E],F,E,F) :- !.
mk1(N,R,C,B,N,E,[e(R,C,B,N)|F],E,F).
fix([],R,C,B,R,C,B).
fix([e(I,J,K,N)|T],R0,C0,B0,R,C,B) :- Bit is 1 << N, set(I,R0,Bit,R1), set(J,C0,Bit,C1), set(K,B0,Bit,B1), fix(T,R1,C1,B1,R,C,B).
set(I,S,Bit,S1) :- arg(I,S,A), 0 =:= A /\ Bit, A1 is A \/ Bit, functor(S1,s,9), cp(1,I,S,A1,S1).
cp(10,_,_,_,_) :- !.
cp(I,I,S,A,T) :- !, arg(I,T,A), I1 is I+1, cp(I1,I,S,A,T).
cp(J,I,S,A,T) :- arg(J,S,X), arg(J,T,X), J1 is J+1, cp(J1,I,S,A,T).

run([],_,_,_) :- !.
run(Es,R,C,B) :- best(Es,R,C,B,10,none,E,Free), del(Es,E,Rest), E = e(I,J,K,V), dig(1,Free,V), Bit is 1 << V,
  set(I,R,Bit,R1), set(J,C,Bit,C1), set(K,B,Bit,B1), run(Rest,R1,C1,B1).
best([],_,_,_,_,f(E,F),E,F).
best([E|Es],R,C,B,N0,E0,E1,F1) :- E = e(I,J,K,_), arg(I,R,X), arg(J,C,Y), arg(K,B,Z), F is 1022 /\ \ (X \/ Y \/ Z), bits(F,0,N), best1(N,E,F,Es,R,C,B,N0,E0,E1,F1).
best1(0,_,_,_,_,_,_,_,_,_,_) :- !, fail.
best1(1,E,F,_,_,_,_,_,_,E,F) :- !.
best1(N,E,F,Es,R,C,B,N0,_,E1,F1) :- N < N0, !, best(Es,R,C,B,N,f(E,F),E1,F1).
best1(_,_,_,Es,R,C,B,N0,E0,E1,F1) :- best(Es,R,C,B,N0,E0,E1,F1).
bits(0,N,N) :- !.
bits(F,N0,N) :- F1 is F /\ (F-1), N1 is N0+1, bits(F1,N1,N).
del([E|T],E1,T) :- E == E1, !.
del([E|T],E1,[E|R]) :- del(T,E1,R).
dig(D,F,V) :- D =< 9, dig1(D,F,V).
dig1(D,F,D) :- 0 =\= F /\ (1 << D).
dig1(D,F,V) :- D1 is D+1, dig(D1,F,V).

% search all the answers, so the work does not depend on the order of digits
count(P,_) :- puzzle(P,L), solve(L,Vs), nb(Vs), fail.
count(_,_).
nb(Vs) :- write(ans(Vs)), nl.
quiet(P) :- puzzle(P,L), solve(L,_), fail.
quiet(_).
rep(0,_) :- !.
rep(N,P) :- quiet(P), N1 is N-1, rep(N1,P).
ms(T) :- statistics(runtime,[T|_]).
bench(P,N) :- ms(A), rep(N,P), ms(B), T is B-A, write(time(P,N,T)), nl.
answers :- count(easy,_), count(hard2010,_), count(hard2012,_), count(clues17,_).
times(K) :- A is 20*K, B is 2*K, bench(easy,A), bench(hard2010,B), bench(hard2012,B), bench(clues17,B).
