% languages: regular expression to automaton, chart parser by tabling, english questions, lambda calculus, type inference
:- table nt/4.
:- set_prolog_flag(double_quotes,codes).
re(R) --> alt(R).
alt(R) --> seq(A), ( "|" -> alt(B), { R = or(A,B) } ; { R = A } ).
seq(R) --> post(A), ( seq(B) -> { R = cat(A,B) } ; { R = A } ).
post(R) --> atm(A), post1(A,R).
post1(A,R) --> "*", !, post1(star(A),R).
post1(A,R) --> "+", !, post1(cat(A,star(A)),R).
post1(A,R) --> "?", !, post1(or(A,eps),R).
post1(A,A) --> [].
atm(R) --> "(", !, alt(R), ")".
atm(ch(C)) --> [C], { \+ memberchk(C,"()|*+?") }.
% brzozowski derivative
nul(eps). nul(star(_)). nul(or(A,B)) :- ( nul(A) -> true ; nul(B) ). nul(cat(A,B)) :- nul(A), nul(B).
der(none,_,none). der(eps,_,none).
der(ch(C),D,R) :- ( C =:= D -> R = eps ; R = none ).
der(or(A,B),C,R) :- der(A,C,X), der(B,C,Y), mor(X,Y,R).
der(star(A),C,R) :- der(A,C,X), mcat(X,star(A),R).
der(cat(A,B),C,R) :- der(A,C,X), mcat(X,B,Y), ( nul(A) -> der(B,C,Z), mor(Y,Z,R) ; R = Y ).
mor(none,X,X) :- !. mor(X,none,X) :- !. mor(X,X,X) :- !. mor(or(A,B),C,R) :- !, mor(B,C,D), ( A = D -> R = D ; D = or(E,_), E == A -> R = D ; A @< D -> R = or(A,D) ; D = or(E,F) -> mor(A,F,G), mor1(E,G,R) ; R = or(D,A) ). mor(A,B,R) :- ( B = or(_,_) -> mor(B,A,R) ; A @< B -> R = or(A,B) ; R = or(B,A) ).
mor1(E,G,or(E,G)).
mcat(none,_,none) :- !. mcat(eps,X,X) :- !. mcat(X,Y,cat(X,Y)).
match(R,S) :- foldl([C,A,B]>>der(A,C,B),S,R,E), nul(E).
dfa(R,Al,N) :- dfa([R],Al,[R],N).
dfa([],_,V,N) :- length(V,N).
dfa([R|Q],Al,V,N) :- findall(D,(member(C,Al),der(R,C,D)),L0), sort(L0,L), exclude([X]>>memberchk(X,V),L,New), append(V,New,V1), append(Q,New,Q1), dfa(Q1,Al,V1,N).
% ambiguous left recursive grammar by tabling. sentence: w(I,Word)
w(I,W) :- nb_getval(sent,S), arg(I,S,W).
rule(s,[np,vp]). rule(np,[np,pp]). rule(np,[d,n]). rule(np,[name]). rule(vp,[v,np]). rule(vp,[vp,pp]). rule(pp,[p,np]). rule(vp,[v]).
lex(john,name). lex(mary,name). lex(the,d). lex(a,d). lex(man,n). lex(park,n). lex(telescope,n). lex(saw,v). lex(in,p). lex(with,p). lex(walks,v).
nt(C,I,J,t(C,W)) :- w(I,W), lex(W,C), J is I+1.
nt(C,I,J,T) :- rule(C,[A]), nt(A,I,J,T0), T = t(C,T0).
nt(C,I,J,T) :- rule(C,[A,B]), nt(A,I,K,T1), nt(B,K,J,T2), T = t(C,T1,T2).
trees(S,N) :- abolish_all_tables, T =.. [s|S], nb_setval(sent,T), length(S,L), E is L+1, findall(X,nt(s,1,E,X),Xs), length(Xs,N).
% lambda: de bruijn normal form, and simple types with occurs check
nf(v(N),v(N)).
nf(l(A),l(B)) :- nf(A,B).
nf(a(F,A),R) :- nf(F,G), ( G = l(B) -> sub(B,0,A,C), nf(C,R) ; nf(A,D), R = a(G,D) ).
sub(v(N),K,S,R) :- ( N =:= K -> sh(S,0,K,R) ; N > K -> M is N-1, R = v(M) ; R = v(N) ).
sub(l(A),K,S,l(B)) :- K1 is K+1, sub(A,K1,S,B).
sub(a(A,B),K,S,a(C,D)) :- sub(A,K,S,C), sub(B,K,S,D).
sh(v(N),C,D,v(M)) :- ( N >= C -> M is N+D ; M = N ).
sh(l(A),C,D,l(B)) :- C1 is C+1, sh(A,C1,D,B).
sh(a(A,B),C,D,a(E,F)) :- sh(A,C,D,E), sh(B,C,D,F).
church(N,l(l(B))) :- ch(N,B).
ch(0,v(0)) :- !.
ch(N,a(v(1),B)) :- M is N-1, ch(M,B).
unch(l(l(B)),N) :- uc(B,N).
uc(v(0),0).
uc(a(v(1),B),N) :- uc(B,M), N is M+1.
add(l(l(l(l(a(a(v(3),v(1)),a(a(v(2),v(1)),v(0)))))))).
mul(l(l(l(a(v(2),a(v(1),v(0))))))).
ty(v(N),E,T) :- nth0(N,E,T1), unify_with_occurs_check(T,T1).
ty(l(A),E,(X->Y)) :- ty(A,[X|E],Y).
ty(a(A,B),E,T) :- ty(A,E,(X->T)), ty(B,E,X).
tt(L) :- ( ty(L,[],T) -> copy_term(T,T1), numbervars(T1,0,_), print(T1) ; write(untypable) ), nl.
main :- forall(member(P-Ss,["(a|b)*abb"-["abb","aabb","ab","babb"],"a(b|c)*d?"-["a","abcbcd","ad","da"],"(ab)+"-["ab","abab","","aba"]]),( phrase(re(R),P), print(R), nl, forall(member(S,Ss),( match(R,S) -> write(y) ; write(n) )), nl, dfa(R,"abcd",N), print(N), nl )),
  trees([john,saw,mary],N1), trees([john,saw,the,man,in,the,park,with,a,telescope],N2), trees([john,saw,the,man,in,the,park,with,a,telescope,in,the,park,with,mary],N3), trees([the,saw],N4), print([N1,N2,N3,N4]), nl,
  church(6,C6), church(7,C7), add(A), mul(M), nf(a(a(M,C6),C7),X1), unch(X1,V1), nf(a(a(A,C6),C7),X2), unch(X2,V2), church(2,C2), nf(a(C7,C2),X3), unch(X3,V3), print([V1,V2,V3]), nl,
  maplist(tt,[l(v(0)),l(l(v(1))),l(l(l(a(a(v(2),v(0)),a(v(1),v(0)))))),l(a(v(0),v(0))),A,M]).
:- initialization(main).
