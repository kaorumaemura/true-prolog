% ordsets: sorted lists without duplicates
:- module(ordsets,[is_ordset/1,list_to_ord_set/2,ord_add_element/3,ord_del_element/3,ord_disjoint/2,ord_empty/1,ord_intersect/2,ord_intersect/3,ord_intersection/2,ord_intersection/3,ord_intersection/4,ord_memberchk/2,ord_insert/3,ord_selectchk/3,ord_seteq/2,ord_subset/2,ord_subtract/3,ord_symdiff/3,ord_union/2,ord_union/3,ord_union/4]).
is_ordset(L) :- is_list(L), ok(L).
ok([]).
ok([X|T]) :- ok(T,X).
ok([],_).
ok([Y|T],X) :- X @< Y, ok(T,Y).
list_to_ord_set(L,S) :- sort(L,S).
ord_empty([]).
ord_seteq(A,B) :- A == B.
ord_memberchk(X,[Y|T]) :- compare(O,X,Y), ( O = (=) -> true ; O = (>), ord_memberchk(X,T) ).
ord_add_element(S,X,R) :- ord_union(S,[X],R).
ord_insert(S,X,R) :- ord_union(S,[X],R).
ord_del_element(S,X,R) :- ord_subtract(S,[X],R).
ord_selectchk(X,[Y|T],R) :- compare(O,X,Y), ( O = (=) -> R = T ; O = (>), R = [Y|R1], ord_selectchk(X,T,R1) ).
ord_union([],B,B).
ord_union([X|A],B,R) :- un(B,X,A,R).
un([],X,A,[X|A]).
un([Y|B],X,A,R) :- compare(O,X,Y), un(O,X,A,Y,B,R).
un(<,X,A,Y,B,[X|R]) :- un(A,Y,B,R).
un(=,X,A,_,B,[X|R]) :- ord_union(A,B,R).
un(>,X,A,Y,B,[Y|R]) :- un(B,X,A,R).
ord_union(Ls,S) :- length(Ls,N), ( N =:= 0 -> S = [] ; uns(N,Ls,_,S) ).
uns(1,[S|L],L,S) :- !.
uns(N,L0,L,S) :- N1 is N//2, N2 is N-N1, uns(N1,L0,L1,A), uns(N2,L1,L,B), ord_union(A,B,S).
ord_union(A,B,U,New) :- ord_subtract(B,A,New), ord_union(A,B,U).
ord_subtract([],_,[]).
ord_subtract([X|A],B,R) :- sb(B,X,A,R).
sb([],X,A,[X|A]).
sb([Y|B],X,A,R) :- compare(O,X,Y), sb(O,X,A,Y,B,R).
sb(<,X,A,Y,B,[X|R]) :- ( A = [X1|A1] -> sb([Y|B],X1,A1,R) ; R = [] ).
sb(=,_,A,_,B,R) :- ord_subtract(A,B,R).
sb(>,X,A,_,B,R) :- sb(B,X,A,R).
ord_intersection([],_,[]).
ord_intersection([X|A],B,R) :- ic(B,X,A,R).
ic([],_,_,[]).
ic([Y|B],X,A,R) :- compare(O,X,Y), ic(O,X,A,Y,B,R).
ic(<,_,A,Y,B,R) :- ic(A,Y,B,R).
ic(=,X,A,_,B,[X|R]) :- ord_intersection(A,B,R).
ic(>,X,A,_,B,R) :- ic(B,X,A,R).
ord_intersection([],[]).
ord_intersection([S|Ls],R) :- ics(Ls,S,R).
ics([],S,S).
ics([A|Ls],S,R) :- ord_intersection(S,A,S1), ics(Ls,S1,R).
ord_intersection(A,B,I,D) :- ord_intersection(A,B,I), ord_subtract(B,A,D).
ord_intersect(A,B) :- \+ ord_disjoint(A,B).
ord_intersect(A,B,I) :- ord_intersection(A,B,I).
ord_disjoint(A,B) :- ord_intersection(A,B,[]).
ord_subset(A,B) :- ord_subtract(A,B,[]).
ord_symdiff(A,B,R) :- ord_subtract(A,B,X), ord_subtract(B,A,Y), ord_union(X,Y,R).
