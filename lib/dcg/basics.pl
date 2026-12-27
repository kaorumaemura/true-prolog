:- module(dcg_basics,[alpha_to_lower//1,atom//1,blank//0,blanks//0,blanks_to_nl//0,csym//1,csyms//0,digit//1,digits//1,eol//0,eos//0,float//1,integer//1,nonblank//1,nonblanks//1,number//1,prolog_symbol//1,prolog_var_name//1,remainder//1,string//1,string_without//2,white//0,whites//0,xdigit//1,xdigits//1,xinteger//1]).
string([]) --> [].
string([C|T]) --> [C], string(T).
string_without(E,L) --> { '$codes'(E,E1) }, sw(E1,L).
sw(E,[C|T]) --> [C], { \+ memberchk(C,E) }, !, sw(E,T).
sw(_,[]) --> [].
alpha_to_lower(L) --> [C], { nonvar(C) -> code_type(C,alpha), \+ C == 0'_, code_type(C,to_upper(U)), code_type(U,_), '$tolower'(C,L) ; L = C }, !.
blank --> [C], { nonvar(C), code_type(C,space) }.
blanks --> blank, !, blanks.
blanks --> [].
white --> [C], { nonvar(C), code_type(C,white) }.
whites --> white, !, whites.
whites --> [].
nonblank(C) --> [C], { code_type(C,graph) }.
nonblanks([C|T]) --> [C], { code_type(C,graph) }, !, nonblanks(T).
nonblanks([]) --> [].
blanks_to_nl --> [C], { C =\= 10, code_type(C,space) }, !, blanks_to_nl.
blanks_to_nl --> "\n", !.
blanks_to_nl, [] --> eos.
digits([C|T]) --> digit(C), !, digits(T).
digits([]) --> [].
digit(C) --> [C], { code_type(C,digit) }.
integer(I,H,T) :- integer(I), !, format(codes(H,T),'~d',[I]).
integer(I) --> int(C), { number_codes(I,C) }.
int([0'-,D|T]) --> "-", !, digit(D), digits(T).
int([D|T]) --> ( "+" -> [] ; [] ), digit(D), digits(T).
float(F,H,T) :- float(F), !, format(codes(H,T),'~w',[F]).
float(F) --> number(N), { F is float(N) }.
number(N,H,T) :- number(N), !, format(codes(H,T),'~w',[N]).
number(N) --> { var(N) }, !, int(I), ( ".", digit(D), !, digits(Ds), { F = [0'.,D|Ds] } ; { F = [] } ), ( ex(X) -> [] ; { X = [] } ), { X \== [], F == [] -> append([I,".0",X],C) ; append([I,F,X],C) }, { number_codes(N,C) }.
number(N) --> { must_be(number,N) }.
ex([0'e|X]) --> ( "e" ; "E" ), !, ( "-" -> { X = [0'-,D|T] } ; "+" -> { X = [0'+,D|T] } ; { X = [D|T] } ), digit(D), digits(T).
xinteger(V,H,T) :- integer(V), !, format(codes(H,T),'~16r',[V]).
xinteger(V) --> xdigit(D), xdigits(Ds), { foldl(hex,[D|Ds],0,V) }.
hex(D,A,B) :- B is A*16+D.
xdigits([D|T]) --> xdigit(D), !, xdigits(T).
xdigits([]) --> [].
xdigit(W) --> [C], { code_type(C,xdigit(W)) }.
eos([],[]).
eol --> "\n", !.
eol --> "\r\n", !.
eol --> eos.
remainder(R,R,[]).
csym(C) --> [C], { code_type(C,csym) }.
csyms --> csym(_), !, csyms.
csyms --> [].
prolog_symbol(A) --> [C], { sym(C) }, syms(T), { atom_codes(A,[C|T]) }.
syms([C|T]) --> [C], { sym(C) }, !, syms(T).
syms([]) --> [].
sym(C) :- memberchk(C,"#$&*+-./:<=>?@\\^~").
prolog_var_name(N) --> [C], { ( code_type(C,upper) ; C == 0'_ ), ! }, cs(T), { atom_codes(N,[C|T]) }.
cs([C|T]) --> csym(C), !, cs(T).
cs([]) --> [].
atom(A,H,T) :- atomic(A), format(codes(H,T),'~a',[A]).
