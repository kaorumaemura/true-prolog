% rbtrees: same predicates as red-black trees, but inside it is the AVL tree of library(assoc). rb(Tree)
:- module(rbtrees,[is_rbtree/1,list_to_rbtree/2,ord_list_to_rbtree/2,rb_apply/4,rb_clone/3,rb_del_max/4,rb_del_min/4,rb_delete/3,rb_delete/4,rb_empty/1,rb_fold/4,rb_in/3,rb_insert/4,rb_insert_new/4,rb_keys/2,rb_lookup/3,rb_map/2,rb_map/3,rb_max/3,rb_min/3,rb_new/1,rb_next/4,rb_partial_map/4,rb_previous/4,rb_size/2,rb_update/4,rb_update/5,rb_visit/2]).
:- use_module(library(assoc)).
:- meta_predicate rb_apply(?,?,2,?), rb_fold(3,?,?,?), rb_map(?,2,?), rb_map(1,?), rb_partial_map(?,?,2,?).
rb_new(rb(t)).
rb_empty(rb(t)).
is_rbtree(X) :- nonvar(X), X = rb(T), is_assoc(T).
rb_insert(rb(T),K,V,rb(T1)) :- put_assoc(K,T,V,T1).
rb_insert_new(rb(T),K,V,rb(T1)) :- \+ get_assoc(K,T,_), put_assoc(K,T,V,T1).
rb_lookup(K,V,rb(T)) :- get_assoc(K,T,V).
rb_update(rb(T),K,V,rb(T1)) :- get_assoc(K,T,_,T1,V).
rb_update(rb(T),K,V0,V,rb(T1)) :- get_assoc(K,T,V0,T1,V).
rb_apply(rb(T),K,G,rb(T1)) :- get_assoc(K,T,V0,T1,V), !, call(G,V0,V).
rb_in(K,V,rb(T)) :- gen_assoc(K,T,V).
rb_min(rb(T),K,V) :- min_assoc(T,K,V).
rb_max(rb(T),K,V) :- max_assoc(T,K,V).
rb_next(rb(T),K,N,V) :- nx(T,K,none,p(N,V)).
nx(t,_,p(K,V),p(K,V)).
nx(t(K1,V1,_,L,R),K,B,P) :- ( K1 @> K -> nx(L,K,p(K1,V1),P) ; nx(R,K,B,P) ).
rb_previous(rb(T),K,N,V) :- pv(T,K,none,p(N,V)).
pv(t,_,p(K,V),p(K,V)).
pv(t(K1,V1,_,L,R),K,B,P) :- ( K1 @< K -> pv(R,K,p(K1,V1),P) ; pv(L,K,B,P) ).
rb_delete(rb(T),K,rb(T1)) :- del_assoc(K,T,_,T1).
rb_delete(rb(T),K,V,rb(T1)) :- del_assoc(K,T,V,T1).
rb_del_min(rb(T),K,V,rb(T1)) :- del_min_assoc(T,K,V,T1).
rb_del_max(rb(T),K,V,rb(T1)) :- del_max_assoc(T,K,V,T1).
rb_visit(rb(T),L) :- assoc_to_list(T,L).
rb_keys(rb(T),L) :- assoc_to_keys(T,L).
rb_size(rb(T),N) :- sz(T,0,N).
sz(t,N,N).
sz(t(_,_,_,L,R),N0,N) :- N1 is N0+1, sz(L,N1,N2), sz(R,N2,N).
rb_map(rb(T),G,rb(T1)) :- map_assoc(G,T,T1).
rb_map(G,rb(T)) :- map_assoc(G,T).
rb_fold(G,rb(T),S0,S) :- assoc_to_list(T,L), foldl(G,L,S0,S).
rb_partial_map(T,[],_,T).
rb_partial_map(T,[K|Ks],G,T2) :- ( rb_lookup(K,V0,T) -> call(G,V0,V), rb_update(T,K,V,T1) ; T1 = T ), rb_partial_map(T1,Ks,G,T2).
rb_clone(rb(T),rb(T1),Ps) :- cl(T,T1,Ps,[]).
cl(t,t,P,P).
cl(t(K,_,B,L,R),t(K,V,B,L1,R1),P0,P) :- cl(L,L1,P0,[K-V|P1]), cl(R,R1,P1,P).
list_to_rbtree(L,rb(T)) :- must_be(list,L), foldl(ins,L,t,T).
ins(K-V,T0,T) :- put_assoc(K,T0,V,T).
ord_list_to_rbtree(L,rb(T)) :- ord_list_to_assoc(L,T).
