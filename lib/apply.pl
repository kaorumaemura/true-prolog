:- module(apply,[convlist/3,exclude/3,foldl/4,foldl/5,foldl/6,foldl/7,include/3,maplist/2,maplist/3,maplist/4,maplist/5,maplist/6,maplist/7,partition/4,partition/5,foldr/4,scanl/4,scanl/5,scanl/6,scanl/7,forall/2]).
:- meta_predicate convlist(2,?,?), foldl(5,?,?,?,?,?), foldl(6,?,?,?,?,?,?), foldr(3,?,?,?), partition(2,?,?,?,?), scanl(3,?,?,?), scanl(4,?,?,?,?), scanl(5,?,?,?,?,?), scanl(6,?,?,?,?,?,?), maplist(5,?,?,?,?,?), maplist(6,?,?,?,?,?,?).
convlist(G,L,R) :- conv(L,G,R).
conv([],_,[]).
conv([X|T],G,R) :- ( call(G,X,Y) -> R = [Y|R1] ; R = R1 ), conv(T,G,R1).
maplist(G,A,B,C,D,E) :- ml(A,B,C,D,E,G).
ml([],[],[],[],[],_).
ml([A|As],[B|Bs],[C|Cs],[D|Ds],[E|Es],G) :- call(G,A,B,C,D,E), ml(As,Bs,Cs,Ds,Es,G).
maplist(G,A,B,C,D,E,F) :- ml(A,B,C,D,E,F,G).
ml([],[],[],[],[],[],_).
ml([A|As],[B|Bs],[C|Cs],[D|Ds],[E|Es],[F|Fs],G) :- call(G,A,B,C,D,E,F), ml(As,Bs,Cs,Ds,Es,Fs,G).
foldl(G,A,B,C,S0,S) :- fl(A,B,C,G,S0,S).
fl([],[],[],_,S,S).
fl([A|As],[B|Bs],[C|Cs],G,S0,S) :- call(G,A,B,C,S0,S1), fl(As,Bs,Cs,G,S1,S).
foldl(G,A,B,C,D,S0,S) :- fl(A,B,C,D,G,S0,S).
fl([],[],[],[],_,S,S).
fl([A|As],[B|Bs],[C|Cs],[D|Ds],G,S0,S) :- call(G,A,B,C,D,S0,S1), fl(As,Bs,Cs,Ds,G,S1,S).
foldr(G,L,S0,S) :- fr(L,G,S0,S).
fr([],_,S,S).
fr([X|T],G,S0,S) :- fr(T,G,S0,S1), call(G,X,S1,S).
partition(P,L,A,B,C) :- part(L,P,A,B,C).
part([],_,[],[],[]).
part([X|T],P,L,E,G) :- call(P,X,D), part(D,X,P,T,L,E,G).
part(<,X,P,T,[X|L],E,G) :- part(T,P,L,E,G).
part(=,X,P,T,L,[X|E],G) :- part(T,P,L,E,G).
part(>,X,P,T,L,E,[X|G]) :- part(T,P,L,E,G).
scanl(G,L,S0,[S0|R]) :- sc(L,G,S0,R).
sc([],_,_,[]).
sc([X|T],G,S0,[S|R]) :- call(G,X,S0,S), sc(T,G,S,R).
scanl(G,L,M,S0,[S0|R]) :- sc(L,M,G,S0,R).
sc([],[],_,_,[]).
sc([X|T],[Y|U],G,S0,[S|R]) :- call(G,X,Y,S0,S), sc(T,U,G,S,R).
scanl(G,L,M,N,S0,[S0|R]) :- sc(L,M,N,G,S0,R).
sc([],[],[],_,_,[]).
sc([X|T],[Y|U],[Z|V],G,S0,[S|R]) :- call(G,X,Y,Z,S0,S), sc(T,U,V,G,S,R).
scanl(G,L,M,N,O,S0,[S0|R]) :- sc(L,M,N,O,G,S0,R).
sc([],[],[],[],_,_,[]).
sc([X|T],[Y|U],[Z|V],[W|Q],G,S0,[S|R]) :- call(G,X,Y,Z,W,S0,S), sc(T,U,V,Q,G,S,R).
