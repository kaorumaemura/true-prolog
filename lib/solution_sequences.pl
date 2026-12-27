:- module(solution_sequences,[call_nth/2,distinct/1,distinct/2,limit/2,offset/2,order_by/2,reduced/1]).
:- meta_predicate call_nth(0,?), distinct(0), distinct(?,0), limit(?,0), offset(?,0), order_by(?,0), reduced(0).
limit(N,G) :- ( N == infinite -> call(G) ; M is N, M > 0, C = c(0), call(G), arg(1,C,K0), K is K0+1, ( K >= M -> ! ; nb_setarg(1,C,K) ) ).
offset(N,G) :- M is N, ( M > 0 -> C = c(0), call(G), arg(1,C,K0), ( K0 < M -> K is K0+1, nb_setarg(1,C,K), fail ; true ) ; call(G) ).
call_nth(G,N) :- ( integer(N) -> ( N > 0 -> true ; N =:= 0 -> fail ; must_be(nonneg,N) ), C = c(0), call(G), arg(1,C,K0), K is K0+1, nb_setarg(1,C,K), K =:= N, !
    ; var(N) -> C = c(0), call(G), arg(1,C,K0), N is K0+1, nb_setarg(1,C,N) ; must_be(integer,N) ).
distinct(G) :- distinct(G,G).
distinct(W,G) :- setup_call_cleanup('$vt_new'(T),( call(G), '$vt_add'(T,W,_,1) ),'$vt_free'(T)).
reduced(G) :- distinct(G,G).
order_by(Specs,G) :- must_be(list,Specs), term_variables(G,Vs), findall(Vs,G,L0), reverse(Specs,R), ob(R,Vs,L0,L), member(Vs,L).
ob([],_,L,L).
ob([S|T],Vs,L0,L) :- must_be(nonvar,S), ( S = asc(K) -> O = (@=<) ; S = desc(K) -> O = (@>=) ; domain_error(order_specifier,S) ), keyed(L0,Vs,K,P), sort(1,O,P,Q), pairs_values(Q,L1), ob(T,Vs,L1,L).
keyed([],_,_,[]).
keyed([X|T],Vs,K,[K1-X|R]) :- copy_term(Vs-K,X-K1), keyed(T,Vs,K,R).
