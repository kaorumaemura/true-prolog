:- set_prolog_flag(occurs_check,true).
t(G) :- ( catch(G,error(E,_),(print(E),nl)) -> write(yes) ; write(no) ), nl.
p(X,f(X)). q(X,X). r(X,Y) :- X = Y. s([X|X]). e(X,Y,X,Y). c(X,X) :- !. c(_,_) :- write(second).
:- t(X=f(X)), t(p(A,A)), t(q(B,f(B))), t(r(C,f(C))), t(s([D,D])), t(e(E,F,f(F),g(E))), t(c(G,g(G))), t(H \= f(H)), t(call(=,I,f(I))), t(maplist(=(J),[g(J)])), t((K=f(L),L=K)), t(append([],M,[a|M])), t(X1=X1), t((N=f(O,O),N=f(1,Q),Q==1)), t(findall(R,R=f(R),[])), t(unify_with_occurs_check(S,f(S))),t(\+ T = f(T)), t((U=g(U);true)), t((V=g(V)->true;write(else))).
:- set_prolog_flag(occurs_check,error).
t2(X) :- X = f(X).
p2(X,f(X)).
:- t(X=f(X)), t(t2(_)), t(p2(A,A)), t(B \= f(B)), t(a=b),t(call(=,I,f(I))).
