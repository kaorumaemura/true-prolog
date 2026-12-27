% heaps: pairing heaps. heap(Tree,Size), tree is nil or t(Key,Priority,Children)
:- module(heaps,[add_to_heap/4,delete_from_heap/4,empty_heap/1,get_from_heap/4,heap_size/2,heap_to_list/2,is_heap/1,list_to_heap/2,merge_heaps/3,min_of_heap/3,min_of_heap/5,singleton_heap/3,peek_at_heap/3]).
empty_heap(heap(nil,0)).
singleton_heap(heap(t(X,P,[]),1),P,X).
add_to_heap(heap(H,N),P,X,heap(H1,N1)) :- N1 is N+1, meld(H,t(X,P,[]),H1).
merge_heaps(heap(A,N),heap(B,M),heap(C,K)) :- K is N+M, meld(A,B,C).
meld(nil,B,B) :- !.
meld(A,nil,A) :- !.
meld(t(X,P,A),t(Y,Q,B),T) :- ( P @< Q -> T = t(X,P,[t(Y,Q,B)|A]) ; T = t(Y,Q,[t(X,P,A)|B]) ).
get_from_heap(heap(t(X,P,L),N),P,X,heap(H,N1)) :- N1 is N-1, pair(L,H).
pair([],nil).
pair([A],A) :- !.
pair([A,B|T],H) :- meld(A,B,C), pair(T,D), meld(C,D,H).
min_of_heap(heap(t(X,P,_),_),P,X).
peek_at_heap(H,P,X) :- min_of_heap(H,P,X).
min_of_heap(H,P1,X1,P2,X2) :- get_from_heap(H,P1,X1,H1), min_of_heap(H1,P2,X2).
heap_size(heap(_,N),N).
heap_to_list(H,L) :- ( get_from_heap(H,P,X,H1) -> L = [P-X|T], heap_to_list(H1,T) ; L = [] ).
list_to_heap(L,H) :- empty_heap(H0), foldl(ad,L,H0,H).
ad(P-X,H0,H) :- add_to_heap(H0,P,X,H).
is_heap(H) :- nonvar(H), H = heap(T,N), integer(N), ( T == nil -> N =:= 0 ; nonvar(T), T = t(_,_,L), is_list(L) ).
delete_from_heap(heap(T,N),P,X,heap(H,N1)) :- dl(T,P,X,H), !, N1 is N-1.
dl(t(X1,P1,L),P,X,H) :- ( X1 == X, P1 = P -> pair(L,H) ; select(C,L,R), dl(C,P,X,C1), ( C1 == nil -> H = t(X1,P1,R) ; H = t(X1,P1,[C1|R]) ) ).
