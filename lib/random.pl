:- module(random,[getrand/1,maybe/0,maybe/1,maybe/2,random/1,random/3,random_between/3,random_member/2,random_numlist/4,random_perm2/4,random_permutation/2,random_select/3,random_subseq/3,randseq/3,randset/3,setrand/1]).
random(X) :- X is random_float.
random(L,H,X) :- ( integer(L), integer(H) -> H > L, X is L+random(H-L) ; X is L+(H-L)*random_float ).
random_between(L,H,X) :- must_be(integer,L), must_be(integer,H), H >= L, X is L+random(H-L+1).
random_member(X,L) :- must_be(list,L), length(L,N), N > 0, I is random(N), nth0(I,L,X).
random_select(X,L,R) :- ( is_list(L) -> length(L,N), N > 0, I is random(N), nth0(I,L,X,R) ; length(R,N), I is random(N+1), nth0(I,L,X,R) ).
random_permutation(L,P) :- ( is_list(L) -> perm(L,P) ; perm(P,L) ).
perm(L,P) :- keys(L,K), keysort(K,S), pairs_values(S,P).
keys([],[]).
keys([X|T],[K-X|R]) :- K is random_float, keys(T,R).
random_perm2(A,B,X,Y) :- ( maybe -> X = A, Y = B ; X = B, Y = A ).
maybe :- 0 is random(2).
maybe(P) :- random_float < P.
maybe(K,N) :- random(N) < K.
random_subseq([],[],[]).
random_subseq([X|T],S,R) :- ( maybe -> S = [X|S1], R = R1 ; S = S1, R = [X|R1] ), random_subseq(T,S1,R1).
random_numlist(P,L,H,R) :- numlist(L,H,L0), include(pick(P),L0,R).
pick(P,_) :- maybe(P).
randset(K,N,S) :- must_be(nonneg,K), ( K =< N -> true ; domain_error(sample_size,K) ), rs(K,N,[],S0), sort(S0,S).
rs(0,_,S,S) :- !.
rs(K,N,S0,S) :- X is random(N)+1, ( memberchk(X,S0) -> rs(K,N,S0,S) ; K1 is K-1, rs(K1,N,[X|S0],S) ).
randseq(K,N,L) :- randset(K,N,S), perm(S,L).
setrand(X) :- set_random(seed(X)).
getrand(_) :- throw(error(representation_error(random_state),_)).
