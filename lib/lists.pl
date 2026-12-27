% lists: predicates which are not in the system itself
:- module(lists,[append/2,append/3,clumped/2,delete/3,flatten/2,intersection/3,is_set/1,last/2,list_to_set/2,max_list/2,max_member/2,max_member/3,member/2,memberchk/2,min_list/2,min_member/2,min_member/3,nextto/3,nth0/3,nth0/4,nth1/3,nth1/4,numlist/3,permutation/2,prefix/2,proper_length/2,reverse/2,same_length/2,select/3,select/4,selectchk/3,selectchk/4,subseq/3,subset/2,subtract/3,sum_list/2,sumlist/2,union/3,pairs_keys/2,pairs_keys_values/3,pairs_values/2]).
:- meta_predicate max_member(2,?,?), min_member(2,?,?).
nextto(X,Y,[X,Y|_]).
nextto(X,Y,[_|T]) :- nextto(X,Y,T).
prefix([],_).
prefix([X|A],[X|B]) :- prefix(A,B).
proper_length(L,N) :- is_list(L), length(L,N).
same_length([],[]).
same_length([_|A],[_|B]) :- same_length(A,B).
subseq([],[],[]).
subseq([X|T],S,[X|R]) :- subseq(T,S,R).
subseq([X|T],[X|S],R) :- subseq(T,S,R).
subset([],_) :- !.
subset([X|T],L) :- memberchk(X,L), subset(T,L).
is_set(L) :- is_list(L), length(L,N), sort(L,S), length(S,N).
clumped(L,R) :- clump(L,R).
clump([],[]).
clump([X|T],[X-N|R]) :- same(T,X,1,N,T1), clump(T1,R).
same([Y|T],X,N0,N,R) :- X == Y, !, N1 is N0+1, same(T,X,N1,N,R).
same(T,_,N,N,T).
max_member(P,M,[H|T]) :- best(T,H,P,M).
best([],M,_,M).
best([X|T],M0,P,M) :- ( call(P,M0,X) -> best(T,X,P,M) ; best(T,M0,P,M) ).
min_member(P,M,[H|T]) :- least(T,H,P,M).
least([],M,_,M).
least([X|T],M0,P,M) :- ( call(P,X,M0) -> least(T,X,P,M) ; least(T,M0,P,M) ).
selectchk(X,Xs,Y,Ys) :- select(X,Xs,Y,Ys), !.
