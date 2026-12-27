len([],N) => N = 0.
len([_|T],N) => len(T,M), N is M+1.
mx(X,Y,Z), X >= Y => Z = X.
mx(_,Y,Z) => Z = Y.
p(f(X),Y) => Y = X.
p(X,Y), var(X) => Y = var.
q(X,X) => write(same), nl.
q(_,_) => write(diff), nl.
r(a) => true.
r(X), member(X,[b,c]) => write(X), nl.
t(G) :- catch((G->writeq(G);write(no)),error(E,_),(write(err(E)))), nl.
u0(X) => ( X = 1 ; X = 2 ).
:- t(len([a,b,c],_)), t(len(_,_)), t(mx(1,2,_)), t(mx(3,2,_)), t(p(f(1),_)), t(p(_,_)), t(p(g,_)), t(q(A,A)), t(q(_,_)), t(q(1,1)), t(r(a)), t(r(b)), t(r(z)), t(r(_)).
:- findall(X,u0(X),L), write(L), nl.
:- len([],3) -> true ; write(f), nl.
:- if(true).
a(1).
:- else.
a(2).
:- endif.
:- if(fail).
b(1).
:- if(true).
b(9).
:- else.
b(8).
:- endif.
:- elif(true).
b(2).
:- elif(true).
b(3).
:- else.
b(4).
:- endif.
:- if(fail).
c(1).
:- else.
c(2).
:- endif.
:- if(current_prolog_flag(bounded,true)).
d(1).
:- elif(fail).
d(2).
:- else.
d(3).
:- endif.
:- a(X), b(Y), c(Z), d(W), write([X,Y,Z,W]), nl, findall(B,b(B),L), write(L), nl.
:- create_prolog_flag(foo,1,[]), current_prolog_flag(foo,X), write(X), set_prolog_flag(foo,2), current_prolog_flag(foo,Y), write(Y), nl.
goal_expansion(dbl(X,Y),(Y is X*2)).
goal_expansion(old(X),new(X)).
new(X) :- write(new(X)), nl.
t4(Y) :- dbl(4,Y).
u :- ( old(1), \+ \+ old(2) ; true ), forall(member(X,[1,2]),old(X)), findall(Y,dbl(3,Y),L), write(L), nl.
:- t4(Y), write(Y), nl, u, old(9).
