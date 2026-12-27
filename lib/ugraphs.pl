% ugraphs: list of Vertex-Neighbours, both are ordered sets
:- module(ugraphs,[add_edges/3,add_vertices/3,complement/2,compose/3,connect_ugraph/3,del_edges/3,del_vertices/3,edges/2,neighbors/3,neighbours/3,reachable/3,top_sort/2,transitive_closure/2,transpose_ugraph/2,ugraph_layers/2,ugraph_union/3,vertices/2,vertices_edges_to_ugraph/3]).
:- use_module(library(ordsets)).
:- use_module(library(assoc)).
vertices([],[]).
vertices([V-_|T],[V|R]) :- vertices(T,R).
edges(G,E) :- findall(V-W,(member(V-N,G),member(W,N)),E).
ends([],[]).
ends([A-B|T],[A,B|R]) :- ends(T,R).
vertices_edges_to_ugraph(V,E,G) :- ends(E,V1), append(V,V1,V2), sort(V2,Vs), sort(E,Es), join(Vs,Es,G).
join([],_,[]).
join([V|T],E,[V-N|G]) :- of(E,V,N,E1), join(T,E1,G).
of([V1-W|E],V,[W|N],R) :- V1 == V, !, of(E,V,N,R).
of(E,_,[],E).
add_vertices(G,V,G1) :- sort(V,S), nov(S,H), ugraph_union(G,H,G1).
nov([],[]).
nov([V|T],[V-[]|R]) :- nov(T,R).
add_edges(G,E,G1) :- vertices_edges_to_ugraph([],E,H), ugraph_union(G,H,G1).
ugraph_union([],G,G).
ugraph_union([V-N|A],B,G) :- uu(B,V,N,A,G).
uu([],V,N,A,[V-N|A]).
uu([W-M|B],V,N,A,G) :- compare(O,V,W), uu(O,V,N,A,W,M,B,G).
uu(<,V,N,A,W,M,B,[V-N|G]) :- uu(A,W,M,B,G).
uu(=,V,N,A,_,M,B,[V-K|G]) :- ord_union(N,M,K), ugraph_union(A,B,G).
uu(>,V,N,A,W,M,B,[W-M|G]) :- uu(B,V,N,A,G).
del_vertices(G,V,G1) :- sort(V,S), dv(G,S,G1).
dv([],_,[]).
dv([V-N|T],S,G) :- ( ord_memberchk(V,S) -> G = G1 ; ord_subtract(N,S,M), G = [V-M|G1] ), dv(T,S,G1).
del_edges(G,E,G1) :- vertices_edges_to_ugraph([],E,H), list_to_assoc(H,A), de(G,A,G1).
de([],_,[]).
de([V-N|T],A,[V-M|G]) :- ( get_assoc(V,A,D) -> ord_subtract(N,D,M) ; M = N ), de(T,A,G).
neighbours(V,G,N) :- member(V1-N0,G), V1 == V, !, N = N0.
neighbors(V,G,N) :- neighbours(V,G,N).
transpose_ugraph(G,T) :- vertices(G,V), edges(G,E), flip(E,F), vertices_edges_to_ugraph(V,F,T).
flip([],[]).
flip([A-B|T],[B-A|R]) :- flip(T,R).
reachable(V,G,R) :- list_to_assoc(G,A), rch([V],A,[V],R).
rch([],_,R,R).
rch([V|Q],A,S0,R) :- ( get_assoc(V,A,N) -> ord_union(S0,N,S,New), append(Q,New,Q1) ; S = S0, Q1 = Q ), rch(Q1,A,S,R).
transitive_closure(G,C) :- vertices(G,V), warshall(V,G,C).
warshall([],G,G).
warshall([V|T],G,C) :- neighbours(V,G,N), wr(G,V,N,G1), warshall(T,G1,C).
wr([],_,_,[]).
wr([X-N|T],V,Y,[X-M|R]) :- ( ord_memberchk(V,N) -> ord_union(N,Y,M) ; M = N ), wr(T,V,Y,R).
complement(G,C) :- vertices(G,V), cm(G,V,C).
cm([],_,[]).
cm([X-N|T],V,[X-M|R]) :- ord_add_element(N,X,N1), ord_subtract(V,N1,M), cm(T,V,R).
compose(A,B,C) :- vertices(A,V1), vertices(B,V2), ord_union(V1,V2,V), list_to_assoc(A,X), list_to_assoc(B,Y), cp(V,X,Y,C).
cp([],_,_,[]).
cp([V|T],X,Y,[V-N|R]) :- ( get_assoc(V,X,M) -> findall(Z,(member(W,M),get_assoc(W,Y,Z)),Zs), ord_union(Zs,N) ; N = [] ), cp(T,X,Y,R).
indeg(G,A) :- vertices(G,V), zero(V,Z), list_to_assoc(Z,A0), edges(G,E), cnt(E,A0,A).
zero([],[]).
zero([V|T],[V-0|R]) :- zero(T,R).
cnt([],A,A).
cnt([_-W|T],A0,A) :- ( get_assoc(W,A0,N) -> true ; N = 0 ), N1 is N+1, put_assoc(W,A0,N1,A1), cnt(T,A1,A).
top_sort(G,L) :- indeg(G,D), vertices(G,V), free(V,D,Q), list_to_assoc(G,A), ts(Q,A,D,L), same_length(V,L).
free([],_,[]).
free([V|T],D,L) :- ( get_assoc(V,D,0) -> L = [V|L1] ; L = L1 ), free(T,D,L1).
ts([],_,_,[]).
ts([V|Q],A,D0,[V|L]) :- ( get_assoc(V,A,N) -> true ; N = [] ), dec(N,D0,D,New), append(New,Q,Q1), ts(Q1,A,D,L).
dec([],D,D,[]).
dec([W|T],D0,D,L) :- get_assoc(W,D0,N), N1 is N-1, put_assoc(W,D0,N1,D1), ( N1 =:= 0 -> L = [W|L1] ; L = L1 ), dec(T,D1,D,L1).
ugraph_layers(G,L) :- indeg(G,D), vertices(G,V), free(V,D,Q), list_to_assoc(G,A), length(V,N), ly(Q,A,D,N,L).
ly([],_,_,N,L) :- !, N =:= 0, L = [].
ly(Q,A,D0,N,[Q|L]) :- length(Q,K), N1 is N-K, lys(Q,A,D0,D,New), sort(New,Q1), ly(Q1,A,D,N1,L).
lys([],_,D,D,[]).
lys([V|Q],A,D0,D,L) :- ( get_assoc(V,A,N) -> true ; N = [] ), dec(N,D0,D1,L1), lys(Q,A,D1,D,L2), append(L1,L2,L).
connect_ugraph(G,S,C) :- vertices(G,V), indeg(G,D), free(V,D,Q), ( V = [V1|_] -> before(V1,S) ; S = '$start' ), C = [S-Q|G].
before(V,S) :- ( integer(V) -> S is V-1 ; S = 0 ).
