% text and data: json reader and writer, csv, templates, inventory data base with update, report by format
:- use_module(library(dcg/basics)).
:- set_prolog_flag(double_quotes,codes).
js(V) --> blanks, jv(V), blanks.
jv(obj(L)) --> "{", !, blanks, ( "}" -> { L = [] } ; pairs(L), "}" ).
jv(arr(L)) --> "[", !, blanks, ( "]" -> { L = [] } ; elems(L), "]" ).
jv(str(A)) --> "\"", !, chars(Cs), { atom_codes(A,Cs) }.
jv(N) --> number(N), !.
jv(true) --> "true", !.
jv(false) --> "false", !.
jv(null) --> "null".
pairs([K=V|T]) --> blanks, "\"", chars(Cs), { atom_codes(K,Cs) }, blanks, ":", js(V), ( "," -> pairs(T) ; { T = [] } ).
elems([V|T]) --> js(V), ( "," -> elems(T) ; { T = [] } ).
chars([]) --> "\"", !.
chars([C|T]) --> "\\", !, [E], esc(E,C), chars(T).
chars([C|T]) --> [C], chars(T).
esc(0'n,10) --> !, [].
esc(0't,9) --> !, [].
esc(0'u,C) --> !, [A,B,D,E], { number_codes(C,[0'0,0'x,A,B,D,E]) }.
esc(C,C) --> [].
wr(obj(L)) :- write('{'), wp(L), write('}').
wr(arr(L)) :- write('['), wl(L), write(']').
wr(str(A)) :- !, put_char('"'), atom_chars(A,Cs), forall(member(C,Cs),( C == '"' -> write('\\"') ; C == '\n' -> write('\\n') ; put_char(C) )), put_char('"').
wr(X) :- atomic(X), write(X).
wp([]).
wp([K=V|T]) :- wr(str(K)), write(':'), wr(V), ( T == [] -> true ; write(',') ), wp(T).
wl([]).
wl([V|T]) :- wr(V), ( T == [] -> true ; write(',') ), wl(T).
json("{\"name\": \"\\u65e5\\u672c \\\"x\\\"\", \"list\": [1, -2.5, 3e2, true, null, [], {}], \"o\": {\"a\": {\"b\": [[1],[2,[3]]]}}}").
json(" [ ] ").
json("[1,2").
get(obj(L),K,V) :- memberchk(K=V,L).
:- dynamic(stock/3), dynamic(log/1).
item(screw,120,3). item('LED red',35,20). item(motor,2,850). item(battery,14,110). item('wire 日本',7,42).
fill :- retractall(stock(_,_,_)), forall(item(A,B,C),assertz(stock(A,B,C))).
sell(I,N) :- ( retract(stock(I,Q,P)) -> ( Q >= N -> Q1 is Q-N, assertz(stock(I,Q1,P)), T is N*P, assertz(log(I-N-T)) ; assertz(stock(I,Q,P)), throw(short(I,Q)) ) ; throw(error(existence_error(item,I),_)) ).
report :- format("~w~t~12||~t~w~20||~t~w~30|~n",[item,qty,value]), format("~`-t~30|~n"), findall(I,stock(I,_,_),Is), msort(Is,Ss), forall(member(I,Ss),(stock(I,Q,P),V is Q*P/7,format("~w~t~12||~t~d~20||~t~2f~30|~n",[I,Q,V]))), aggregate_all(sum(Q*P),stock(_,Q,P),T), format("total ~D ~a~n",[T,yen]), format("~t~w~t~30|~n",[center]).
csv(L) --> string_without([10],C), ( [10] -> csv(T), { L = [C|T] } ; { C == [] -> L = [] ; L = [C] } ).
words(S,Ws) :- split_string(S," ,.;","",P), findall(A,(member(X,P),X \== "",string_lower(X,Y),atom_string(A,Y),A \== ''),Ws).
freq(Ws,Fs) :- msort(Ws,S), pack(S,P), sort(1,@>=,P,Q), findall(N-W,(member(N-W,Q)),Fs).
pack([],[]).
pack([W|T],[N-W|R]) :- take(T,W,1,N,U), pack(U,R).
take([W|T],W,I,N,U) :- !, J is I+1, take(T,W,J,N,U).
take(U,_,N,N,U).
tmpl(S,Env,R) :- atomic_list_concat(Ps,'$',S), tm(Ps,Env,Qs), atomic_list_concat(Qs,R).
tm([A],_,[A]) :- !.
tm([A,V|T],E,[A,X|R]) :- ( memberchk(V=X,E) -> true ; X = '?' ), tm(T,E,R).
main :- forall(json(S),( phrase(js(V),S) -> print(V), nl, wr(V), nl ; write(bad), nl )), json(S1), !, phrase(js(J),S1), get(J,o,O), get(O,a,X), print(X), nl,
  fill, report, sell(motor,1), sell(screw,100), catch(sell(motor,5),E,(print(E),nl)), catch(sell(gear,5),error(E2,_),(print(E2),nl)), report, findall(L,log(L),Ls), print(Ls), nl,
  phrase(csv(Cs),"a,b\n1,2\nx,y"), maplist([C,F]>>(atom_codes(A,C),atomic_list_concat(F,',',A)),Cs,Fs), print(Fs), nl,
  words("The cat and the dog; the end. And THE cat, again.",Ws), freq(Ws,Fr), print(Fr), nl, tmpl('Dear $name$, pay $sum$ yen to $who$.',[name='Taro',sum=300],Tm), print(Tm), nl,
  numlist(1,2000,NL), atomic_list_concat(NL,',',Big), atom_length(Big,BL), atomic_list_concat(Bk,',',Big), length(Bk,BN), sumn(Bk,0,BS), print(BL-BN-BS), nl.
sumn([],S,S).
sumn([A|T],S0,S) :- ( atom(A) -> atom_number(A,N) ; N = A ), S1 is S0+N, sumn(T,S1,S).
:- initialization(main).
