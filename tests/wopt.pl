t(T,N) :- write(N), write(': '), write_term(T,[max_depth(N),quoted(true)]), nl.
:- numlist(1,12,L), forall(member(N,[0,1,2,3,4,5,8,11,12,13,20]),t(L,N)).
:- forall(member(N,[1,2,3,4,5]),t(f(g(h(i(j))),[a,[b,[c]]],x),N)).
:- forall(member(N,[1,2,3,4,5,6]),t(1+2+3+4+5,N)).
:- forall(member(N,[1,2,3,4,5]),t([a,b|c],N)).
:- forall(member(N,[1,2,3,4]),t([f(x)],N)).
:- forall(member(N,[1,2,3,4]),t(- (- (- a)),N)).
:- forall(member(N,[1,2,3]),t({a,b},N)).
:- forall(member(N,[2,3,4]),t([[1,2,3,4],[1,2,3,4],[1,2],x,y],N)).
:- forall(member(N,[1,2]),t("abcdefghijkl",N)).
:- forall(member(N,[3,4,5]),t(f(a,b,c,d,e,f,g),N)).
v(T,O) :- catch((write_term(T,O),nl),error(E,_),(print(E),nl)).
:- v(f(X,Y,X),[variable_names(['X'=X,'Y'=Y])]).
:- v(f(X,'$VAR'('Foo'),'$VAR'(1)),[quoted(true),variable_names(['X'=X])]).
:- v(f(X),[variable_names(['X'=X,'Z'=X])]).
:- v(X+ -X- (-X),[variable_names(['X'=X])]).
:- v(f(X),[variable_names(['X'=a])]).
:- v(f(X),[variable_names(_)]).
:- v(f(X),[variable_names([x=X])]).
:- v(f(X),[variable_names([1=X])]).
:- v(f(X),[variable_names(['X'])]).
:- v(f(X),[variable_names(foo)]).
:- v(f(X),[variable_names(['X'=X|_])]).
:- v(f(X),[variable_names([_=X])]).
:- v(f(X),[variable_names(['a b'=X])]).
:- v(f(X),[max_depth(a)]).
:- dif(X,a), v(f(X),[variable_names(['X'=X])]).
:- v(a,[quoted(_)]).
:- v(a,[quoted(foo)]).
:- v(a,[max_depth(_)]).
:- v('A b',[quoted(true),quoted(false)]).
