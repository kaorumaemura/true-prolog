% a small language: scanner, parser, code generator, optimizer and virtual machine
:- set_prolog_flag(double_quotes,codes).
prog(fact,"fun fact(n) { if n < 2 then { return 1; } else { return n * fact(n - 1); } } print fact(20); print fact(5) + 1;").
prog(primes,"var i; var j; var p; i := 2; while i < 60 do { p := 1; j := 2; while j * j <= i do { if i % j == 0 then { p := 0; } else { } j := j + 1; } if p == 1 then { print i; } else { } i := i + 1; }").
prog(gcd,"fun gcd(a, b) { while b != 0 do { var t; t := a % b; a := b; b := t; } return a; } print gcd(1071, 462); print gcd(2 * 3 * 5 * 7, 3 * 7 * 11);").
prog(collatz,"fun len(n) { var c; c := 1; while n != 1 do { if n % 2 == 0 then { n := n / 2; } else { n := 3 * n + 1; } c := c + 1; } return c; } var best; var k; var b; best := 0; k := 1; while k < 700 do { var l; l := len(k); if l > best then { best := l; b := k; } else { } k := k + 1; } print b; print best;").
prog(ack,"fun ack(m, n) { if m == 0 then { return n + 1; } else { if n == 0 then { return ack(m - 1, 1); } else { return ack(m - 1, ack(m, n - 1)); } } } print ack(2, 9);").
prog(fib,"fun fib(n) { if n < 2 then { return n; } else { return fib(n - 1) + fib(n - 2); } } print fib(17); print (1 + 2) * 3 - 8 / 4; print 0 - 5;").
prog(bad,"print 1 + ; ").
prog(undef,"print zz;").
prog(div0,"print 1 / 0;").

scan([C|S],T) :- ( C =< 32 -> true ; fail ), !, scan(S,T).
scan([],[]) :- !.
scan(S,[num(N)|T]) :- span(digit,S,D,R), D \== [], !, number_codes(N,D), scan(R,T).
scan(S,[W|T]) :- span(letter,S,D,R), D \== [], !, atom_codes(A,D), ( key(A) -> W = A ; W = id(A) ), scan(R,T).
scan([A,B|S],[O|T]) :- atom_codes(O,[A,B]), memberchk(O,[':=','<=','>=','==','!=']), !, scan(S,T).
scan([A|S],[O|T]) :- atom_codes(O,[A]), scan(S,T).
span(P,[C|S],[C|D],R) :- G =.. [P,C], call(G), !, span(P,S,D,R).
span(_,S,[],S).
digit(C) :- C >= 0'0, C =< 0'9.
letter(C) :- C >= 0'a, C =< 0'z.
key(X) :- memberchk(X,[fun,if,then,else,while,do,return,print,var]).

program([]) --> [].
program([S|T]) --> stmt(S), !, program(T).
stmt(fun(F,Ps,B)) --> [fun,id(F),'('], params(Ps), [')'], block(B).
stmt(if(C,A,B)) --> [if], expr(C), [then], block(A), [else], block(B).
stmt(while(C,B)) --> [while], expr(C), [do], block(B).
stmt(return(E)) --> [return], expr(E), [;].
stmt(print(E)) --> [print], expr(E), [;].
stmt(var(V)) --> [var,id(V),;].
stmt(V:=E) --> [id(V),:=], expr(E), [;].
block(B) --> ['{'], stmts(B), ['}'].
stmts([S|T]) --> stmt(S), !, stmts(T).
stmts([]) --> [].
params([P|T]) --> [id(P)], !, params1(T).
params([]) --> [].
params1([P|T]) --> [',',id(P)], !, params1(T).
params1([]) --> [].
expr(E) --> sum(A), ( [O], { memberchk(O,[<,>,<=,>=,==,'!=']) } -> sum(B), { E = bin(O,A,B) } ; { E = A } ).
sum(E) --> term(T), sum1(T,E).
sum1(A,E) --> [O], { O = + ; O = (-) }, !, term(B), sum1(bin(O,A,B),E).
sum1(E,E) --> [].
term(E) --> fac(F), term1(F,E).
term1(A,E) --> [O], { memberchk(O,[*,/,'%']) }, !, fac(B), term1(bin(O,A,B),E).
term1(E,E) --> [].
fac(num(N)) --> [num(N)], !.
fac(call(F,As)) --> [id(F),'('], !, args(As), [')'].
fac(id(V)) --> [id(V)].
fac(E) --> ['('], expr(E), [')'].
args([A|T]) --> expr(A), !, args1(T).
args([]) --> [].
args1([A|T]) --> [','], !, expr(A), args1(T).
args1([]) --> [].

% code: list with labels, then an array of instructions
fold(bin(O,A0,B0),E) :- !, fold(A0,A), fold(B0,B), ( A = num(X), B = num(Y), memberchk(O,[+,-,*]) -> G =.. [O,X,Y], Z is G, E = num(Z) ; O == *, B == num(1) -> E = A ; E = bin(O,A,B) ).
fold(call(F,As),call(F,Bs)) :- !, maplist(fold,As,Bs).
fold(E,E).
gen_e(E0) --> { fold(E0,E) }, gen(E).
gen(num(N)) --> [push(N)].
gen(id(V)) --> [load(V)].
gen(bin(O,A,B)) --> gen(A), gen(B), [op(O)].
gen(call(F,As)) --> { length(As,N) }, gens(As), [call(F,N)].
gens([]) --> [].
gens([A|T]) --> gen(A), gens(T).
code([]) --> [].
code([S|T]) --> cs(S), code(T).
cs(fun(F,Ps,B)) --> [jump(L),fun(F,Ps)], code(B), [push(0),ret,label(L)].
cs(if(C,A,B)) --> gen_e(C), [jz(L)], code(A), [jump(M),label(L)], code(B), [label(M)].
cs(while(C,B)) --> [label(L)], gen_e(C), [jz(M)], code(B), [jump(L),label(M)].
cs(return(E)) --> gen_e(E), [ret].
cs(print(E)) --> gen_e(E), [print].
cs(var(V)) --> [new(V)].
cs(V:=E) --> gen_e(E), [store(V)].
place([],_,[],[]).
place([label(L)|T],N,C,Fs) :- !, L = N, place(T,N,C,Fs).
place([fun(F,Ps)|T],N,C,[f(F,N,Ps)|Fs]) :- !, place(T,N,C,Fs).
place([I|T],N,[I|C],Fs) :- N1 is N+1, place(T,N1,C,Fs).

run(Code,Fs) :- P =.. [code|Code], step(1,P,Fs,[],[],[]).
step(Pc,P,Fs,St,En,Fr) :- ( arg(Pc,P,I) -> Pc1 is Pc+1, ex(I,Pc1,P,Fs,St,En,Fr) ; true ).
ex(push(N),Pc,P,Fs,St,En,Fr) :- step(Pc,P,Fs,[N|St],En,Fr).
ex(load(V),Pc,P,Fs,St,En,Fr) :- ( memberchk(V=X,En) -> true ; throw(undefined(V)) ), step(Pc,P,Fs,[X|St],En,Fr).
ex(store(V),Pc,P,Fs,[X|St],En,Fr) :- upd(En,V,X,En1), step(Pc,P,Fs,St,En1,Fr).
ex(new(V),Pc,P,Fs,St,En,Fr) :- upd(En,V,0,En1), step(Pc,P,Fs,St,En1,Fr).
ex(op(O),Pc,P,Fs,[B,A|St],En,Fr) :- do(O,A,B,C), step(Pc,P,Fs,[C|St],En,Fr).
ex(jump(L),_,P,Fs,St,En,Fr) :- step(L,P,Fs,St,En,Fr).
ex(jz(L),Pc,P,Fs,[X|St],En,Fr) :- ( X =:= 0 -> step(L,P,Fs,St,En,Fr) ; step(Pc,P,Fs,St,En,Fr) ).
ex(print,Pc,P,Fs,[X|St],En,Fr) :- write(X), write(' '), step(Pc,P,Fs,St,En,Fr).
ex(call(F,N),Pc,P,Fs,St,En,Fr) :- ( memberchk(f(F,L,Ps),Fs), length(Ps,N) -> true ; throw(undefined(F/N)) ), reverse(Ps,Rs), bindp(Rs,St,St1,E1), step(L,P,Fs,[],E1,[fr(Pc,St1,En)|Fr]).
ex(ret,_,P,Fs,[X|_],_,[fr(Pc,St,En)|Fr]) :- step(Pc,P,Fs,[X|St],En,Fr).
bindp([],S,S,[]).
bindp([V|T],[X|S],S1,[V=X|E]) :- bindp(T,S,S1,E).
upd([],V,X,[V=X]).
upd([V0=Y|T],V,X,E) :- ( V0 == V -> E = [V=X|T] ; E = [V0=Y|T1], upd(T,V,X,T1) ).
do(+,A,B,C) :- C is A+B.
do(-,A,B,C) :- C is A-B.
do(*,A,B,C) :- C is A*B.
do(/,A,B,C) :- C is A//B.
do('%',A,B,C) :- C is A mod B.
do(<,A,B,C) :- ( A < B -> C = 1 ; C = 0 ).
do(>,A,B,C) :- ( A > B -> C = 1 ; C = 0 ).
do(<=,A,B,C) :- ( A =< B -> C = 1 ; C = 0 ).
do(>=,A,B,C) :- ( A >= B -> C = 1 ; C = 0 ).
do(==,A,B,C) :- ( A =:= B -> C = 1 ; C = 0 ).
do('!=',A,B,C) :- ( A =\= B -> C = 1 ; C = 0 ).
main1(Name) :- prog(Name,S), write(Name), write(': '), scan(S,T), ( phrase(program(Ast),T) -> phrase(code(Ast),C), place(C,1,Code,Fs), length(Code,N), write(N), write(' -> '), run(Code,Fs) ; write('syntax error') ), nl.
main :- prog(N,_), catch(main1(N),E,(( E = error(X,_) -> true ; X = E ), write(X), nl)), fail.
main.
:- initialization(main).
