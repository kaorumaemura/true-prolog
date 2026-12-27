% yall: lambda. Free/[X1,...]>>Goal. variables are renamed at each call, but those of Free are shared
:- module(yall,[(>>)/2,(>>)/3,(>>)/4,(>>)/5,(>>)/6,(>>)/7,(>>)/8,(>>)/9,(/)/2,(/)/3,(/)/4,(/)/5,(/)/6,(/)/7,(/)/8,(/)/9,is_lambda/1]).
:- meta_predicate '>>'(?,0), '>>'(?,:,?), '>>'(?,:,?,?), '>>'(?,:,?,?,?), '>>'(?,:,?,?,?,?), '>>'(?,:,?,?,?,?,?), '>>'(?,:,?,?,?,?,?,?), '>>'(?,:,?,?,?,?,?,?,?),
   '/'(?,0), '/'(?,1,?), '/'(?,2,?,?), '/'(?,3,?,?,?), '/'(?,4,?,?,?,?), '/'(?,5,?,?,?,?,?), '/'(?,6,?,?,?,?,?,?), '/'(?,7,?,?,?,?,?,?,?).
'>>'(P,L) :- lam(P,L,[]).
'>>'(P,L,A) :- lam(P,L,[A]).
'>>'(P,L,A,B) :- lam(P,L,[A,B]).
'>>'(P,L,A,B,C) :- lam(P,L,[A,B,C]).
'>>'(P,L,A,B,C,D) :- lam(P,L,[A,B,C,D]).
'>>'(P,L,A,B,C,D,E) :- lam(P,L,[A,B,C,D,E]).
'>>'(P,L,A,B,C,D,E,F) :- lam(P,L,[A,B,C,D,E,F]).
'>>'(P,L,A,B,C,D,E,F,G) :- lam(P,L,[A,B,C,D,E,F,G]).
lam(P0,L0,As) :- ( nonvar(P0), P0 = Free/_ -> copy_term_nat(Free-P0-L0,Free-P-L) ; copy_term_nat(P0-L0,P-L) ),
    ( nonvar(P), P = _/Ps -> true ; Ps = P ), bnd(Ps,As,Rest), run(Rest,L).
bnd(Ps,As,Rest) :- ( var(Ps) -> Ps = As, Rest = [] ; Ps = [X|T] -> ( As = [A|As1] -> X = A, bnd(T,As1,Rest) ; Rest = [] ) ; Rest = As ).
run([],G) :- !, call(G).
run(As,M:G) :- add(G,As,G1), call(M:G1).
add(M:G,As,M:G1) :- !, add(G,As,G1).
add(G,As,G1) :- G =.. L, append(L,As,L1), G1 =.. L1.
'/'(F,L) :- fr(F,L,[]).
'/'(F,L,A) :- fr(F,L,[A]).
'/'(F,L,A,B) :- fr(F,L,[A,B]).
'/'(F,L,A,B,C) :- fr(F,L,[A,B,C]).
'/'(F,L,A,B,C,D) :- fr(F,L,[A,B,C,D]).
'/'(F,L,A,B,C,D,E) :- fr(F,L,[A,B,C,D,E]).
'/'(F,L,A,B,C,D,E,G) :- fr(F,L,[A,B,C,D,E,G]).
'/'(F,L,A,B,C,D,E,G,H) :- fr(F,L,[A,B,C,D,E,G,H]).
fr(F,L0,As) :- copy_term_nat(F-L0,F-L), run(As,L).
is_lambda(T) :- nonvar(T), ( T = _>>_ ; T = _/_ ), !.
