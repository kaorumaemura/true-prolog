oya(ichiro,taro). oya(taro,hana). oya(taro,ken).
sosen(X,Y) :- oya(X,Y).
sosen(X,Y) :- oya(X,Z), sosen(Z,Y).
f(X,Y) :- ( X > 1 -> Y = big ; !, Y = small ).
f(_,no).
g(X) :- findall(Y,oya(taro,Y),X).
h(L,M) :- maplist(k,L,M).
k(X,Y) :- Y is X*2.
e(X) :- catch(Y is X+1,E,true), print(E-Y), nl.
b(X) :- Y is foo+1, X = Y.
s --> [a], t. 
t --> [b].
c(X) :- member(X,[1,2,3]), X > 1, !.
