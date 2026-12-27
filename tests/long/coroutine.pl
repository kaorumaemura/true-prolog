% attributed variables, freeze, dif, clpfd in long programs, exceptions, cleanup, strings, global state
:- use_module(library(clpfd)).
% hamming numbers by lazy streams with freeze
smul(N,S,R) :- freeze(R,smul1(N,S,R)).
smul1(N,[X|Xs],[Y|Ys]) :- Y is X*N, smul(N,Xs,Ys).
mrg(A,B,C) :- freeze(C,mrg1(A,B,C)).
mrg1([X|Xs],[Y|Ys],[Z|Zs]) :- ( X < Y -> Z = X, mrg(Xs,[Y|Ys],Zs) ; X > Y -> Z = Y, mrg([X|Xs],Ys,Zs) ; Z = X, mrg(Xs,Ys,Zs) ).
hamming(H) :- H = [1|T], smul(2,H,A), smul(3,H,B), smul(5,H,C), mrg(A,B,AB), mrg(AB,C,T).
take(0,_,[]) :- !.
take(N,[X|Xs],[X|Ys]) :- N1 is N-1, take(N1,Xs,Ys).
nthl(1,[X|_],X) :- !.
nthl(N,[_|T],X) :- N1 is N-1, nthl(N1,T,X).
% graph colouring with dif, zebra, scheduling, knapsack, magic square, crypt, golomb
colour(Vs) :- Vs = [A,B,C,D,E,F], maplist([X-Y]>>dif(X,Y),[A-B,A-C,B-C,B-D,C-D,D-E,E-F,C-F,B-F]), maplist([X]>>member(X,[r,g,b]),Vs).
zebra(Owner) :- Vs = [N,C,P,D,S], maplist([L]>>(length(L,5),L ins 1..5,all_different(L)),Vs), N = [En,Sp,Ja,Uk,No], C = [Re,Gr,Wh,Ye,Bl], P = [Do,Sn,Fo,Ho,Ze], D = [Co,Te,Mi,Or,_], S = [Og,Ko,Ch,Lu,Pa],
  En #= Re, Sp #= Do, Co #= Gr, Uk #= Te, Gr #= Wh+1, Og #= Sn, Ko #= Ye, Mi #= 3, No #= 1, abs(Ch-Fo) #= 1, abs(Ko-Ho) #= 1, Lu #= Or, Ja #= Pa, abs(No-Bl) #= 1, append(Vs,All), label(All), nth1(I,N,Ze), nth1(I,[en,sp,ja,uk,no],Owner).
sched(Ss,End) :- Ss = [A,B,C,D,E], Ss ins 0..30, End in 0..30, A+3 #=< B, A+3 #=< C, B+4 #=< D, C+2 #=< D, C+2 #=< E, ( B+4 #=< C ) #\/ ( C+2 #=< B ), D+5 #=< End, E+6 #=< End, once(labeling([min(End)],[End|Ss])).
golomb(N,L) :- length(L,N), L = [0|_], L ins 0..40, chain(L,#<), findall(I-J,(between(1,N,J),J1 is J-1,between(1,J1,I)),Ps), maplist([I-J,D]>>(nth1(I,L,X),nth1(J,L,Y),D #= Y-X),Ps,Ds), all_different(Ds), last(L,M), once(labeling([min(M)],L)).
% own attribute: domain
dom(X,D) :- ( var(D) -> get_attr(X,mydom,D) ; sort(D,S), put_attr(Y,mydom,S), X = Y ).
mydom:attr_unify_hook(D,Y) :- ( get_attr(Y,mydom,E) -> ord_intersection(D,E,F), F \== [], ( F = [V] -> Y = V ; put_attr(Y,mydom,F) ) ; var(Y) -> put_attr(Y,mydom,D) ; ord_memberchk(Y,D) ).
% bank with cleanup and exceptions
:- dynamic(acc/2).
move(A,B,N) :- acc(A,X), acc(B,Y), setup_call_catcher_cleanup(true,(X1 is X-N,Y1 is Y+N,upd(A,X1),upd(B,Y1),( X1 < 0 -> throw(low(A)) ; true )),R,( R == exit -> true ; upd(A,X), upd(B,Y) )).
upd(A,X) :- retract(acc(A,_)), assertz(acc(A,X)).
bank :- retractall(acc(_,_)), assertz(acc(a,100)), assertz(acc(b,0)), forall(member(N,[30,50,40,20,-10]),catch(move(a,b,N),E,(print(E),nl))), findall(X-Y,acc(X,Y),L), msort(L,M), print(M), nl.
main :- hamming(H), take(25,H,L), print(L), nl, nthl(500,H,X500), print(X500), nl, findall(V,colour(V),Cs), length(Cs,NC), print(NC), nl,
  zebra(O), print(O), nl, sched(S,E), print(E), nl, length(S,_), golomb(6,G), last(G,GM), print(GM), nl,
  dom(X,[a,b,c]), dom(Y,[b,c,d]), X = Y, dom(X,D), print(D), nl, ( \+ X = d -> print(ok) ; print(ng) ), nl, dom(Y,[c,e]), print(X), nl, bank,
  length(Q,8), Q ins 1..8, safe(Q), findall(Q,label(Q),Qs), length(Qs,NQ), print(NQ), nl,
  freeze(Z,(write(got(Z)),nl)), freeze(Z,(Z > 3 -> write(big) ; write(small))), Z = 5, nl, when(ground(f(M,N)),(write(M+N),nl)), M = 1, N = 2, ( dif(f(P,R),f(1,2)), P = 1, R = 2 -> write(ng) ; write(ok) ), nl.
safe([]).
safe([Q|Qs]) :- no(Q,Qs,1), safe(Qs).
no(_,[],_).
no(Q,[R|Rs],D) :- Q #\= R, abs(Q-R) #\= D, D1 is D+1, no(Q,Rs,D1).
:- initialization(main).
