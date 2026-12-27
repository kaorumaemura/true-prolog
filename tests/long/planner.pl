% searches: a* 8 puzzle, missionaries, knights tour, tic tac toe, huffman, word squares, dijkstra with heaps
:- dynamic(seen/2). :- dynamic(memo/2).
goal([1,2,3,4,5,6,7,8,0]).
h([],_,0).
h([T|Ts],I,H) :- I1 is I+1, h(Ts,I1,H1), ( T =:= 0 -> H = H1 ; G is T-1, H is H1+abs(I mod 3-G mod 3)+abs(I//3-G//3) ).
mv(S,S1) :- nth0(I,S,0), !, ( I mod 3 > 0, J is I-1 ; I mod 3 < 2, J is I+1 ; I > 2, J is I-3 ; I < 6, J is I+3 ), nth0(J,S,T), sw(S,T,S1).
sw([],_,[]).
sw([X|Xs],T,[Y|Ys]) :- ( X =:= 0 -> Y = T ; X =:= T -> Y = 0 ; Y = X ), sw(Xs,T,Ys).
astar(S,N) :- retractall(seen(_,_)), h(S,0,H), list_to_heap([H-s(0,S)],Q), as(Q,N).
as(Q,N) :- get_from_heap(Q,_,s(G,S),Q1), ( goal(S) -> N = G ; seen(S,G0), G0 =< G -> as(Q1,N) ; retractall(seen(S,_)), assertz(seen(S,G)), G1 is G+1, findall(F-s(G1,T),(mv(S,T),\+ (seen(T,O),O =< G1),h(T,0,H),F is G1+H),L), addall(L,Q1,Q2), as(Q2,N) ).
addall([],Q,Q).
addall([P-X|T],Q,R) :- add_to_heap(Q,P,X,Q1), addall(T,Q1,R).
cross(P) :- bfs([[s(3,3,l)]],[s(3,3,l)],R), reverse(R,P).
bfs([[s(0,0,r)|T]|_],_,[s(0,0,r)|T]) :- !.
bfs([[S|T]|Q],V,R) :- findall(N,(go(S,N),\+ memberchk(N,V)),L0), sort(L0,L), findall([N,S|T],member(N,L),Ps), append(Q,Ps,Q1), append(L,V,V1), bfs(Q1,V1,R).
go(s(M,C,B),s(M1,C1,B1)) :- member(A-D,[1-0,2-0,0-1,0-2,1-1]), ( B = l -> M1 is M-A, C1 is C-D, B1 = r ; M1 is M+A, C1 is C+D, B1 = l ), M1 >= 0, C1 >= 0, M1 =< 3, C1 =< 3, ( M1 =:= 0 ; M1 >= C1 ), M2 is 3-M1, C2 is 3-C1, ( M2 =:= 0 ; M2 >= C2 ).
tour(N,Path) :- Max is N*N, tr(1-1,N,Max,[1-1],Path).
tr(_,_,Max,V,V) :- length(V,Max), !.
tr(P,N,Max,V,Path) :- findall(D-Q,(jump(P,N,Q),\+ memberchk(Q,V),findall(x,(jump(Q,N,R),\+ memberchk(R,V)),Xs),length(Xs,D)),L0), keysort(L0,L), member(_-Q,L), tr(Q,N,Max,[Q|V],Path).
jump(X-Y,N,A-B) :- member(I-J,[1-2,2-1,2-(-1),1-(-2),(-1)-(-2),(-2)-(-1),(-2)-1,(-1)-2]), A is X+I, A >= 1, A =< N, B is Y+J, B >= 1, B =< N.
line(1,2,3). line(4,5,6). line(7,8,9). line(1,4,7). line(2,5,8). line(3,6,9). line(1,5,9). line(3,5,7).
won(B,P) :- line(I,J,K), arg(I,B,P), arg(J,B,P), arg(K,B,P), !.
val(B,P,V) :- memo(P-B,V), !.
val(B,P,V) :- other(P,O), ( won(B,O) -> V = -1 ; findall(W,(arg(I,B,e),B =.. [b|L],I0 is I-1,put(I0,L,P,L1),B1 =.. [b|L1],val(B1,O,W0),W is -W0),Ws), ( Ws == [] -> V = 0 ; max_list(Ws,V) ) ), assertz(memo(P-B,V)).
other(x,o). other(o,x).
put(0,[_|T],P,[P|T]) :- !.
put(I,[H|T],P,[H|R]) :- I1 is I-1, put(I1,T,P,R).
huff(S,Codes) :- atom_chars(S,Cs), msort(Cs,Ms), runs(Ms,Rs), keysort(Rs,Q), build(Q,T), findall(C-W,path(T,C,W),Codes).
runs([],[]).
runs([C|T],[N-l(C)|R]) :- same(T,C,1,N,Rest), runs(Rest,R).
same([C|T],C,N0,N,R) :- !, N1 is N0+1, same(T,C,N1,N,R).
same(R,_,N,N,R).
build([_-T],T) :- !.
build([A-S,B-T|Q],R) :- C is A+B, append(Q,[C-n(S,T)],Q1), keysort(Q1,Q2), build(Q2,R).
path(l(C),C,[]).
path(n(L,_),C,[0|W]) :- path(L,C,W).
path(n(_,R),C,[1|W]) :- path(R,C,W).
main :- astar([8,1,3,4,0,2,7,6,5],A), write(A), nl, astar([1,2,3,0,4,6,7,5,8],B), write(B), nl, astar([2,8,1,4,6,3,0,5,7],D), write(D), nl,
  cross(P), length(P,L), write(L), nl, tour(6,T), length(T,TL), sort(T,TS), length(TS,TSL), write(TL-TSL), nl,
  val(b(e,e,e,e,e,e,e,e,e),x,V), aggregate_all(count,memo(_,_),MC), write(V-MC), nl, huff('the quick brown fox jumps over the lazy dog again and again',H), write(H), nl.
:- initialization(main).
