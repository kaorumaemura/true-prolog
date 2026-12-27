t(1) :- freeze(X,true), findall(X,true,[Y]), frozen(Y,G), print(G), nl.
t(2) :- freeze(X,true), copy_term(X,Y), frozen(Y,G), print(G), nl.
t(3) :- freeze(X,true), copy_term(X,Y,G), print(Y-G), nl.
t(4) :- freeze(X,fail), ( X = 1 -> write(a) ; write(b) ), nl.
t(5) :- freeze(X,member(Y,[1,2,3])), findall(Y,X=1,L), print(L), nl.
t(6) :- freeze(X,write(x)), freeze(Y,write(y)), f(X,Y)=f(1,2), write(z), nl.
t(7) :- freeze(X,fail), ( \+ X = 1 -> write(ok) ; write(ng) ), nl.
t(8) :- freeze(X,throw(e)), catch(X=1,E,(write(E),nl)).
t(9) :- freeze(X,write(a)), freeze(Y,write(b)), X=Y, write(c), X=1, nl.
t(10) :- freeze(X,true), catch(throw(X),Y,true), frozen(Y,G), print(G), nl.
t(11) :- freeze(X,true), assertz(foo(X)), foo(Y), frozen(Y,G), print(G), nl.
t(12) :- freeze(X,true), nb_setval(k,X), nb_getval(k,Y), frozen(Y,G), print(G), nl.
t(13) :- freeze(X,fail), p(X), nl.
t(14) :- dif(X,Y), X=1, copy_term(Y,Y,G), print(G), nl.
t(15) :- dif(f(X,Y),f(1,2)), X=1, ( Y=2 -> write(no) ; write(yes) ), nl.
t(16) :- when(?=(X,Y),write(hit)), X=1, write(a), Y=2, nl.
t(17) :- when(ground(f(X,Y)),write(hit)), X=1, write(a), Y=2, nl.
t(18) :- put_attr(X,a,1), put_attr(X,b,2), ( put_attr(X,a,3), fail ; true ), get_attr(X,a,V), print(V), del_attr(X,a), ( get_attr(X,a,_) -> write(n) ; write(y) ), nl.
t(19) :- freeze(X,(write(x),fail)), bagof(X,member(X,[1,2]),L), print(L), nl.
t(20) :- freeze(X, integer(X)), length(L,2), L=[X|_], ( memberchk(X,[a,b,3]) -> print(X) ; write(none) ), nl.
p(1) :- !, write(first).
p(_) :- write(second).
:- dynamic foo/1.
:- initialization((between(1,20,N), write(N), write(': '), ( catch(t(N),E,(print(E),nl)) -> true ; write(failed), nl ), fail ; true)).
