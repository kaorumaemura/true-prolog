% random constraints: answers of clpfd are compared with trying all values.   tpl -q tests/clpfd_rand.pl -g "go(1,2000)" -t halt
:- use_module(library(clpfd)).
:- dynamic(seed/1).
:- dynamic(show/0).
seed(1).
rnd(N,R) :- retract(seed(S)), S1 is (S*1103515245+12345) mod 2147483648, assertz(seed(S1)), R is (S1 >> 12) mod N.
pick(L,X) :- length(L,N), rnd(N,I), nth0(I,L,X).
expr(0,Vs,E) :- !, rnd(4,K), ( K =:= 0 -> rnd(9,C), E is C-4 ; pick(Vs,E) ).
expr(D,Vs,E) :- D1 is D-1, rnd(3,Z), ( Z =:= 0 -> expr(0,Vs,E) ; pick([+,-,*,+,-,*,//,div,mod,rem,min,max,abs,neg,^],O), expr(D1,Vs,A), ( O == abs -> E = abs(A) ; O == neg -> E = -A ; O == (^) -> rnd(4,P), E = A^P ; expr(D1,Vs,B), E =.. [O,A,B] ) ).
rel(Vs,G) :- pick([#=,#\=,#<,#>,#=<,#>=],O), rnd(3,D), expr(D,Vs,A), rnd(2,D2), expr(D2,Vs,B), G =.. [O,A,B].
con(0,Vs,G) :- !, rel(Vs,G).
con(D,Vs,G) :- rnd(3,Z), ( Z =:= 0 -> rel(Vs,G) ; D1 is D-1, pick([#/\,#\/,#\,#==>,#<==,#<==>,not],O), con(D1,Vs,A), ( O == not -> G = (#\ A) ; con(D1,Vs,B), G =.. [O,A,B] ) ).
glob(Vs,G) :- length(Vs,N), rnd(8,K), glob(K,N,Vs,G).
glob(0,_,Vs,all_distinct(Vs)).
glob(1,_,Vs,all_different(Vs)).
glob(2,_,Vs,sum(Vs,O,E)) :- pick([#=,#<,#>=,#\=],O), rnd(9,E).
glob(3,_,Vs,scalar_product(Cs,Vs,O,E)) :- cs(Vs,Cs), pick([#=,#=<,#>,#\=],O), rnd(9,E).
glob(4,_,Vs,tuples_in([Vs],Ts)) :- findall(T,(between(1,6,_),row(Vs,T)),Ts).
glob(5,_,[A|Vs],element(A,Vs,B)) :- pick(Vs,B).
glob(6,_,Vs,global_cardinality(Vs,[-1-_,0-A,1-A,2-_,3-_])).
glob(7,_,Vs,circuit(Vs)).
cs([],[]).
cs([_|T],[C|R]) :- rnd(7,C0), C is C0-3, cs(T,R).
row([],[]).
row([_|T],[C|R]) :- rnd(5,C0), C is C0-1, row(T,R).
% meaning of the constraints
ok(X #= Y) :- !, ev(X,A), ev(Y,B), A =:= B.
ok(X #\= Y) :- !, ev(X,A), ev(Y,B), A =\= B.
ok(X #< Y) :- !, ev(X,A), ev(Y,B), A < B.
ok(X #> Y) :- !, ev(X,A), ev(Y,B), A > B.
ok(X #=< Y) :- !, ev(X,A), ev(Y,B), A =< B.
ok(X #>= Y) :- !, ev(X,A), ev(Y,B), A >= B.
ok(A #/\ B) :- !, ok(A), ok(B).
ok(A #\/ B) :- !, ( ok(A) -> true ; ok(B) ).
ok(#\ A) :- !, \+ ok(A).
ok(A #\ B) :- !, ( ok(A) -> \+ ok(B) ; ok(B) ).
ok(A #==> B) :- !, ( ok(A) -> ok(B) ; true ).
ok(A #<== B) :- !, ( ok(B) -> ok(A) ; true ).
ok(A #<==> B) :- !, ( ok(A) -> ok(B) ; \+ ok(B) ).
ok(all_distinct(L)) :- !, sort(L,S), length(L,N), length(S,N).
ok(all_different(L)) :- !, sort(L,S), length(L,N), length(S,N).
ok(sum(L,O,E)) :- !, sum_list(L,S), G =.. [O,S,E], ok(G).
ok(scalar_product(Cs,L,O,E)) :- !, dot(Cs,L,0,S), G =.. [O,S,E], ok(G).
ok(tuples_in([T],Ts)) :- !, memberchk(T,Ts).
ok(element(I,L,V)) :- !, nth1(I,L,W), !, W =:= V.
ok(global_cardinality(L,Ps)) :- !, \+ ( member(X,L), \+ memberchk(X-_,Ps) ), gc(Ps,L).
ok(circuit(L)) :- length(L,N), numlist(1,N,Is), sort(L,Is), arg_walk(1,L,N,N).
arg_walk(I,L,K,N) :- nth1(I,L,V), ( V =:= 1 -> K =:= 1 ; K > 1, K1 is K-1, arg_walk(V,L,K1,N) ).
gc([],_).
gc([K-C|T],L) :- findall(x,(member(X,L),X =:= K),Xs), length(Xs,C), gc(T,L).
dot([],[],S,S).
dot([C|Cs],[V|Vs],S0,S) :- S1 is S0+C*V, dot(Cs,Vs,S1,S).
ev(E,V) :- catch(V is E,_,fail).
vals([]).
vals([V|T]) :- between(-1,3,V), vals(T).
test(I) :- rnd(3,N0), N is N0+2, length(Vs,N), rnd(4,K), ( K =:= 0 -> glob(Vs,G) ; con(2,Vs,G) ), rnd(3,Z), ( Z =:= 0 -> rel(Vs,G2) ; Z =:= 1 -> glob(Vs,G2) ; G2 = (0 #= 0) ), ( show -> print(I-Vs-G-G2), nl, flush_output ; true ),
    findall(Vs,(vals(Vs),\+ \+ ok(G),\+ \+ both(G,G2)),L0), sort(L0,L1),
    rnd(2,W), pick([[],[ff],[down],[bisect],[enum],[ffc],[min,down],[max]],Os),
    catch(findall(Vs,( W =:= 0 -> Vs ins -1..3, call(G), call(G2), labeling(Os,Vs) ; call(G), call(G2), Vs ins -1..3, labeling(Os,Vs) ),L2),Er,L2 = [Er]), msort(L2,L3),
    ( L1 == L3 -> true ; print(wrong(I,Vs,G,G2,Os,W)), nl, length(L1,A), length(L3,B), print(A-B), nl, ( B < 2 -> print(L3), nl ; true ) ).
both(G,G2) :- ok(G), ok(G2).
go(S,N) :- retractall(seed(_)), assertz(seed(S)), ( between(1,N,I), test(I), fail ; true ), write(done), nl.
