:- module(pairs,[group_pairs_by_key/2,map_list_to_pairs/3,pairs_keys/2,pairs_keys_values/3,pairs_values/2,transpose_pairs/2]).
:- meta_predicate map_list_to_pairs(2,?,?).
transpose_pairs(P,T) :- flip(P,F), msort(F,T).
flip([],[]).
flip([K-V|T],[V-K|R]) :- flip(T,R).
map_list_to_pairs(F,L,P) :- mp(L,F,P).
mp([],_,[]).
mp([X|T],F,[K-X|R]) :- call(F,X,K), mp(T,F,R).
group_pairs_by_key([],[]).
group_pairs_by_key([K-V|T],[K-[V|Vs]|R]) :- grp(T,K,Vs,T1), group_pairs_by_key(T1,R).
grp([K1-V|T],K,[V|Vs],R) :- K1 == K, !, grp(T,K,Vs,R).
grp(T,_,[],T).
