% nb_set: sets which are not undone by backtracking. the terms are in a table outside of the heap
:- module(nb_set,[add_nb_set/2,add_nb_set/3,empty_nb_set/1,gen_nb_set/2,nb_set_to_list/2,size_nb_set/2]).
empty_nb_set(nb_set(T)) :- '$vt_new'(T).
add_nb_set(X,S) :- add_nb_set(X,S,_).
add_nb_set(X,nb_set(T),New) :- ( New == false -> '$vt_find'(T,X,_) ; '$vt_add'(T,X,_,N), ( N =:= 1 -> New = true ; New = false ) ).
nb_set_to_list(nb_set(T),L) :- findall(X,'$vt_term'(T,_,X),L0), sort(L0,L).
gen_nb_set(S,X) :- nb_set_to_list(S,L), member(X,L).
size_nb_set(nb_set(T),N) :- '$vt_count'(T,N).
