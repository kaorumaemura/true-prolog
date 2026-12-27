:- module(dcg_high_order,[sequence//2,sequence//3,sequence//5,optional//2,foreach//2,foreach//3]).
:- meta_predicate sequence(3,?,?,?), sequence(3,//,?,?,?), sequence(//,3,//,//,?,?,?), optional(//,//,?,?), foreach(0,//,?,?), foreach(0,//,//,?,?).
sequence(G,[H|T]) --> call(G,H), sequence(G,T).
sequence(_,[]) --> [].
sequence(G,S,L) --> sq(L,G,S).
sq([H|T],G,S) --> call(G,H), ( S, !, sq1(T,G,S) ; { T = [] } ).
sq([],_,_) --> [].
sq1([H|T],G,S) --> call(G,H), ( S, !, sq1(T,G,S) ; { T = [] } ).
sequence(B,G,S,E,L) --> B, sequence(G,S,L), E, !.
optional(M,_) --> M, !.
optional(_,D) --> D.
foreach(G,B) --> foreach(G,B,[]).
foreach(G,B,S) --> { findall(B,G,L) }, fe(L,S).
fe([],_) --> [].
fe([B|T],S) --> B, fe1(T,S).
fe1([],_) --> [].
fe1([B|T],S) --> S, B, fe1(T,S).
