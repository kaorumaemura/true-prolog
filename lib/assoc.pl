% assoc: AVL trees. t, or t(Key,Value,Balance,Left,Right). Balance: '<' left is deeper, '-' same, '>' right is deeper
:- module(assoc,[assoc_to_keys/2,assoc_to_list/2,assoc_to_values/2,del_assoc/4,del_max_assoc/4,del_min_assoc/4,empty_assoc/1,gen_assoc/3,get_assoc/3,get_assoc/5,is_assoc/1,list_to_assoc/2,map_assoc/2,map_assoc/3,max_assoc/3,min_assoc/3,ord_list_to_assoc/2,put_assoc/4]).
:- meta_predicate map_assoc(1,?), map_assoc(2,?,?).
empty_assoc(t).
chk(T) :- ( var(T) -> instantiation_error(T) ; T == t -> true ; T = t(_,_,_,_,_) -> true ; type_error(btree,T) ).
get_assoc(K,T,V) :- ( T = t(K1,V1,_,L,R), nonvar(T) -> compare(O,K,K1), get(O,K,V,V1,L,R) ; chk(T), fail ).
get(=,_,V,V,_,_).
get(<,K,V,_,L,_) :- get_assoc(K,L,V).
get(>,K,V,_,_,R) :- get_assoc(K,R,V).
get_assoc(K,t(K1,V1,B,L,R),V,t(K1,V2,B,L1,R1),N) :- compare(O,K,K1), get(O,K,V,V1,L,R,N,V2,L1,R1).
get(=,_,V,V,L,R,N,N,L,R).
get(<,K,V,V1,L,R,N,V1,L1,R) :- get_assoc(K,L,V,L1,N).
get(>,K,V,V1,L,R,N,V1,L,R1) :- get_assoc(K,R,V,R1,N).
put_assoc(K,T0,V,T) :- put(T0,K,V,T,_).
% last argument: did the tree become deeper?
put(t,K,V,t(K,V,-,t,t),yes).
put(t(K1,V1,B,L,R),K,V,T,D) :- compare(O,K,K1), put(O,K,V,K1,V1,B,L,R,T,D).
put(=,K,V,_,_,B,L,R,t(K,V,B,L,R),no).
put(<,K,V,K1,V1,B,L,R,T,D) :- put(L,K,V,L1,D1), grow_l(D1,B,K1,V1,L1,R,T,D).
put(>,K,V,K1,V1,B,L,R,T,D) :- put(R,K,V,R1,D1), grow_r(D1,B,K1,V1,L,R1,T,D).
grow_l(no,B,K,V,L,R,t(K,V,B,L,R),no).
grow_l(yes,-,K,V,L,R,t(K,V,<,L,R),yes).
grow_l(yes,>,K,V,L,R,t(K,V,-,L,R),no).
grow_l(yes,<,K,V,L,R,T,no) :- rot_l(L,K,V,R,T,_).
grow_r(no,B,K,V,L,R,t(K,V,B,L,R),no).
grow_r(yes,-,K,V,L,R,t(K,V,>,L,R),yes).
grow_r(yes,<,K,V,L,R,t(K,V,-,L,R),no).
grow_r(yes,>,K,V,L,R,T,no) :- rot_r(R,K,V,L,T,_).
% left is deeper by 2. last argument: did the tree become less deep?
rot_l(t(K1,V1,<,A,B),K,V,C,t(K1,V1,-,A,t(K,V,-,B,C)),yes).
rot_l(t(K1,V1,-,A,B),K,V,C,t(K1,V1,>,A,t(K,V,<,B,C)),no).
rot_l(t(K1,V1,>,A,t(K2,V2,B2,B,C)),K,V,D,t(K2,V2,-,t(K1,V1,X,A,B),t(K,V,Y,C,D)),yes) :- mid(B2,X,Y).
rot_r(t(K1,V1,>,B,C),K,V,A,t(K1,V1,-,t(K,V,-,A,B),C),yes).
rot_r(t(K1,V1,-,B,C),K,V,A,t(K1,V1,<,t(K,V,>,A,B),C),no).
rot_r(t(K1,V1,<,t(K2,V2,B2,B,C),D),K,V,A,t(K2,V2,-,t(K,V,X,A,B),t(K1,V1,Y,C,D)),yes) :- mid(B2,X,Y).
mid(<,-,>).
mid(-,-,-).
mid(>,<,-).
% deletion. last argument: did it become less deep?
del_assoc(K,T0,V,T) :- del(T0,K,V,T,_).
del(t(K1,V1,B,L,R),K,V,T,D) :- compare(O,K,K1), del(O,K,V,K1,V1,B,L,R,T,D).
del(<,K,V,K1,V1,B,L,R,T,D) :- del(L,K,V,L1,D1), short_l(D1,B,K1,V1,L1,R,T,D).
del(>,K,V,K1,V1,B,L,R,T,D) :- del(R,K,V,R1,D1), short_r(D1,B,K1,V1,L,R1,T,D).
del(=,_,V,_,V,B,L,R,T,D) :- ( L == t -> T = R, D = yes ; R == t -> T = L, D = yes ; delmax(L,K1,V1,L1,D1), short_l(D1,B,K1,V1,L1,R,T,D) ).
short_l(no,B,K,V,L,R,t(K,V,B,L,R),no).
short_l(yes,-,K,V,L,R,t(K,V,>,L,R),no).
short_l(yes,<,K,V,L,R,t(K,V,-,L,R),yes).
short_l(yes,>,K,V,L,R,T,D) :- rot_r(R,K,V,L,T,D).
short_r(no,B,K,V,L,R,t(K,V,B,L,R),no).
short_r(yes,-,K,V,L,R,t(K,V,<,L,R),no).
short_r(yes,>,K,V,L,R,t(K,V,-,L,R),yes).
short_r(yes,<,K,V,L,R,T,D) :- rot_l(L,K,V,R,T,D).
del_min_assoc(T0,K,V,T) :- delmin(T0,K,V,T,_).
delmin(t(K1,V1,B,L,R),K,V,T,D) :- ( L == t -> K = K1, V = V1, T = R, D = yes ; delmin(L,K,V,L1,D1), short_l(D1,B,K1,V1,L1,R,T,D) ).
del_max_assoc(T0,K,V,T) :- delmax(T0,K,V,T,_).
delmax(t(K1,V1,B,L,R),K,V,T,D) :- ( R == t -> K = K1, V = V1, T = L, D = yes ; delmax(R,K,V,R1,D1), short_r(D1,B,K1,V1,L,R1,T,D) ).
min_assoc(t(K1,V1,_,L,_),K,V) :- ( L == t -> K = K1, V = V1 ; min_assoc(L,K,V) ).
max_assoc(t(K1,V1,_,_,R),K,V) :- ( R == t -> K = K1, V = V1 ; max_assoc(R,K,V) ).
gen_assoc(K,T,V) :- chk(T), ( ground(K) -> get_assoc(K,T,V) ; gen(T,K,V) ).
gen(t(K1,V1,_,L,R),K,V) :- ( gen(L,K,V) ; K = K1, V = V1 ; gen(R,K,V) ).
assoc_to_list(T,L) :- chk(T), tl(T,L,[]).
tl(t,L,L).
tl(t(K,V,_,A,B),L0,L) :- tl(A,L0,[K-V|L1]), tl(B,L1,L).
assoc_to_keys(T,L) :- assoc_to_list(T,P), pairs_keys(P,L).
assoc_to_values(T,L) :- assoc_to_list(T,P), pairs_values(P,L).
list_to_assoc(L,T) :- pairs(L), msort(L,S), ( sorted(S,1) -> true ; domain_error(unique_key_pairs,L) ), build(S,T).
ord_list_to_assoc(L,T) :- pairs(L), ( sorted(L,1) -> true ; domain_error(key_ordered_pairs,L) ), build(L,T).
pairs(L) :- must_be(list,L), pairs1(L).
pairs1([]).
pairs1([P|T]) :- must_be(pair,P), pairs1(T).
sorted([],_).
sorted([K-_|T],_) :- sorted1(T,K).
sorted1([],_).
sorted1([K-_|T],K0) :- K0 @< K, sorted1(T,K).
build(L,T) :- length(L,N), build(N,L,[],T,_).
build(0,L,L,t,0) :- !.
build(N,L0,L,t(K,V,B,A,C),D) :- NL is N//2, NR is N-1-NL, build(NL,L0,[K-V|L1],A,DL), build(NR,L1,L,C,DR), D is DL+1, ( DL =:= DR -> B = (-) ; B = (<) ).
map_assoc(_,t).
map_assoc(P,t(_,V,_,L,R)) :- map_assoc(P,L), call(P,V), map_assoc(P,R).
map_assoc(_,t,t).
map_assoc(P,t(K,V,B,L,R),t(K,W,B,L1,R1)) :- map_assoc(P,L,L1), call(P,V,W), map_assoc(P,R,R1).
is_assoc(T) :- nonvar(T), isa(T,_), assoc_to_keys(T,Ks), pairs_keys(Ps,Ks), sorted(Ps,1).
isa(T,_) :- var(T), !, fail.
isa(t,0).
isa(t(_,_,B,L,R),D) :- isa(L,DL), isa(R,DR), X is DL-DR, bal(X,B), D is max(DL,DR)+1.
bal(0,-).
bal(1,<).
bal(-1,>).
