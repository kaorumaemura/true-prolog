:- dynamic(cnt/1).
cnt(0).
deep(0,z) :- !.
deep(N,s(X)) :- M is N-1, deep(M,X).
len([],0).
len([_|T],N) :- len(T,M), N is M+1.
greeting --> [hello], name.
name --> [world].
name --> [prolog].
digits([D|T]) --> digit(D), digits(T).
digits([D]) --> digit(D).
digit(D) --> [D], { D >= 0'0, D =< 0'9 }.
t(1) :- deep(1000000,X), copy_term(X,Y), X == Y, \+ \+ X = Y, write(deep_ok), nl.
t(2) :- numlist(1,1000000,L), len(L,N), write(N), nl.
t(3) :- catch(inf(0),error(E,_),(write(E),nl)).
t(4) :- phrase(greeting,[hello,X]), write(X), nl.
t(5) :- phrase(digits(X),"123",R), atom_codes(A,X), write(A-R), nl.
t(6) :- X = f(X), write(cyc), nl.
t(7) :- length(L,300000), maplist(=(a),L), msort(L,M), length(M,N), write(N), nl.
t(8) :- catch((between(1,100000,X), X >= 50000, throw(found(X))),found(Y),(write(Y),nl)).
t(9) :- retract(cnt(N)), M is N+1, assertz(cnt(M)), !, write(M), nl.
t(10) :- retract(cnt(N)), M is N+1, assertz(cnt(M)), !, write(M), nl.
t(11) :- X = "a", ( X = [_] -> write(yes) ; write(no) ), ( \+ fail, true -> write(yes) ; write(no) ), nl.
t(12) :- G = (member(X,[1,2,3]), ( X > 1 -> write(X), ! ; fail )), call(G), nl.
t(13) :- X is 2**200 mod 1000007, write(X), nl, Y is 100000000000000000000 // 7, write(Y), nl.
t(14) :- catch(call_undefined(1),error(E,C),(print(E-C),nl)).
t(15) :- listing(cnt/1), portray_clause((a(X,Y):-b(X),(c->d;e),\+f(Y))).
inf(N) :- M is N+1, inf(M), foo(N).
foo(_).
:- initialization(main).
main :- forall(between(1,15,I), ( t(I) -> true ; write(failed(I)), nl )).
