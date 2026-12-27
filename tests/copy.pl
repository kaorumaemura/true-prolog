% random terms with shared variables: every copy must be a variant of the term.  tpl -q tests/copy.pl -g "go(1,20000)" -t halt
:- initialization(go(5,1500)).
go(S,N) :- set_random(seed(S)), ( between(1,N,_), test, fail ; true ), write(done), nl.
test :- functor(T,t,7), T =.. [_|Vs], binds(4,Vs), chk(T), Vs = [L|_], ( var(L) -> true ; chk(L) ).
binds(0,_) :- !.
binds(N,Vs) :- pick(Vs,V), ( var(V), tm(2,Vs,T), acyclic_with(V,T) -> V = T ; true ), M is N-1, binds(M,Vs).
acyclic_with(V,T) :- \+ ( term_variables(T,L), member(X,L), X == V ).
pick(Vs,V) :- length(Vs,N), I is random(N), nth0(I,Vs,V).
tm(0,Vs,T) :- !, R is random(4), ( R =:= 0 -> T = a ; R =:= 1 -> T = _ ; pick(Vs,T) ).
tm(D,Vs,T) :- E is D-1, R is random(5), ( R =:= 0 -> tm(0,Vs,T) ; R =:= 1 -> tm(E,Vs,A), tm(E,Vs,B), T = [A|B] ; R =:= 2 -> tm(E,Vs,A), T = g(A) ; tm(E,Vs,A), tm(E,Vs,B), tm(E,Vs,C), T = f(A,B,C) ).
% canonical form made without copying: a walk that gives numbers to variables
canon(T,L) :- walk([T],[],_,L,[]).
walk([],S,S,L,L).
walk([T|Ts],S0,S,L0,L) :- ( var(T) -> ( idx(S0,T,N) -> S1 = S0 ; length(S0,N), S1 = [T|S0] ), L0 = [v(N)|L1], walk(Ts,S1,S,L1,L) ; functor(T,F,A), L0 = [F/A|L1], T =.. [_|As], append(As,Ts,Us), walk(Us,S0,S,L1,L) ).
idx([X|Xs],T,N) :- ( X == T -> length(Xs,N) ; idx(Xs,T,N) ).
same(W,T,C) :- canon(T,A), canon(C,B), ( A == B -> true ; write(wrong(W)), write(' '), print(T), nl ).
:- dynamic(st/1).
chk(T) :- copy_term(T,C), same(copy,T,C), findall(T,true,[D]), same(findall,T,D), retractall(st(_)), assertz(st(T)), st(E), same(assert,T,E), nb_setval(k,T), nb_getval(k,G), same(global,T,G),
  catch(throw(T),B,true), same(throw,T,B), term_variables(T,Vs), canon(T,L), findall(N,member(v(N),L),Ns), sort(Ns,Ss), length(Ss,K), length(Vs,K1), ( K == K1 -> true ; write(wrong(vars)), nl ),
  ( C =@= T -> true ; write(wrong(variant)), nl ), \+ \+ ( unify_with_occurs_check(C,T), C == T ), term_to_atom(T,At), term_to_atom(H,At), same(text,T,H), !.
chk(T) :- write(failed), write(' '), print(T), nl.
