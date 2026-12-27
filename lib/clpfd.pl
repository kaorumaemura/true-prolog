/* CLP(FD): constraints over integers. written for true-prolog.
   variable has attribute clpfd = fd(Min,Max,Dom,Ps).
     Dom: sorted list of intervals L-H. ends may be -inf and inf (floats), so < and =< work as they are
     Ps: ps(G,B,O) propagators waked by instantiation, change of bounds, any change
   propagator is p(State,Constraint). State: 0 idle, 1 in queue, 2 dead */
:- module(clpfd, [op(760,yfx,#<==>),op(750,xfy,#==>),op(750,yfx,#<==),op(740,yfx,#\/),op(730,yfx,#\),op(720,yfx,#/\),op(710,fy,#\),
    op(700,xfx,#>),op(700,xfx,#<),op(700,xfx,#>=),op(700,xfx,#=<),op(700,xfx,#=),op(700,xfx,#\=),op(700,xfx,in),op(700,xfx,ins),op(700,xfx,in_set),op(450,xfx,..),
    (#>)/2,(#<)/2,(#>=)/2,(#=<)/2,(#=)/2,(#\=)/2,(#\)/1,(#<==>)/2,(#==>)/2,(#<==)/2,(#\/)/2,(#\)/2,(#/\)/2,
    (in)/2,(ins)/2,all_different/1,all_distinct/1,sum/3,scalar_product/4,tuples_in/2,labeling/2,label/1,indomain/1,lex_chain/1,chain/2,
    serialized/2,global_cardinality/2,global_cardinality/3,circuit/1,cumulative/1,cumulative/2,disjoint2/1,element/3,automaton/3,transpose/2,zcompare/3,
    fd_var/1,fd_inf/2,fd_sup/2,fd_size/2,fd_dom/2,fd_degree/2]).

% ---- domains
dom_all([L-H]) :- L is -inf, H is inf.
dom_and([],_,[]) :- !.
dom_and(_,[],[]) :- !.
dom_and([A-B|S],[C-D|T],R) :-
    ( B < C -> dom_and(S,[C-D|T],R)
    ; D < A -> dom_and([A-B|S],T,R)
    ; ( A < C -> L = C ; L = A ), ( B < D -> R = [L-B|R1], dom_and(S,[C-D|T],R1) ; R = [L-D|R1], dom_and([A-B|S],T,R1) ) ).
dom_or(A,B,D) :- append(A,B,C), predsort(ival_cmp,C,S), dom_join(S,D).
ival_cmp(O,A-B,C-D) :- ( A < C -> O = (<) ; A > C -> O = (>) ; B < D -> O = (<) ; B > D -> O = (>) ; O = (=) ).
dom_join([],[]).
dom_join([I],[I]) :- !.
dom_join([A-B,C-D|T],R) :- ( ( C =< B ; integer(B), integer(C), C =:= B+1 ) -> ( B < D -> H = D ; H = B ), dom_join([A-H|T],R) ; R = [A-B|R1], dom_join([C-D|T],R1) ).
dom_not(D,R) :- L is -inf, dom_not(D,L,R).
dom_not([],L,[L-H]) :- H is inf.
dom_not([A-B|T],L,R) :- ( float(A) -> R = R1 ; A1 is A-1, ( L > A1 -> R = R1 ; R = [L-A1|R1] ) ), ( float(B) -> R1 = [] ; B1 is B+1, dom_not(T,B1,R1) ).
dom_del([],_,[]).
dom_del([A-B|T],V,R) :-
    ( V > B -> R = [A-B|R1], dom_del(T,V,R1)
    ; V < A -> R = [A-B|T]
    ; V1 is V-1, V2 is V+1, ( V2 > B -> R0 = T ; R0 = [V2-B|T] ), ( V1 < A -> R = R0 ; R = [A-V1|R0] ) ).
dom_has([A-B|T],V) :- ( V > B -> dom_has(T,V) ; V >= A ).
dom_max([_-B],M) :- !, M = B.
dom_max([_|T],M) :- dom_max(T,M).
dom_size([],S,S).
dom_size([A-B|T],S0,S) :- S1 is '$add'(S0,'$add'('$sub'(B,A),1)), dom_size(T,S1,S).
dom_parse(D,_) :- var(D), !, throw(error(instantiation_error,_)).
dom_parse(N,[N-N]) :- integer(N), !.
dom_parse(L..H,D) :- !, bound(L,inf,A), bound(H,sup,B), ( A =< B -> D = [A-B] ; D = [] ).
dom_parse(A\/B,D) :- !, dom_parse(A,DA), dom_parse(B,DB), dom_or(DA,DB,D).
dom_parse(D,_) :- throw(error(type_error(clpfd_domain,D),_)).
bound(X,_,_) :- var(X), !, throw(error(instantiation_error,_)).
bound(X,_,X) :- integer(X), !.
bound(inf,inf,X) :- !, X is -inf.
bound(sup,sup,X) :- !, X is inf.
bound(X,_,_) :- throw(error(type_error(clpfd_domain,X),_)).
dom_term([],1..0).
dom_term([I|T],D) :- ival_term(I,D0), dom_term(T,D0,D).
dom_term([],D,D).
dom_term([I|T],D0,D) :- ival_term(I,D1), dom_term(T,D0\/D1,D).
ival_term(A-B,T) :- ( A =:= B -> T = A ; end_term(A,X), end_term(B,Y), T = X..Y ).
end_term(X,T) :- ( integer(X) -> T = X ; X < 0 -> T = inf ; T = sup ).

% ---- variables
get(X,L,H,D,Ps) :- ( integer(X) -> L = X, H = X, D = [X-X], Ps = ps([],[],[]) ; get_attr(X,clpfd,fd(L0,H0,D0,P0)) -> L = L0, H = H0, D = D0, Ps = P0
    ; var(X) -> L is -inf, H is inf, D = [L-H], Ps = ps([],[],[]) ; throw(error(type_error(integer,X),_)) ).
bounds(X,L,H) :- ( integer(X) -> L = X, H = X ; get_attr(X,clpfd,fd(L0,H0,_,_)) -> L = L0, H = H0 ; L is -inf, H is inf ).
set_dom(X,D,Ps,L0,H0) :-		% D is smaller than before
    D = [L-_|_], dom_max(D,H),
    ( L =:= H -> X = L
    ; put_attr(X,clpfd,fd(L,H,D,Ps)), Ps = ps(_,B,O),
      ( ( integer(L) -> integer(H) ; false ) -> ( L =:= L0, H =:= H0 -> true ; wake_all(B) ), wake_all(O)
      ; ( float(L) -> true ; integer(L0) ), ( float(H) -> true ; integer(H0) ) -> true	% still infinite: no waking, or X #> Y, Y #> X, X #> 0 does not end
      ; wake_all(B), wake_all(O) ) ).
in_dom(X,D1) :- ( integer(X) -> dom_has(D1,X) ; get(X,L,H,D,Ps), dom_and(D,D1,D2), ( D2 == D -> ( attvar(X), get_attr(X,clpfd,_) -> true ; put_attr(X,clpfd,fd(L,H,D,Ps)) ) ; set_dom(X,D2,Ps,L,H) ) ).
geq(X,A) :- ( integer(X) -> X >= A ; bounds(X,L,_), L >= A -> true ; get(X,L,H,D,Ps), H >= A, I is inf, dom_and(D,[A-I],D1), set_dom(X,D1,Ps,L,H) ).
leq(X,B) :- ( integer(X) -> X =< B ; bounds(X,_,H), H =< B -> true ; get(X,L,H,D,Ps), L =< B, I is -inf, dom_and(D,[I-B],D1), set_dom(X,D1,Ps,L,H) ).
neq(X,V) :- ( integer(X) -> X =\= V ; get(X,L,H,D,Ps), ( dom_has(D,V) -> dom_del(D,V,D1), set_dom(X,D1,Ps,L,H) ; true ) ).
attr_unify_hook(fd(_,_,D,Ps),Y) :-
    ( integer(Y) -> dom_has(D,Y), Ps = ps(G,B,O), wake_all(G), wake_all(B), wake_all(O), do_queue
    ; var(Y) -> ( get_attr(Y,clpfd,fd(_,_,D2,ps(G2,B2,O2))) -> Ps = ps(G,B,O), append(G,G2,G3), append(B,B2,B3), append(O,O2,O3), dom_and(D,D2,D3), D3 = [L-_|_], dom_max(D3,H), P3 = ps(G3,B3,O3),
	  ( L =:= H -> put_attr(Y,clpfd,fd(L,H,D3,P3)), Y = L ; put_attr(Y,clpfd,fd(L,H,D3,P3)), wake_all(G3), wake_all(B3), wake_all(O3), do_queue )
	; D = [L-_|_], dom_max(D,H), put_attr(Y,clpfd,fd(L,H,D,Ps)) )
    ; throw(error(type_error(integer,Y),_)) ).

% ---- queue: q(Fast,Slow,State)
queue(Q) :- '$gvar'(G), ( attvar(G), get_attr(G,'$clpfd_queue',Q0) -> Q = Q0 ; Q = q([],[],idle), b_setval('$clpfd_queue',Q) ).
wake_all([]) :- !.
wake_all(L) :- queue(Q), wake_all(L,Q).
wake_all([],_).
wake_all([P|T],Q) :- arg(1,P,S), ( S == 0 -> setarg(1,P,1), arg(2,P,C), ( slow(C) -> arg(2,Q,L), setarg(2,Q,[P|L]) ; arg(1,Q,L), setarg(1,Q,[P|L]) ) ; true ), wake_all(T,Q).
slow(distinct(_)).
slow(cumul(_,_)).
slow(circ(_,_)).
do_queue :- queue(Q), arg(3,Q,S), ( S == busy -> true ; setarg(3,Q,busy), run_queue(Q), setarg(3,Q,idle) ).
run_queue(Q) :- arg(1,Q,F), ( F == [] -> arg(2,Q,S), ( S = [P|T] -> setarg(2,Q,T), run_prop(P), run_queue(Q) ; true ) ; setarg(1,Q,[]), reverse(F,F1), run_props(F1), run_queue(Q) ).
run_props([]).
run_props([P|T]) :- run_prop(P), run_props(T).
run_prop(P) :- arg(1,P,S), ( S == 2 -> true ; setarg(1,P,0), arg(2,P,C), prop(C,P) ).
kill(P) :- setarg(1,P,2).
attach([],_,_).
attach([X|T],K,P) :- ( integer(X) -> true ; get(X,L,H,D,ps(G,B,O)), ( K == g -> Ps = ps([P|G],B,O) ; K == b -> Ps = ps(G,[P|B],O) ; Ps = ps(G,B,[P|O]) ), put_attr(X,clpfd,fd(L,H,D,Ps)) ), attach(T,K,P).
post(C,Vs,K) :- P = p(0,C), term_variables(Vs,Ws), attach(Ws,K,P), wake_all([P]), do_queue.

% ---- propagators
prop(lin(Op,Ts,C),P) :- lin_red(Ts,C,Ts1,C1,F), ( F == y -> setarg(2,P,lin(Op,Ts1,C1)) ; true ), lin_prop(Op,Ts1,C1,P).
prop(ne(X,Y,C),P) :- ( integer(X) -> kill(P), V is X-C, neq(Y,V) ; integer(Y) -> kill(P), V is Y+C, neq(X,V) ; X == Y -> C =\= 0, kill(P) ; true ).	% X =\= Y+C
prop(absne(X,Y,C),P) :- ( integer(X) -> kill(P), A is X+C, B is X-C, neq(Y,A), neq(Y,B) ; integer(Y) -> kill(P), A is Y+C, B is Y-C, neq(X,A), neq(X,B) ; X == Y -> C =\= 0, kill(P) ; true ).
prop(alldiff(L),P) :- alldiff_ints(L,[],Is,Vs), ( Is == [] -> true ; sort(Is,S), length(Is,N), length(S,N), ( Vs = [_,_|_] -> setarg(2,P,alldiff(Vs)) ; kill(P) ), remove_ints(Vs,Is) ).
prop(distinct(L),_) :- doms(L,Ds), ( finite(Ds) -> '$alldistinct'(Ds,Rs), remove_vals(L,Rs) ; true ).
prop(times(X,Y,Z),P) :- times(X,Y,Z,P).
prop(square(X,Z),P) :- ( integer(X) -> kill(P), Z is X*X ; bounds(X,L,H), geq(Z,0), ( L >= 0 -> sq(L,A) ; H =< 0 -> sq(H,A) ; A = 0 ), geq(Z,A), sq(L,LL), sq(H,HH), B is max(LL,HH), leq(Z,B),
    bounds(Z,ZL,ZH), ( integer(ZH) -> nth_integer_root_and_remainder(2,ZH,R,_), leq(X,R), R1 is -R, geq(X,R1) ; true ),
    ( integer(ZL), ZL > 0 -> Z1 is ZL-1, nth_integer_root_and_remainder(2,Z1,Q,_), M is -inf, N is inf, Q1 is -Q-1, Q2 is Q+1, in_dom(X,[M-Q1,Q2-N]) ; true ), ( integer(Z), integer(X) -> Z =:= X*X ; true ) ).
prop(abs(X,Z),P) :- ( integer(X) -> kill(P), Z is abs(X) ; get(X,_,_,D,_), dom_neg(D,D1), dom_or(D,D1,D2), I is inf, in_dom(Z,[0-I]), in_dom(Z,D2), get(Z,_,_,E,_), dom_neg(E,E1), dom_or(E,E1,E2), in_dom(X,E2) ).
prop(op(F,X,Y,Z),P) :- op_prop(F,X,Y,Z,P).
prop(minmax(max,X,Y,Z),_) :- bounds(X,A,B), bounds(Y,C,D), L is max(A,C), H is max(B,D), geq(Z,L), leq(Z,H), bounds(Z,_,Q), leq(X,Q), leq(Y,Q), bounds(Z,R,_), bounds(X,_,B1), bounds(Y,_,D1), ( D1 < R -> eq(X,Z) ; B1 < R -> eq(Y,Z) ; true ).
prop(minmax(min,X,Y,Z),_) :- bounds(X,A,B), bounds(Y,C,D), L is min(A,C), H is min(B,D), geq(Z,L), leq(Z,H), bounds(Z,Q,_), geq(X,Q), geq(Y,Q), bounds(Z,_,R), bounds(X,A1,_), bounds(Y,C1,_), ( C1 > R -> eq(X,Z) ; A1 > R -> eq(Y,Z) ; true ).
prop(table(Vs,Ts),P) :- live_tuples(Ts,Vs,Ts1), Ts1 = [_|_], columns(Vs,Ts1), ( ground(Vs) -> kill(P) ; setarg(2,P,table(Vs,Ts1)) ).
prop(reif(B,Op,Ts,C),P) :- ( integer(B) -> kill(P), ( B =:= 1 -> post_lin(Op,Ts,C) ; not_lin(Op,Ts,C) ) ; lin_red(Ts,C,T1,C1,_), lin_known(Op,T1,C1,V) -> kill(P), B = V ; true ).
prop(reif_in(B,X,D),P) :- ( integer(B) -> kill(P), ( B =:= 1 -> in_dom(X,D) ; dom_not(D,D1), in_dom(X,D1) ) ; get(X,_,_,DX,_), dom_and(DX,D,I), ( I == [] -> kill(P), B = 0 ; I == DX -> kill(P), B = 1 ; true ) ).
prop(defined(B,G),P) :- ( B == 1 -> kill(P), call(G) ; B == 0 -> kill(P) ; true ).
prop(circ(Vs,N),_) :- circ_check(1,N,Vs).
prop(cumul(Ts,Limit),_) :- cumul(Ts,Limit).
prop(goal(Vs,G),P) :- ( ground(Vs) -> kill(P), call(G) ; true ).
eq(X,Y) :- ( X == Y -> true ; X = Y ).
sq(X,Y) :- Y is '$mul'(X,X).
dom_neg(D,R) :- dom_neg(D,[],R).
dom_neg([],R,R).
dom_neg([A-B|T],R0,R) :- C is -B, D is -A, dom_neg(T,[C-D|R0],R).

% linear: sum of A*X (list of A*X) and constant C
lin_red([],C,[],C,_).
lin_red([A*X|T],C0,R,C,F) :- ( integer(X) -> F = y, C1 is C0-A*X, lin_red(T,C1,R,C,F) ; R = [A*X|R1], lin_red(T,C0,R1,C,F) ).
lin_prop(Op,[],C,P) :- !, kill(P), lin_ok(Op,C).
lin_prop(=,Ts,C,P) :- !, ( Ts = [A*X] -> kill(P), C mod A =:= 0, V is C//A, X = V
    ; Ts = [A*X,B*Y], X == Y -> kill(P), K is A+B, post_lin(=,[K*X],C)
    ; lin_sum(Ts,0,Mn,0,In,0,Mx,0,Ix), lin_eq(Ts,Mn,In,Mx,Ix,C), ( Ts = [A*X,B*Y], abs(A) =:= 1, abs(B) =:= 1 -> lin_eq2(A,X,B,Y,C) ; true ) ).
lin_prop(=<,Ts,C,P) :- !, ( Ts = [A*X] -> kill(P), ( A > 0 -> V is C div A, leq(X,V) ; V is -(C div (-A)), geq(X,V) )
    ; lin_sum(Ts,0,Mn,0,In,0,Mx,0,Ix), ( Ix =:= 0, Mx =< C -> kill(P) ; lin_le(Ts,Mn,In,C) ) ).
lin_prop(\=,Ts,C,P) :- ( Ts = [A*X] -> kill(P), ( C mod A =:= 0 -> V is C//A, neq(X,V) ; true ) ; Ts = [A*X,B*Y], X == Y -> kill(P), K is A+B, post_lin(\=,[K*X],C) ; true ).
lin_ok(=,0).
lin_ok(=<,C) :- C >= 0.
lin_ok(\=,C) :- C =\= 0.
lin_sum([],Mn,Mn,In,In,Mx,Mx,Ix,Ix).
lin_sum([A*X|T],Mn0,Mn,In0,In,Mx0,Mx,Ix0,Ix) :- bounds(X,L,H), ( A > 0 -> P = L, Q = H ; P = H, Q = L ),
    ( integer(P) -> Mn1 is Mn0+A*P, In1 = In0 ; Mn1 = Mn0, In1 is In0+1 ), ( integer(Q) -> Mx1 is Mx0+A*Q, Ix1 = Ix0 ; Mx1 = Mx0, Ix1 is Ix0+1 ), lin_sum(T,Mn1,Mn,In1,In,Mx1,Mx,Ix1,Ix).
lin_le([],_,_,_).
lin_le([A*X|T],Mn,In,C) :- bounds(X,L,H), ( A > 0 -> P = L ; P = H ),
    ( integer(P) -> ( In =:= 0 -> R is C-Mn+A*P, lin_up(A,X,R) ; true ) ; In =:= 1 -> R is C-Mn, lin_up(A,X,R) ; true ), lin_le(T,Mn,In,C).
lin_up(A,X,R) :- ( A > 0 -> V is R div A, leq(X,V) ; V is -(R div (-A)), geq(X,V) ).		% A*X =< R
lin_down(A,X,R) :- ( A > 0 -> V is -((-R) div A), geq(X,V) ; V is (-R) div (-A), leq(X,V) ).	% A*X >= R
lin_eq([],_,_,_,_,_).
lin_eq([A*X|T],Mn,In,Mx,Ix,C) :- bounds(X,L,H), ( A > 0 -> P = L, Q = H ; P = H, Q = L ),
    ( integer(P) -> ( In =:= 0 -> R is C-Mn+A*P, lin_up(A,X,R) ; true ) ; In =:= 1 -> R is C-Mn, lin_up(A,X,R) ; true ),
    ( integer(Q) -> ( Ix =:= 0 -> S is C-Mx+A*Q, lin_down(A,X,S) ; true ) ; Ix =:= 1 -> S is C-Mx, lin_down(A,X,S) ; true ), lin_eq(T,Mn,In,Mx,Ix,C).
lin_eq2(A,X,B,Y,C) :- ( integer(X) -> V is (C-A*X)*B, eqv(Y,V) ; integer(Y) -> V is (C-B*Y)*A, eqv(X,V)
    ; S is -A*B, K is C*A, get(Y,_,_,DY,_), dom_map(S,K,DY,D1), in_dom(X,D1), ( integer(X) -> V is (C-A*X)*B, eqv(Y,V) ; K2 is C*B, get(X,_,_,DX,_), dom_map(S,K2,DX,D2), in_dom(Y,D2) ) ).
eqv(X,V) :- ( integer(X) -> X =:= V ; X = V ).
dom_map(1,K,D,R) :- !, dom_shift(D,K,R).
dom_map(-1,K,D,R) :- dom_neg(D,D1), dom_shift(D1,K,R).
dom_shift([],_,[]).
dom_shift([A-B|T],K,[C-D|R]) :- ( integer(A) -> C is A+K ; C = A ), ( integer(B) -> D is B+K ; D = B ), dom_shift(T,K,R).
lin_known(Op,[],C,V) :- !, ( lin_ok(Op,C) -> V = 1 ; V = 0 ).
lin_known(Op,Ts,C,V) :- lin_sum(Ts,0,Mn,0,In,0,Mx,0,Ix), lin_known(Op,Ts,Mn,In,Mx,Ix,C,V).
lin_known(=<,_,Mn,In,Mx,Ix,C,V) :- ( Ix =:= 0, Mx =< C -> V = 1 ; In =:= 0, Mn > C -> V = 0 ).
lin_known(=,Ts,Mn,In,Mx,Ix,C,0) :- ( In =:= 0, Mn > C -> true ; Ix =:= 0, Mx < C -> true ; Ts = [A*X] -> ( C mod A =\= 0 -> true ; W is C//A, get(X,_,_,D,_), \+ dom_has(D,W) )
    ; Ts = [A*X,B*Y], abs(A) =:= 1, abs(B) =:= 1 -> S is -A*B, K is C*A, get(Y,_,_,DY,_), dom_map(S,K,DY,D1), get(X,_,_,DX,_), dom_and(D1,DX,[]) ).
not_lin(=<,Ts,C) :- neg_terms(Ts,Ns), C1 is -C-1, post_lin(=<,Ns,C1).
not_lin(=,Ts,C) :- post_lin(\=,Ts,C).
neg_terms([],[]).
neg_terms([A*X|T],[B*X|R]) :- B is -A, neg_terms(T,R).
post_lin(Op,Ts0,C0) :- lin_red(Ts0,C0,Ts1,C1,_), merge_terms(Ts1,Ts2), ( Ts2 == [] -> lin_ok(Op,C1) ; norm_gcd(Op,Ts2,C1,Ts,C), post_lin1(Op,Ts,C) ).
post_lin1(\=,[1*X],C) :- !, neq(X,C), do_queue.
post_lin1(\=,[1*X,-1*Y],C) :- !, post(ne(X,Y,C),[X,Y],g).
post_lin1(\=,[-1*X,1*Y],C) :- !, post(ne(Y,X,C),[X,Y],g).
post_lin1(\=,Ts,C) :- !, post(lin(\=,Ts,C),Ts,g).
post_lin1(=,[1*X,-1*Y],0) :- !, eq(X,Y), do_queue.
post_lin1(=,[-1*X,1*Y],0) :- !, eq(X,Y), do_queue.
post_lin1(=,[A*X,B*Y],C) :- abs(A) =:= 1, abs(B) =:= 1, !, post(lin(=,[A*X,B*Y],C),X-Y,o).
post_lin1(Op,Ts,C) :- post(lin(Op,Ts,C),Ts,b).
norm_gcd(Op,Ts,C,Ts1,C1) :- Ts = [A*_|R], G0 is abs(A), gcds(R,G0,G), ( G =:= 1 -> Ts1 = Ts, C1 = C ; Op == (=<) -> C1 is C div G, div_terms(Ts,G,Ts1) ; C mod G =:= 0 -> C1 is C//G, div_terms(Ts,G,Ts1) ; Ts1 = Ts, C1 = C ).
gcds([],G,G).
gcds([A*_|T],G0,G) :- ( G0 =:= 1 -> G = 1 ; G1 is gcd(A,G0), gcds(T,G1,G) ).
div_terms([],_,[]).
div_terms([A*X|T],G,[B*X|R]) :- B is A//G, div_terms(T,G,R).
merge_terms(Ts,R) :- ( Ts = [_,_|_] -> key_terms(Ts,1,Ks), keysort(Ks,S), merge_keys(S,M), keysort(M,M1), unkey(M1,R) ; Ts = [A*_], A =:= 0 -> R = [] ; R = Ts ).
key_terms([],_,[]).
key_terms([A*X|T],N,[X-(N-A)|R]) :- N1 is N+1, key_terms(T,N1,R).
merge_keys([],[]).
merge_keys([X-(N-A)|T],R) :- merge_same(T,X,A,B,T1), ( B =:= 0 -> R = R1 ; R = [N-(B*X)|R1] ), merge_keys(T1,R1).
merge_same([Y-(_-A)|T],X,A0,B,R) :- Y == X, !, A1 is A0+A, merge_same(T,X,A1,B,R).
merge_same(T,_,A,A,T).
unkey([],[]).
unkey([_-T|R],[T|S]) :- unkey(R,S).

% products, division, power
times(X,Y,Z,P) :- ( integer(X) -> kill(P), post_lin(=,[X*Y,-1*Z],0) ; integer(Y) -> kill(P), post_lin(=,[Y*X,-1*Z],0)
    ; X == Y -> kill(P), post(square(X,Z),[X,Z],b)
    ; bounds(X,A,B), bounds(Y,C,D), mul(A,C,P1), mul(A,D,P2), mul(B,C,P3), mul(B,D,P4), L is min(min(P1,P2),min(P3,P4)), H is max(max(P1,P2),max(P3,P4)), geq(Z,L), leq(Z,H),
      bounds(Z,E,F), quot(E,F,C,D,X), bounds(X,A1,B1), quot(E,F,A1,B1,Y) ).
mul(A,B,C) :- C is '$mul'(A,B).
% X*Y = Z, Z in E..F, Y in C..D: narrow X
quot(E,F,C,D,X) :- ( integer(X) -> true ; E > 0 -> nonzero_quot(E,F,C,D,X) ; F < 0 -> E1 is -F, F1 is -E, C1 is -D, D1 is -C, nonzero_quot(E1,F1,C1,D1,X)
    ; ( C > 0 ; D < 0 ) -> ratio_min(E,F,C,D,L,H), geq(X,L), leq(X,H) ; true ).
nonzero_quot(E,F,C,D,X) :- neq(X,0), ( C >= 0 -> C1 is max(C,1), C1 =< D, ratio_min(E,F,C1,D,L,H), geq(X,L), leq(X,H) ; D =< 0 -> D1 is min(D,-1), C =< D1, ratio_min(E,F,C,D1,L,H), geq(X,L), leq(X,H) ; M is -F, geq(X,M), leq(X,F) ).
ratio_min(E,F,C,D,L,H) :- fdiv(E,C,A1), fdiv(E,D,A2), fdiv(F,C,A3), fdiv(F,D,A4), H is max(max(A1,A2),max(A3,A4)), cdiv(E,C,B1), cdiv(E,D,B2), cdiv(F,C,B3), cdiv(F,D,B4), L is min(min(B1,B2),min(B3,B4)).
fdiv(A,B,Q) :- ( integer(A) -> ( integer(B) -> Q is A div B ; A =:= 0 -> Q = 0 ; sign(A) =\= sign(B) -> Q = -1 ; Q = 0 ) ; integer(B) -> Q is '$mul'(A,sign(B)) ; sign(A) =\= sign(B) -> Q is -inf ; Q is inf ).
cdiv(A,B,Q) :- ( integer(A) -> ( integer(B) -> Q is -((-A) div B) ; A =:= 0 -> Q = 0 ; sign(A) =\= sign(B) -> Q = 0 ; Q = 1 ) ; integer(B) -> Q is '$mul'(A,sign(B)) ; sign(A) =\= sign(B) -> Q is -inf ; Q is inf ).
op_prop(F,X,Y,Z,P) :- ( integer(X), integer(Y) -> kill(P), op_eval(F,X,Y,V), eqv(Z,V) ; op_bounds(F,X,Y,Z), ( integer(Y), \+ integer(X) -> op_filter(F,X,Y,Z) ; integer(X), \+ integer(Y) -> op_filter2(F,X,Y,Z) ; true ) ).
op_eval(//,X,Y,Z) :- Y =\= 0, Z is X//Y.
op_eval(div,X,Y,Z) :- Y =\= 0, Z is X div Y.
op_eval(mod,X,Y,Z) :- Y =\= 0, Z is X mod Y.
op_eval(rem,X,Y,Z) :- Y =\= 0, Z is X rem Y.
op_eval(^,X,Y,Z) :- ( Y >= 0 -> Z is X^Y ; X =:= 1 -> Z = 1 ; X =:= -1, Z is 1-2*(Y mod 2) ).
op_bounds(div,X,Y,Z) :- integer(Y), !, bounds(X,A,B), ( Y > 0 -> P = A, Q = B ; P = B, Q = A ), fdiv(P,Y,L), fdiv(Q,Y,H), geq(Z,L), leq(Z,H),
    bounds(Z,C,D), ( Y > 0 -> mul(C,Y,X1), mul(D,Y,X0), X2 is '$add'(X0,Y-1) ; mul(D,Y,X0), X1 is '$add'(X0,Y+1), mul(C,Y,X2) ), geq(X,X1), leq(X,X2).
op_bounds(//,X,Y,Z) :- integer(Y), !, bounds(X,A,B), ( Y > 0 -> P = A, Q = B ; P = B, Q = A ), tdiv(P,Y,L), tdiv(Q,Y,H), geq(Z,L), leq(Z,H),
    bounds(Z,C,D), W is abs(Y)-1, ( Y > 0 -> C1 = C, D1 = D ; C1 is -D, D1 is -C ), Y1 is abs(Y), mul(C1,Y1,X1), mul(D1,Y1,X2), ( C1 =< 0 -> L1 is '$sub'(X1,W) ; L1 = X1 ), ( D1 >= 0 -> H1 is '$add'(X2,W) ; H1 = X2 ), geq(X,L1), leq(X,H1).
op_bounds(F,X,Y,Z) :- ( F = (//) ; F = (div) ), !, bounds(X,A,B), bounds(Y,C,D), M is max(abs(A),abs(B)), N is -M, geq(Z,N), leq(Z,M), ( A >= 0, C > 0 -> geq(Z,0), fdiv(B,C,H), leq(Z,H), fdiv(A,D,L), geq(Z,L) ; true ).
op_bounds(mod,X,Y,Z) :- !, bounds(Y,C,D), ( C > 0 -> H is '$sub'(D,1), geq(Z,0), leq(Z,H), bounds(X,A,B), ( A >= 0 -> leq(Z,B) ; true ) ; D < 0 -> L is '$add'(C,1), geq(Z,L), leq(Z,0) ; M is '$sub'(max(abs(C),abs(D)),1), N is -M, geq(Z,N), leq(Z,M) ).
op_bounds(rem,X,Y,Z) :- !, bounds(Y,C,D), M is '$sub'(max(abs(C),abs(D)),1), N is -M, geq(Z,N), leq(Z,M), bounds(X,A,B), ( A >= 0 -> geq(Z,0), leq(Z,B) ; true ), ( B =< 0 -> leq(Z,0), geq(Z,A) ; true ).
op_bounds(^,X,Y,Z) :- bounds(X,A,B), bounds(Y,C,D),
    ( A >= 0, C >= 0 -> pw(A,C,P1), pw(A,D,P2), pw(B,D,P3), ( A =:= 0 -> L = 0 ; L is min(P1,P2) ), H is max(P3,1), geq(Z,L), leq(Z,H) ; integer(Y), Y > 0, Y mod 2 =:= 0 -> geq(Z,0), M is max(abs(A),abs(B)), pw(M,Y,H), leq(Z,H) ; true ),
    ( integer(Y), Y > 0, bounds(Z,_,ZH), integer(ZH) -> ( ZH >= 0 -> nth_integer_root_and_remainder(Y,ZH,R,_), leq(X,R) ; true ), ( Y mod 2 =:= 0 -> ZH >= 0, nth_integer_root_and_remainder(Y,ZH,R2,_), R1 is -R2, geq(X,R1) ; true ) ; true ),
    ( integer(X), X > 1, C >= 0, bounds(Z,_,ZM), integer(ZM) -> ZM >= 1, E is msb(ZM), leq(Y,E) ; true ).
pw(A,B,C) :- ( B =:= 0 -> C = 1 ; A =:= 0 -> C = 0 ; A =:= 1 -> C = 1 ; integer(A), integer(B), B*msb(max(abs(A),1)) < 100000 -> C is A^B ; C is inf ).
tdiv(A,B,Q) :- ( integer(A) -> Q is A//B ; Q is '$mul'(A,sign(B)) ).
op_filter(F,X,Y,Z) :- ( integer(X) -> op_eval(F,X,Y,V), eqv(Z,V) ; get(X,_,_,D,_), dom_size(D,0,N), N =< 1000 -> get(Z,_,_,DZ,_), dom_list(D,L), op_try(L,F,Y,DZ,Vs,Zs), Vs = [_|_], list_dom(Vs,D1), in_dom(X,D1), sort(Zs,Z1), list_dom(Z1,D2), in_dom(Z,D2) ; true ).
op_try([],_,_,_,[],[]).
op_try([X|T],F,Y,DZ,R,S) :- ( op_eval(F,X,Y,V), dom_has(DZ,V) -> R = [X|R1], S = [V|S1] ; R = R1, S = S1 ), op_try(T,F,Y,DZ,R1,S1).
op_filter2(F,X,Y,Z) :- ( integer(Y) -> op_eval(F,X,Y,V), eqv(Z,V) ; get(Y,_,_,D,_), dom_size(D,0,N), N =< 1000 -> get(Z,_,_,DZ,_), dom_list(D,L), op_try2(L,F,X,DZ,Vs,Zs), Vs = [_|_], list_dom(Vs,D1), in_dom(Y,D1), sort(Zs,Z1), list_dom(Z1,D2), in_dom(Z,D2) ; true ).
op_try2([],_,_,_,[],[]).
op_try2([Y|T],F,X,DZ,R,S) :- ( op_eval(F,X,Y,V), dom_has(DZ,V) -> R = [Y|R1], S = [V|S1] ; R = R1, S = S1 ), op_try2(T,F,X,DZ,R1,S1).
dom_list([],[]).
dom_list([A-B|T],L) :- from_to(A,B,L,L1), dom_list(T,L1).
from_to(A,B,L,E) :- ( A > B -> L = E ; L = [A|L1], A1 is A+1, from_to(A1,B,L1,E) ).
list_dom([],[]).			% sorted integers
list_dom([X|T],[X-H|R]) :- run_end(T,X,H,T1), list_dom(T1,R).
run_end([Y|T],X,H,R) :- Y =:= X+1, !, run_end(T,Y,H,R).
run_end(T,X,X,T).

% all different
alldiff_ints([],Is,Is,[]).
alldiff_ints([X|T],I0,Is,Vs) :- ( integer(X) -> alldiff_ints(T,[X|I0],Is,Vs) ; Vs = [X|V1], alldiff_ints(T,I0,Is,V1) ).
remove_ints([],_).
remove_ints([X|T],Is) :- remove_from(Is,X), remove_ints(T,Is).
remove_from([],_).
remove_from([I|T],X) :- neq(X,I), remove_from(T,X).
doms([],[]).
doms([X|T],[D|R]) :- get(X,_,_,D,_), doms(T,R).
finite([]).
finite([D|T]) :- D = [L-_|_], integer(L), dom_max(D,H), integer(H), finite(T).
remove_vals([],[]).
remove_vals([X|T],[R|Rs]) :- ( R == [] -> true ; remove_from(R,X) ), remove_vals(T,Rs).

% tables
live_tuples([],_,[]).
live_tuples([T|Ts],Vs,R) :- ( fits(T,Vs) -> R = [T|R1] ; R = R1 ), live_tuples(Ts,Vs,R1).
fits([],[]).
fits([A|T],[X|Xs]) :- ( integer(X) -> X =:= A ; get(X,_,_,D,_), dom_has(D,A) ), fits(T,Xs).
columns([],_).
columns([X|Xs],Ts) :- heads(Ts,Hs,Rs), sort(Hs,S), list_dom(S,D), in_dom(X,D), columns(Xs,Rs).
heads([],[],[]).
heads([[A|T]|Ts],[A|As],[T|Rs]) :- heads(Ts,As,Rs).

% ---- expressions -> linear form. '$x'(V): V is made by us
lin(E,K,T0,T,C0,C) :- lin_(E,K,T0,T,C0,C).
lin_(E,K,T0,T,C,C) :- var(E), !, T = [K*E|T0].
lin_(E,K,T,T,C0,C) :- integer(E), !, C is C0+K*E.
lin_(?(E),K,T0,T,C0,C) :- !, lin_(E,K,T0,T,C0,C).
lin_(#(E),K,T0,T,C0,C) :- !, lin_(E,K,T0,T,C0,C).
lin_(A+B,K,T0,T,C0,C) :- !, lin_(A,K,T0,T1,C0,C1), lin_(B,K,T1,T,C1,C).
lin_(A-B,K,T0,T,C0,C) :- !, lin_(A,K,T0,T1,C0,C1), K1 is -K, lin_(B,K1,T1,T,C1,C).
lin_(-A,K,T0,T,C0,C) :- !, K1 is -K, lin_(A,K1,T0,T,C0,C).
lin_(A*B,K,T0,T,C0,C) :- !, lin_(A,1,[],TA,0,CA), lin_(B,1,[],TB,0,CB),
    ( TA == [] -> K1 is K*CA, scale(TB,K1,T0,T), C is C0+K1*CB ; TB == [] -> K1 is K*CB, scale(TA,K1,T0,T), C is C0+K1*CA
    ; to_var(TA,CA,X), to_var(TB,CB,Y), fresh(Z), ( X == Y -> post(square(X,Z),[X,Z],b) ; post(times(X,Y,Z),[X,Y,Z],b) ), T = [K*Z|T0], C = C0 ).
lin_(E,K,T0,[K*Z|T0],C,C) :- fun_expr(E,G,X,Y,Z), !, expr_var(X), expr_var(Y), arg(1,E,A), as_var(A,X), ( functor(E,_,2) -> arg(2,E,B), as_var(B,Y) ; true ), fresh(Z), post_fun(G).
lin_(E,_,_,_,_,_) :- throw(error(type_error(evaluable,E),_)).
expr_var(_).
fun_expr(max(_,_),minmax(max,X,Y,Z),X,Y,Z).
fun_expr(min(_,_),minmax(min,X,Y,Z),X,Y,Z).
fun_expr(abs(_),abs(X,Z),X,_,Z).
fun_expr(msb(_),goal([X],Z is msb(X)),X,_,Z).
fun_expr(_//_,op(//,X,Y,Z),X,Y,Z).
fun_expr(_/_,div(X,Y,Z),X,Y,Z).
fun_expr(_ div _,op(div,X,Y,Z),X,Y,Z).
fun_expr(_ mod _,op(mod,X,Y,Z),X,Y,Z).
fun_expr(_ rem _,op(rem,X,Y,Z),X,Y,Z).
fun_expr(_^_,op(^,X,Y,Z),X,Y,Z).
post_fun(div(X,Y,Z)) :- !, neq0(Y), post(times(Z,Y,X),[X,Y,Z],b).
post_fun(op(F,X,Y,Z)) :- !, ( F == (^) -> true ; neq0(Y) ), post(op(F,X,Y,Z),[X,Y,Z],o).
post_fun(G) :- term_variables(G,Vs), post(G,Vs,o).
neq0(Y) :- neq(Y,0), do_queue.
fresh(_).
scale([],_,T,T).
scale([A*X|R],K,T0,[B*X|T]) :- B is A*K, scale(R,K,T0,T).
as_var(E,X) :- lin_(E,1,[],T,0,C), to_var(T,C,X).
to_var(T0,C,X) :- merge_terms(T0,T), ( T == [] -> X = C ; T = [1*Y], C =:= 0 -> X = Y ; C1 is -C, post_lin(=,[-1*X|T],C1) ).
rel(X,Op,Y) :- lin(X,1,[],T0,0,C0), lin(Y,-1,T0,T,C0,C), C1 is -C, post_lin(Op,T,C1).

% ---- constraints
X #= Y :- ( integer(X), ground(Y), int_expr(Y) -> V is Y, X =:= V ; var(X), ground(Y), int_expr(Y) -> X is Y ; abs_diff(X,Y) -> true ; rel(X,=,Y) ).
abs_diff(_,_) :- fail.
int_expr(E) :- integer(E), !.
int_expr(A+B) :- int_expr(A), int_expr(B).
int_expr(A-B) :- int_expr(A), int_expr(B).
int_expr(A*B) :- int_expr(A), int_expr(B).
int_expr(-A) :- int_expr(A).
X #\= Y :- ( integer(X), integer(Y) -> X =\= Y ; absne(X,Y) -> true ; absne(Y,X) -> true ; rel(X,\=,Y) ).
absne(E,C) :- integer(C), nonvar(E), E = abs(D), nonvar(D), D = A-B, var(A), var(B), post(absne(A,B,C),[A,B],g).
X #=< Y :- ( integer(X), integer(Y) -> X =< Y ; rel(X,=<,Y) ).
X #>= Y :- Y #=< X.
X #< Y :- X+1 #=< Y.
X #> Y :- Y+1 #=< X.
X in D :- dom_parse(D,D1), D1 = [_|_], fd_check(X), in_dom(X,D1), do_queue.
fd_check(X) :- ( var(X) -> true ; integer(X) -> true ; throw(error(type_error(integer,X),_)) ).
Xs ins D :- must_be(list,Xs), dom_parse(D,D1), ins_(Xs,D1), do_queue.
ins_([],_).
ins_([X|T],D) :- D = [_|_], fd_check(X), in_dom(X,D), ins_(T,D).
fd_list(L) :- must_be(list,L), fd_checks(L).
fd_checks([]).
fd_checks([X|T]) :- fd_check(X), fd_checks(T).
all_different(L) :- fd_list(L), post(alldiff(L),L,g).
all_distinct(L) :- fd_list(L), post(alldiff(L),L,g), post(distinct(L),L,o).
sum(Vs,Op,E) :- fd_list(Vs), ones(Vs,Ts), op_lin(Op,Ts,E).
ones([],[]).
ones([X|T],[1*X|R]) :- ones(T,R).
scalar_product(Cs,Vs,Op,E) :- must_be(list,Cs), fd_list(Vs), products(Cs,Vs,Ts), op_lin(Op,Ts,E).
products([],[],[]).
products([C|Cs],[V|Vs],[C*V|T]) :- must_be(integer,C), products(Cs,Vs,T).
op_lin(Op,_,_) :- var(Op), !, throw(error(instantiation_error,_)).
op_lin(#=,Ts,E) :- !, lin(E,-1,Ts,T,0,C), C1 is -C, post_lin(=,T,C1).
op_lin(#\=,Ts,E) :- !, lin(E,-1,Ts,T,0,C), C1 is -C, post_lin(\=,T,C1).
op_lin(#=<,Ts,E) :- !, lin(E,-1,Ts,T,0,C), C1 is -C, post_lin(=<,T,C1).
op_lin(#<,Ts,E) :- !, op_lin(#=<,Ts,E-1).
op_lin(#>=,Ts,E) :- !, lin(E,-1,Ts,T,0,C), neg_terms(T,N), post_lin(=<,N,C).
op_lin(#>,Ts,E) :- !, op_lin(#>=,Ts,E+1).
op_lin(Op,_,_) :- throw(error(domain_error(scalar_product_relation,Op),_)).
tuples_in(Tss,Rel) :- must_be(list,Tss), must_be(list,Rel), tuples_(Tss,Rel).
tuples_([],_).
tuples_([T|Ts],Rel) :- fd_list(T), post(table(T,Rel),T,o), tuples_(Ts,Rel).
element(I,L,V) :- fd_list(L), length(L,N), I in 1..N, ( ground(L) -> index(L,1,Ps), post(table([I,V],Ps),[I,V],o) ; elem(L,1,I,V) ).
index([],_,[]).
index([X|T],N,[[N,X]|R]) :- N1 is N+1, index(T,N1,R).
elem([],_,_,_).
elem([X|T],N,I,V) :- I #= N #==> V #= X, N1 is N+1, elem(T,N1,I,V).
global_cardinality(Vs,Ps) :- global_cardinality(Vs,Ps,[]).
global_cardinality(Vs,Ps,_) :- fd_list(Vs), must_be(list,Ps), pairs_keys_values(Ps,Ks,Cs), sort(Ks,S), list_dom(S,D), ins_(Vs,D), do_queue, length(Vs,N), Cs ins 0..N, gcc(Ps,Vs), sum(Cs,#=,N).
gcc([],_).
gcc([K-C|T],Vs) :- counts(Vs,K,Bs), sum(Bs,#=,C), gcc(T,Vs).
counts([],_,[]).
counts([V|T],K,[B|R]) :- B #<==> V #= K, counts(T,K,R).
circuit(Vs) :- fd_list(Vs), length(Vs,N), Vs ins 1..N, all_distinct(Vs), ( N > 1 -> no_self(Vs,1) ; true ), T =.. [c|Vs], post(circ(T,N),Vs,g).
no_self([],_).
no_self([V|T],I) :- V #\= I, I1 is I+1, no_self(T,I1).
circ_check(I,N,T) :- ( I > N -> true ; arg(I,T,V), ( integer(V) -> walk(V,I,T,1,N) ; true ), I1 is I+1, circ_check(I1,N,T) ).	% no cycle shorter than N
walk(V,S,T,K,N) :- ( V =:= S -> K =:= N ; K >= N -> true ; arg(V,T,W), ( integer(W) -> K1 is K+1, walk(W,S,T,K1,N) ; K1 is K+1, ( K1 < N -> neq(W,S) ; true ) ) ).
cumulative(Ts) :- cumulative(Ts,[limit(1)]).
cumulative(Ts,Os) :- must_be(list,Ts), ( memberchk(limit(L),Os) -> true ; L = 1 ), tasks(Ts), term_variables(Ts-L,Vs), post(cumul(Ts,L),Vs,b).
tasks([]).
tasks([task(S,D,E,C,_)|T]) :- D #>= 0, C #>= 0, S+D #= E, tasks(T).
cumul(Ts,L) :- bounds(L,_,M), parts(Ts,Ps), points(Ps,Qs), sort(Qs,Q1), cumul_points(Q1,Ps,M), cumul_tasks(Ts,Ps,Q1,Ps,M).
parts([],[]).				% compulsory part A..B-1 of each task
parts([task(S,D,E,C,_)|T],[part(A,B,C1)|R]) :- bounds(S,_,A0), bounds(E,B0,_), bounds(C,C1,_), bounds(D,D1,_), ( integer(A0), integer(B0), D1 > 0, A0 < B0 -> A = A0, B = B0 ; A = 0, B = 0 ), parts(T,R).
points([],[]).
points([part(A,B,_)|T],R) :- ( A < B -> R = [A|R1] ; R = R1 ), points(T,R1).
cumul_points([],_,_).
cumul_points([Q|Qs],Ps,M) :- load(Ps,Q,0,U), U =< M, cumul_points(Qs,Ps,M).
load([],_,U,U).
load([part(A,B,C)|T],Q,U0,U) :- ( A =< Q, Q < B -> U1 is U0+C ; U1 = U0 ), load(T,Q,U1,U).
cumul_tasks([],_,_,_,_).		% a task may not run at a time when the others leave no room
cumul_tasks([task(S,D,_,C,_)|T],[P|Ps],Qs,All,M) :- ( var(S), bounds(D,D1,_), bounds(C,C1,_), D1 > 0, C1 > 0 -> cumul_avoid(Qs,S,D1,C1,P,All,M) ; true ), cumul_tasks(T,Ps,Qs,All,M).
cumul_avoid([],_,_,_,_,_,_).
cumul_avoid([Q|Qs],S,D,C,P,All,M) :- P = part(A,B,PC), load(All,Q,0,U0), ( A =< Q, Q < B -> U = U0-PC ; U = U0 ),
    ( U+C > M -> L is Q-D+1, dom_not([L-Q],N), in_dom(S,N) ; true ), cumul_avoid(Qs,S,D,C,P,All,M).
serialized(Ss,Ds) :- fd_list(Ss), fd_list(Ds), pairs_keys_values(Ps,Ss,Ds), serial(Ps).
serial([]).
serial([S-D|T]) :- D #>= 0, serial(T,S,D), serial(T).
serial([],_,_).
serial([S2-D2|T],S,D) :- S+D #=< S2 #\/ S2+D2 #=< S, serial(T,S,D).
disjoint2(Rs) :- must_be(list,Rs), rects(Rs).
rects([]).
rects([R|T]) :- rects(T,R), rects(T).
rects([],_).
rects([B|T],A) :- A =.. [_,X,W,Y,H], B =.. [_,X2,W2,Y2,H2], X+W #=< X2 #\/ X2+W2 #=< X #\/ Y+H #=< Y2 #\/ Y2+H2 #=< Y, rects(T,A).
lex_chain([]).
lex_chain([L|T]) :- lex_chain(T,L).
lex_chain([],_).
lex_chain([B|T],A) :- lex_le(A,B,R), R #= 1, lex_chain(T,B).
lex_le([],[],1).
lex_le([X|Xs],[Y|Ys],R) :- lex_le(Xs,Ys,R1), R #<==> (X #< Y #\/ (X #= Y #/\ R1)).
chain(L,R) :- fd_list(L), ( nonvar(R) -> true ; throw(error(instantiation_error,_)) ), ( memberchk(R,[#=,#<,#=<,#>,#>=]) -> true ; throw(error(domain_error(chain_relation,R),_)) ), chain_(L,R).
chain_([X,Y|T],R) :- !, G =.. [R,X,Y], call(G), chain_([Y|T],R).
chain_(_,_).
automaton(Vs,Nodes,Arcs) :- findall(N,( member(X,Nodes), arg(1,X,N) ; member(arc(A,_,B),Arcs), member(N,[A,B]) ),Ns), sort(Ns,S), findall(I,(member(source(N),Nodes),nth1(I,S,N)),Is), findall(I,(member(sink(N),Nodes),nth1(I,S,N)),Os),
    findall([I,L,J],(member(arc(A,L,B),Arcs),nth1(I,S,A),nth1(J,S,B)),Ts), sort(Is,I1), sort(Os,O1), list_dom(I1,DI), list_dom(O1,DO), in_dom(Q0,DI), do_queue, auto(Vs,Q0,Q,Ts), ( integer(Q) -> dom_has(DO,Q) ; in_dom(Q,DO), do_queue ).
auto([],Q,Q,_).
auto([V|T],Q0,Q,Ts) :- tuples_in([[Q0,V,Q1]],Ts), auto(T,Q1,Q,Ts).
transpose([],[]).
transpose([L|Ls],Ts) :- transp(L,[L|Ls],Ts).
transp([],_,[]).
transp([_|T],Ls,[Hs|R]) :- first_rest(Ls,Hs,Ls1), transp(T,Ls1,R).
first_rest([],[],[]).
first_rest([[H|T]|Ls],[H|Hs],[T|Ts]) :- first_rest(Ls,Hs,Ts).
zcompare(O,A,B) :- ( nonvar(O) -> zcmp(O,A,B) ; integer(A), integer(B) -> compare(O,A,B) ; freeze(O,zcmp(O,A,B)), as_var(A,X), as_var(B,Y), when((nonvar(X),nonvar(Y)),compare(O,X,Y)) ).
zcmp(=,A,B) :- A #= B.
zcmp(<,A,B) :- A #< B.
zcmp(>,A,B) :- A #> B.

% ---- reification
#\ P :- truth(P,0).
P #<==> Q :- reify(P,B), reify(Q,B1), eq(B,B1), do_queue.
P #==> Q :- reify(P,A), reify(Q,B), post_lin(=<,[1*A,-1*B],0).
P #<== Q :- Q #==> P.
P #\/ Q :- reify(P,A), reify(Q,B), post_lin(=<,[-1*A,-1*B],-1).
P #\ Q :- reify(P,A), reify(Q,B), post_lin(=,[1*A,1*B],1).
P #/\ Q :- truth(P,1), truth(Q,1).
truth(P,V) :- reify(P,B), eqv(B,V), do_queue.
reify(P,B) :- var(P), !, P in 0..1, B = P.
reify(P,B) :- integer(P), !, P >= 0, P =< 1, B = P.
reify(P,B) :- reify_(P,B), !.
reify(P,_) :- throw(error(domain_error(clpfd_reifiable_expression,P),_)).
reify_(X #= Y,B) :- reif_rel(X,=,Y,B).
reify_(X #\= Y,B) :- reif_rel(X,\=,Y,B).
reify_(X #=< Y,B) :- reif_rel(X,=<,Y,B).
reify_(X #>= Y,B) :- reif_rel(Y,=<,X,B).
reify_(X #< Y,B) :- reif_rel(X+1,=<,Y,B).
reify_(X #> Y,B) :- reif_rel(Y+1,=<,X,B).
reify_(X in D,B) :- dom_parse(D,D1), B in 0..1, post(reif_in(B,X,D1),[B,X],o).
reify_(#\ P,B) :- reify(P,A), neg(A,B).
reify_(P #/\ Q,B) :- reify(P,X), reify(Q,Y), bool([X,Y,B],[[0,0,0],[0,1,0],[1,0,0],[1,1,1]]).
reify_(P #\/ Q,B) :- reify(P,X), reify(Q,Y), bool([X,Y,B],[[0,0,0],[0,1,1],[1,0,1],[1,1,1]]).
reify_(P #\ Q,B) :- reify(P,X), reify(Q,Y), bool([X,Y,B],[[0,0,0],[0,1,1],[1,0,1],[1,1,0]]).
reify_(P #==> Q,B) :- reify(P,X), reify(Q,Y), bool([X,Y,B],[[0,0,1],[0,1,1],[1,0,0],[1,1,1]]).
reify_(P #<== Q,B) :- reify_(Q #==> P,B).
reify_(P #<==> Q,B) :- reify(P,X), reify(Q,Y), bool([X,Y,B],[[0,0,1],[0,1,0],[1,0,0],[1,1,1]]).
bool(Vs,T) :- post(table(Vs,T),Vs,o).
neg(A,B) :- ( integer(A) -> B is 1-A ; B in 0..1, post_lin(=,[1*A,1*B],1) ).
% partial functions (division): false when undefined
reif_rel(X,Op,Y,B) :- guard(X,X1,[],G0), guard(Y,Y1,G0,G), lin(X1,1,[],T0,0,C0), lin(Y1,-1,T0,T1,C0,C1), C is -C1, merge_terms(T1,T), B1 in 0..1, ( Op == (\=) -> post(reif(B1,=,T,C),[B1|T],o), neg(B1,B0) ; post(reif(B1,Op,T,C),[B1|T],o), B0 = B1 ), all_defined(G,B0,B).
guard(E,E,G,G) :- ( var(E) ; atomic(E) ), !.
guard(E,Z,G0,G) :- E =.. [F,A,D], memberchk(F,[//,/,div,mod,rem]), \+ ( integer(D), D =\= 0 ), !, guard(A,A1,G0,G1), guard(D,D1,G1,G2), as_var(A1,X), as_var(D1,Y), D2 in 0..1, D2 #<==> Y #\= 0, G = [D2|G2], S =.. [F,X,Y], post(defined(D2,Z #= S),[D2],g).
guard(E,E1,G0,G) :- E =.. [F|As], guards(As,Bs,G0,G), E1 =.. [F|Bs].
guards([],[],G,G).
guards([A|T],[B|R],G0,G) :- guard(A,B,G0,G1), guards(T,R,G1,G).
all_defined([],B,B).
all_defined([D|T],B0,B) :- bool([D,B0,B1],[[0,0,0],[0,1,0],[1,0,0],[1,1,1]]), all_defined(T,B1,B).

% ---- labeling
indomain(X) :- label([X]).
label(Vs) :- labeling([],Vs).
labeling(Os,Vs) :- must_be(list,Os), must_be(list,Vs), lab_check(Vs), lab_opts(Os,leftmost,S,up,O,step,B,[],Ms), ( Ms == [] -> lab(Vs,S,O,B) ; reverse(Ms,M1), lab_opt(M1,Vs,S,O,B) ).
lab_check([]).
lab_check([V|T]) :- fd_check(V), ( integer(V) -> true ; bounds(V,L,H), integer(L), integer(H) -> true ; throw(error(instantiation_error,_)) ), lab_check(T).
lab_opts([],S,S,O,O,B,B,M,M).
lab_opts([X|T],S0,S,O0,O,B0,B,M0,M) :-
    ( var(X) -> throw(error(instantiation_error,_)) ; memberchk(X,[leftmost,ff,ffc,min,max]) -> lab_opts(T,X,S,O0,O,B0,B,M0,M) ; memberchk(X,[up,down]) -> lab_opts(T,S0,S,X,O,B0,B,M0,M)
    ; memberchk(X,[step,enum,bisect]) -> lab_opts(T,S0,S,O0,O,X,B,M0,M) ; ( X = min(_) ; X = max(_) ) -> lab_opts(T,S0,S,O0,O,B0,B,[X|M0],M) ; throw(error(domain_error(labeling_option,X),_)) ).
lab(Vs0,S,O,B) :- unbound(Vs0,Vs), ( Vs == [] -> true ; pick(S,Vs,X,R), branch(B,O,X,Vs,R,S) ).
unbound([],[]).
unbound([V|T],R) :- ( var(V) -> R = [V|R1] ; R = R1 ), unbound(T,R1).
branch(step,O,X,Vs,R,S) :- bounds(X,L,H), ( O == up -> V = L ; V = H ), ( X = V, lab(R,S,O,step) ; neq(X,V), do_queue, lab(Vs,S,O,step) ).
branch(enum,O,X,_,R,S) :- get(X,_,_,D,_), dom_list(D,L0), ( O == up -> L = L0 ; reverse(L0,L) ), member(X,L), lab(R,S,O,enum).
branch(bisect,O,X,Vs,_,S) :- bounds(X,L,H), M is (L+H) div 2, M1 is M+1, ( O == up -> ( leq(X,M) ; geq(X,M1) ) ; ( geq(X,M1) ; leq(X,M) ) ), do_queue, lab(Vs,S,O,bisect).
pick(leftmost,[X|T],X,T) :- !.
pick(S,[X|T],Y,R) :- key(S,X,K), best(T,S,X,K,Y), del_var([X|T],Y,R).
best([],_,X,_,X).
best([V|T],S,X,K,Y) :- key(S,V,K1), ( K1 @< K -> best(T,S,V,K1,Y) ; best(T,S,X,K,Y) ).
key(ff,X,N) :- get(X,_,_,D,_), dom_size(D,0,N).
key(ffc,X,N-M) :- get(X,_,_,D,ps(G,B,O)), dom_size(D,0,N), length(G,A1), length(B,A2), length(O,A3), M is -(A1+A2+A3).
key(min,X,L) :- bounds(X,L,_).
key(max,X,K) :- bounds(X,_,H), K is -H.
del_var([X|T],Y,R) :- ( X == Y -> R = T ; R = [X|R1], del_var(T,Y,R1) ).
lab_opt([],Vs,S,O,B) :- lab(Vs,S,O,B).
lab_opt([M|Ms],Vs,S,O,B) :- arg(1,M,E), as_var(E,Z), ( M = max(_) -> D = max ; D = min ), opt_steps(D,Z,Ms,Vs,S,O,B).
opt_steps(D,Z,Ms,Vs,S,O,B) :- best_value(D,Z,Vs,S,O,B,V), ( Z #= V, lab_opt(Ms,Vs,S,O,B) ; ( D == max -> Z #< V ; Z #> V ), opt_steps(D,Z,Ms,Vs,S,O,B) ).
best_value(D,Z,Vs,S,O,B,V) :- R = best(none), ( repeat, arg(1,R,V0), \+ ( ( V0 == none -> true ; D == max -> Z #> V0 ; Z #< V0 ), lab(Vs,S,O,B), low(D,Z,V1), nb_setarg(1,R,V1) ), ! ), arg(1,R,V), V \== none.
low(D,Z,V) :- ( integer(Z) -> V = Z ; bounds(Z,L,H), ( D == max -> V = H ; V = L ) ).

% ---- inspection
fd_var(X) :- var(X), attvar(X), get_attr(X,clpfd,_).
fd_inf(X,I) :- fd_check(X), bounds(X,L,_), end_term(L,I).
fd_sup(X,I) :- fd_check(X), bounds(X,_,H), end_term(H,I).
fd_size(X,S) :- fd_check(X), get(X,_,_,D,_), dom_size(D,0,N), end_term(N,S).
fd_dom(X,T) :- fd_check(X), get(X,L,H,D,_), ( L =:= H -> T = L..L ; dom_term(D,T) ).
fd_degree(X,N) :- fd_check(X), get(X,_,_,_,ps(G,B,O)), append([G,B,O],L), alive(L,0,N).
alive([],N,N).
alive([P|T],N0,N) :- ( arg(1,P,2) -> N1 = N0 ; N1 is N0+1 ), alive(T,N1,N).

% ---- residual goals
attribute_goals(X) --> { get(X,L,H,D,ps(G,B,O)) }, ( { float(L), float(H), D = [_] } -> [] ; { dom_term(D,T) }, [X in T] ), prop_goals(G), prop_goals(B), prop_goals(O).
prop_goals([]) --> [].
prop_goals([P|T]) --> ( { P = p(S,C), S \== 2, S \== done } -> { setarg(1,P,done) }, ( { prop_goal(C,G) } -> [G] ; [] ) ; [] ), prop_goals(T).
prop_goal(ne(X,Y,C),X #\= E) :- plus_c(Y,C,E).
prop_goal(absne(X,Y,C),abs(X-Y) #\= C).
prop_goal(lin(Op,Ts0,C0),G) :- lin_red(Ts0,C0,Ts,C,_), sides(Ts,Ps,Ns), rel_goal(Op,Ps,Ns,C,G).
prop_goal(alldiff(L),all_different(L)).
prop_goal(distinct(L),all_distinct(L)).
prop_goal(times(X,Y,Z),X*Y #= Z).
prop_goal(square(X,Z),X^2 #= Z).
prop_goal(abs(X,Z),Z #= abs(X)).
prop_goal(op(F,X,Y,Z),E #= Z) :- E =.. [F,X,Y].
prop_goal(minmax(F,X,Y,Z),Z #= E) :- E =.. [F,X,Y].
prop_goal(table(Vs,Ts),tuples_in([Vs],Ts)).
prop_goal(reif(B,Op,Ts,C),G #<==> B) :- sides(Ts,Ps,Ns), rel_goal(Op,Ps,Ns,C,G).
prop_goal(reif_in(B,X,D),X in T #<==> B) :- dom_term(D,T).
prop_goal(circ(T,_),circuit(Vs)) :- T =.. [_|Vs].
prop_goal(cumul(Ts,L),cumulative(Ts,[limit(L)])).
prop_goal(goal(_,G),G).
sides([],[],[]).
sides([A*X|T],P,N) :- ( A > 0 -> P = [E|P1], N = N1, term1(A,X,E) ; P = P1, N = [E|N1], B is -A, term1(B,X,E) ), sides(T,P1,N1).
term1(A,X,E) :- ( A =:= 1 -> E = X ; E = A*X ).
rel_goal(Op,Ps,Ns,C,G) :- ( Ps == [] -> C1 is -C, expr(Ns,0,L), R = C1, flip(Op,F) ; C < 0 -> C1 is -C, expr(Ps,C1,L), expr(Ns,0,R), F0 = Op, atom_concat(#,F0,F) ; expr(Ps,0,L), expr(Ns,C,R), atom_concat(#,Op,F) ), G =.. [F,L,R].
flip(=<,#>=).
flip(=,#=).
flip(\=,#\=).
expr([],C,C).
expr([E|T],C,R) :- expr(T,E,C,R).
expr([],E,C,R) :- plus_c(E,C,R).
expr([X|T],E,C,R) :- expr(T,E+X,C,R).
plus_c(E,C,R) :- ( C =:= 0 -> R = E ; C > 0 -> R = E+C ; C1 is -C, R = E-C1 ).
