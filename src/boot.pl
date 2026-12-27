% true-prolog: part of system written in Prolog
'$and'(A,B,C) :- '$body'(A,C), '$body'(B,C).
'$or'(A,_,C) :- '$body'(A,C).
'$or'(_,B,C) :- '$body'(B,C).
'$ite'(I,T,_,C) :- call(I), !, '$body'(T,C).
'$ite'(_,_,E,C) :- '$body'(E,C).
'$soft'(I,T,E,C) :- ( call(I) *-> '$body'(T,C) ; '$body'(E,C) ).
'$then'(I,T,C) :- call(I), !, '$body'(T,C).
'$softthen'(I,T,C) :- call(I), '$body'(T,C).
'$not'(G) :- call(G), !, fail.
'$not'(_).
true.
otherwise.
fail :- fail.
false :- fail.
(A,B) :- call((A,B)).
(A;B) :- call((A;B)).
(A->B) :- call((A->B)).
(A*->B) :- call((A*->B)).
\+ G :- \+ call(G).
once(G) :- call(G), !.
ignore(G) :- ( call(G) -> true ; true ).
not(G) :- \+ call(G).
apply(G,L) :- G =.. L0, append(L0,L,L1), H =.. L1, call(H).
forall(C,A) :- \+ ( call(C), \+ call(A) ).
repeat.
repeat :- repeat.
call_cleanup(G,C) :- setup_call_cleanup(true,G,C).
setup_call_cleanup(S,G,C) :- once(S), catch(G,E,true) -> ignore(C), ( nonvar(E) -> throw(E) ; true ) ; ignore(C), fail.
halt :- halt(0).

% ---- errors
'$type_error'(T,V) :- throw(error(type_error(T,V),_)).
'$dom_error'(T,V) :- throw(error(domain_error(T,V),_)).
'$inst_error' :- throw(error(instantiation_error,_)).
must_be(T,X) :- '$must'(T,X).
'$must'(integer,X) :- !, ( integer(X) -> true ; var(X) -> '$inst_error' ; '$type_error'(integer,X) ).
'$must'(nonneg,X) :- !, '$must'(integer,X), ( X >= 0 -> true ; '$type_error'(not_less_than_zero,X) ).
'$must'(positive_integer,X) :- !, '$must'(integer,X), ( X > 0 -> true ; '$type_error'(not_less_than_one,X) ).
'$must'(callable,X) :- !, ( callable(X) -> true ; var(X) -> '$inst_error' ; '$type_error'(callable,X) ).
'$must'(atom,X) :- !, ( atom(X) -> true ; var(X) -> '$inst_error' ; '$type_error'(atom,X) ).
'$must'(var,X) :- !, ( var(X) -> true ; throw(error(uninstantiation_error(X),_)) ).
'$must'(boolean,X) :- !, ( var(X) -> '$inst_error' ; (X == true ; X == false) -> true ; '$type_error'(bool,X) ).
'$must'(list,X) :- !, ( is_list(X) -> true ; '$type_error'(list,X) ).
'$must'(_,_).
type_error(T,V) :- '$type_error'(T,V).
domain_error(T,V) :- '$dom_error'(T,V).
instantiation_error(_) :- '$inst_error'.
% list or partial list
'$plist'(L) :- '$len'(L,_,T), ( var(T) -> true ; T == [] ).
'$chk_list'(L) :- '$partial'(L) -> true ; '$type_error'(list,L).
'$partial'(L) :- var(L), !.
'$partial'([]).
'$partial'([_|T]) :- '$partial'(T).

% ---- all solutions
findall(T,G,L) :- findall(T,G,L,[]).
findall(T,G,L,E) :- '$chk_list'(L), '$fa_new'(K), '$fa_run'(K,T,G), '$fa_get'(K,L0,E), L = L0.
'$fa_run'(K,T,G) :- call(G), '$fa_add'(K,T), fail.
'$fa_run'(_,_,_).
aggregate_all(count,G,N) :- !, findall(x,G,L), length(L,N).
aggregate_all(sum(E),G,S) :- !, findall(E,G,L), sum_list(L,S).
aggregate_all(bag(E),G,L) :- !, findall(E,G,L).
aggregate_all(set(E),G,S) :- !, findall(E,G,L), sort(L,S).
aggregate_all(max(E,W),G,max(M,V)) :- !, findall(E-W,G,L), L = [H|T], '$agg_w'(T,H,1,M-V).
aggregate_all(min(E,W),G,min(M,V)) :- !, findall(E-W,G,L), L = [H|T], '$agg_w'(T,H,-1,M-V).
aggregate_all(max(E),G,M) :- !, findall(E,G,L), L = [H|T], '$agg_max'(T,H,M).
aggregate_all(min(E),G,M) :- !, findall(E,G,L), L = [H|T], '$agg_min'(T,H,M).
'$agg_w'([],M,_,M).
'$agg_w'([X-W|T],M0-W0,S,M) :- ( S*X > S*M0 -> '$agg_w'(T,X-W,S,M) ; '$agg_w'(T,M0-W0,S,M) ).
'$agg_max'([],M,M).
'$agg_max'([X|T],M0,M) :- M1 is max(X,M0), '$agg_max'(T,M1,M).
'$agg_min'([],M,M).
'$agg_min'([X|T],M0,M) :- M1 is min(X,M0), '$agg_min'(T,M1,M).
'$strip'(G,G,V,V) :- var(G), !.
'$strip'(M:G,G1,V0,V1) :- nonvar(G), G = V^G2, !, '$strip'(M:G2,G1,[V|V0],V1).
'$strip'(V^G,G1,V0,V1) :- !, '$strip'(G,G1,[V|V0],V1).
'$strip'(G,G,V,V).
bagof(T,G,L) :-
    '$chk_list'(L), '$strip'(G,G1,[],Ex), term_variables(T-Ex,TV), term_variables(G1,GV), '$free'(GV,TV,FV),
    ( var(G1) -> '$inst_error' ; callable(G1) -> true ; '$type_error'(callable,G1) ),
    ( FV == [] -> findall(T,G1,L0), L0 \== [], L = L0
    ; W =.. [v|FV], findall(W-T,G1,L0), L0 \== [], keysort(L0,L1), '$bag'(L1,W,L) ).
'$free'([],_,[]).
'$free'([V|Vs],T,F) :- ( '$memq'(V,T) -> F = F1 ; F = [V|F1] ), '$free'(Vs,T,F1).
'$memq'(X,[Y|T]) :- ( X == Y -> true ; '$memq'(X,T) ).
'$bag'(L0,W,L) :- L0 = [W1-T1|R], '$pick'(R,W1,Ts,Rest), '$bag1'(Rest,W1,[T1|Ts],W,L).
'$bag1'([],W1,L1,W,L) :- !, W = W1, L = L1.
'$bag1'(_,W1,L1,W,L) :- W = W1, L = L1.
'$bag1'(Rest,_,_,W,L) :- '$bag'(Rest,W,L).
'$pick'([],_,[],[]).
'$pick'([W-T|R],W1,Ts,Rest) :- ( '$variant'(W,W1) -> W = W1, Ts = [T|Ts1], '$pick'(R,W1,Ts1,Rest) ; Rest = [W-T|R1], '$pick'(R,W1,Ts,R1) ).
'$variant'(A,B) :- A == B, !.
'$variant'(A,B) :- copy_term(A,A1), copy_term(B,B1), '$numv'(A1), '$numv'(B1), A1 == B1.
'$numv'(T) :- term_variables(T,V), '$numv'(V,0).
'$numv'([],_).
'$numv'(['$VARN'(N)|T],N) :- N1 is N+1, '$numv'(T,N1).
A =@= B :- '$variant'(A,B).
A \=@= B :- \+ '$variant'(A,B).
setof(T,G,L) :- '$chk_list'(L), bagof(T,G,L0), sort(L0,L).
_^G :- call(G).

% ---- database
clause(H,B) :- '$clause'(H,B,_).
retract(C) :- '$strip_module'(C,user,M,C1), ( nonvar(C1), C1 = (H:-B) -> true ; H = C1, B = true ), ( M == user -> '$retract'(H,B) ; '$retract'(M:H,B) ).
'$retract'(H,B) :- ( var(H) -> '$inst_error' ; true ),
    '$strip_module'(H,user,_,H1), ( callable(H1), '$pred'(H,K,_), K \== dynamic, K \== undefined -> functor(H1,N,A), throw(error(permission_error(modify,static_procedure,N/A),_)) ; true ),
    '$clause'(H,B,R), '$erase'(R).
dynamic(L) :- '$each_pi'(L,'$dynamic').
'$colon'(M,G) :- call(M:G).
@(G,M) :- call(M:G).
discontiguous(_).
multifile(_).
module_transparent(_).
meta_predicate(L) :- '$strip_module'(L,user,M,S), '$meta_list'(S,M).
'$meta_list'(V,_) :- var(V), !, '$inst_error'.
'$meta_list'((A,B),M) :- !, '$meta_list'(A,M), '$meta_list'(B,M).
'$meta_list'([],_) :- !.
'$meta_list'([A|B],M) :- !, '$meta_list'(A,M), '$meta_list'(B,M).
'$meta_list'(H,M) :- '$meta'(M:H).
table(_).
'$each_pi'(L,_) :- var(L), !, '$inst_error'.
'$each_pi'([],_) :- !.
'$each_pi'([A|B],G) :- !, '$each_pi'(A,G), '$each_pi'(B,G).
'$each_pi'(M:L,G) :- ( var(L) ; L = [_|_] ; L = (_,_) ; L == [] ), !, '$each_pi'(L,'$in_mod'(M,G)).
'$each_pi'((A,B),G) :- !, '$each_pi'(A,G), '$each_pi'(B,G).
'$each_pi'(P,G) :- call(G,P).
'$in_mod'(M,G,P) :- call(G,M:P).
current_predicate(P0) :- '$strip_module'(P0,user,M,P), ( var(P) -> true ; P = _/_ -> true ; '$type_error'(predicate_indicator,P0) ), P = N/A,
    ( var(N) -> true ; atom(N) -> true ; '$type_error'(predicate_indicator,P0) ), ( var(A) -> true ; integer(A) -> true ; '$type_error'(predicate_indicator,P0) ),
    ( atom(N), integer(A) -> A >= 0, functor(H,N,A), '$pred'(M:H,K,C), K \== builtin, C > 0 ; '$preds'(M,L), member(P,L), functor(H,N,A), '$pred'(M:H,_,C), C > 0 ).
current_predicate(N,H0) :- '$strip_module'(H0,user,M,H), ( nonvar(H) -> functor(H,N,A), current_predicate(M:N/A) ; current_predicate(M:N/A), functor(H,N,A) ).
predicate_property(H0,P) :- '$strip_module'(H0,user,M,H), ( var(H) -> '$preds'(M,L), member(N/A,L), functor(H,N,A) ; true ), '$pred'(M:H,K,C), K \== undefined,
    ( '$pprop'(K,C,P) ; P = meta_predicate(S), '$get_meta'(M:H,T), atom_chars(T,Cs), functor(H,N,_), '$meta_args'(Cs,As), S =.. [N|As] ; P = exported, functor(H,N,A), '$mod_file'(M,_,Ex), memberchk(N/A,Ex) ).
'$meta_args'([],[]).
'$meta_args'([C|T],[A|R]) :- ( char_type(C,digit(D)) -> A = D ; C == (/) -> A = (//) ; A = C ), '$meta_args'(T,R).
'$pprop'(_,_,defined).
'$pprop'(builtin,_,built_in).
'$pprop'(builtin,_,static).
'$pprop'(static,_,static).
'$pprop'(dynamic,_,dynamic).
'$pprop'(K,C,number_of_clauses(C)) :- K \== builtin.

% ---- atoms
atom_concat(A,B,C) :- ( var(A) ; var(B) ), !, ( var(C) -> '$inst_error' ; true ), '$split'(C,A,B).
atom_concat(A,B,C) :- '$concat'(A,B,C).
atomic_list_concat(L,R) :- '$cat'(L,'',R).
'$cat'([],A,A).
'$cat'([X|T],A,R) :- ( var(X) -> '$inst_error' ; '$concat'(A,X,A1) ), '$cat'(T,A1,R).
atomic_list_concat(L,S,R) :- is_list(L), ground(L), !, '$cat_sep'(L,S,L1), '$cat'(L1,'',R).
atomic_list_concat(L,S,R) :- S \== '', '$split_sep'(R,S,L0), L = L0.
'$cat_sep'([],_,[]).
'$cat_sep'([X],_,[X]) :- !.
'$cat_sep'([X|T],S,[X,S|R]) :- '$cat_sep'(T,S,R).
'$split_sep'(A,S,L) :- ( sub_atom(A,B,_,E,S) -> sub_atom(A,0,B,_,X), sub_atom(A,_,E,0,Y), L = [X|T], '$split_sep'(Y,S,T) ; L = [A] ).
term_variables(T,V,E) :- term_variables(T,V0), append(V0,E,V).
subsumes_term(G,S) :- \+ \+ ( term_variables(S,V1), unify_with_occurs_check(G,S), term_variables(V1,V2), V1 == V2 ).
numbervars(T,S,E) :- term_variables(T,V), '$nv'(V,S,E).
'$nv'([],E,E).
'$nv'(['$VAR'(N)|T],N,E) :- N1 is N+1, '$nv'(T,N1,E).

% ---- strings
string_concat(A,B,C) :- ( var(A) ; var(B) ), !, ( var(C) -> '$inst_error' ; true ), '$ssplit'(C,A,B).
string_concat(A,B,C) :- '$sconcat'(A,B,C).
string_length(S,N) :- atom_length(S,N).
string_chars(S,L) :- ( nonvar(S) -> '$text'(S,T), atom_chars(T,L) ; '$text'(L,S) ).
string_codes(S,L) :- ( nonvar(S) -> '$text'(S,T), atom_codes(T,L) ; '$text'(L,S) ).
string_to_atom(S,A) :- ( nonvar(S) -> '$text_atom'(S,A) ; '$text'(A,S) ).
atom_string(A,S) :- ( nonvar(A) -> '$text'(A,T), ( var(S) -> S = T ; '$text'(S,T) ) ; '$text_atom'(S,A) ).
text_to_string(T,S) :- '$text'(T,S).
string_code(I,S,C) :- ( var(I) -> string_length(S,N), between(1,N,I), '$string_code'(I,S,C) ; '$string_code'(I,S,C) ).
get_string_code(I,S,C) :- string_length(S,N), ( I >= 1, I =< N -> '$string_code'(I,S,C) ; '$dom_error'(string_index,I) ).
term_string(T,S) :- ( nonvar(S) -> '$strparse'(S,T0,_), T = T0 ; format(string(S),'~q',[T]) ).
term_string(T,S,O) :- ( nonvar(S) -> '$strparse'(S,T0,N), T = T0, ( memberchk(variable_names(N0),O) -> N0 = N ; true ) ; with_output_to(string(S),write_term(T,[quoted(true)|O])) ).
atom_to_term(A,T,B) :- ( var(A) -> '$inst_error' ; '$strparse'(A,T0,N), T = T0, B = N ).
sformat(S,F) :- sformat(S,F,[]).
sformat(S,F,A) :- format(string(S),F,A).
atomics_to_string(L,S) :- atomic_list_concat(L,A), '$text'(A,S).
atomics_to_string(L,Sep,S) :- atomic_list_concat(L,Sep,A), '$text'(A,S).
char_type(C,T) :- ( nonvar(C) -> '$must_char'(C), char_code(C,X), '$ctype1'(T,X,char) ; '$ctype_all'(T,X), '$ctype1'(T,X,char), char_code(C,X) ).
code_type(C,T) :- ( var(C) -> '$ctype_all'(T,C), '$ctype1'(T,C,code) ; integer(C) -> '$ctype1'(T,C,code) ; '$must_char'(C), char_code(C,X), '$ctype1'(T,X,code) ).
'$ctype_all'(T,X) :- ( nonvar(T), ( T = digit(W) ; T = xdigit(W) ) -> between(0,127,X) ; between(0,1114111,X) ).
'$ctype1'(T,X,K) :- var(T), !, member(T,[alnum,alpha,csym,csymf,ascii,white,cntrl,space,end_of_line,lower,upper,punct,graph,print,period,quote,newline,digit(_),xdigit(_),lower(_),upper(_),to_lower(_),to_upper(_)]), '$ctype1'(T,X,K).
'$ctype1'(digit,X,_) :- !, X >= 0'0, X =< 0'9.
'$ctype1'(digit(W),X,_) :- !, X >= 0'0, X =< 0'9, W is X-0'0.
'$ctype1'(xdigit(W),X,_) :- !, ( X >= 0'0, X =< 0'9 -> W is X-0'0 ; X >= 0'a, X =< 0'f -> W is X-87 ; X >= 0'A, X =< 0'F, W is X-55 ).
'$ctype1'(lower(U),X,K) :- !, '$ctype'(X,lower), '$toupper'(X,Y), '$ctype_ch'(K,Y,U).
'$ctype1'(upper(L),X,K) :- !, '$ctype'(X,upper), '$tolower'(X,Y), '$ctype_ch'(K,Y,L).
'$ctype1'(to_lower(L),X,K) :- !, '$tolower'(X,Y), '$ctype_ch'(K,Y,L).
'$ctype1'(to_upper(U),X,K) :- !, '$toupper'(X,Y), '$ctype_ch'(K,Y,U).
'$ctype1'(T,X,_) :- ( atom(T) -> true ; '$dom_error'(char_type,T) ), '$ctype'(X,T).
'$ctype_ch'(code,Y,Y).
'$ctype_ch'(char,Y,C) :- char_code(C,Y).

% ---- numbers
between(L,H,X) :- '$must'(integer,L), ( H == inf -> true ; H == infinite -> true ; '$must'(integer,H) ),
    ( integer(X) -> X >= L, ( integer(H) -> X =< H ; true ) ; var(X) -> ( integer(H) -> L =< H, '$between'(L,H,X) ; '$from'(L,X) ) ; '$type_error'(integer,X) ).
'$between'(L,H,X) :- L == H, !, X = L.
'$between'(L,_,L).
'$between'(L,H,X) :- L1 is L+1, '$between'(L1,H,X).
'$from'(L,L).
'$from'(L,X) :- L1 is L+1, '$from'(L1,X).
succ(X,Y) :- var(X), !, '$must'(integer,Y), ( Y < 0 -> '$type_error'(not_less_than_zero,Y) ; Y > 0, X is Y-1 ).
succ(X,Y) :- '$must'(integer,X), ( X < 0 -> '$type_error'(not_less_than_zero,X) ; true ), ( var(Y) -> true ; '$must'(integer,Y) ), Y is X+1.
divmod(X,Y,Q,R) :- Q is X div Y, R is X mod Y.
plus(X,Y,Z) :- var(Z), !, Z is X+Y.
plus(X,Y,Z) :- var(Y), !, Y is Z-X.
plus(X,Y,Z) :- X is Z-Y.

% ---- attributed variables
'$wake'(L,G) :- '$wakeup'(L), '$goal'(G).
'$wakeup'([]).
'$wakeup'([wakeup(A,V)|T]) :- '$wake_att'(A,V), '$wakeup'(T).
'$wake_att'([],_).
'$wake_att'(att(M,A,R),V) :- '$uhook'(M,A,V), '$wake_att'(R,V).
'$uhook'(freeze,G,V) :- !, ( attvar(V) -> ( get_attr(V,freeze,G2) -> put_attr(V,freeze,'$and'(G,G2)) ; put_attr(V,freeze,G) ) ; '$run_frozen'(G) ).
'$uhook'('$susp',L,_) :- !, '$run_susp'(L).
'$uhook'(M,A,V) :- M:attr_unify_hook(A,V).
'$run_frozen'('$and'(A,B)) :- !, '$run_frozen'(A), '$run_frozen'(B).
'$run_frozen'(G) :- call(G).
'$run_susp'([]).
'$run_susp'([s(D,G)|T]) :- ( var(D) -> D = done, call(G) ; true ), '$run_susp'(T).
'$suspend'([],_,_).
'$suspend'([V|T],D,G) :- ( nonvar(V) -> true ; get_attr(V,'$susp',L) -> append(L,[s(D,G)],L1), put_attr(V,'$susp',L1) ; put_attr(V,'$susp',[s(D,G)]) ), '$suspend'(T,D,G).
put_attr(V,M,A) :- '$must'(atom,M), ( attvar(V) -> get_attrs(V,L0), '$put_att'(L0,M,A,L), '$put_attrs'(V,L) ; '$put_attrs'(V,att(M,A,[])) ).
'$put_att'([],M,A,att(M,A,[])).
'$put_att'(att(N,B,R),M,A,L) :- ( N == M -> L = att(M,A,R) ; L = att(N,B,R1), '$put_att'(R,M,A,R1) ).
get_attr(V,M,A) :- get_attrs(V,L), '$get_att'(L,M,A).
'$get_att'(att(N,B,R),M,A) :- ( N == M -> A = B ; '$get_att'(R,M,A) ).
del_attr(V,M) :- '$must'(atom,M), ( attvar(V) -> get_attrs(V,L0), '$del_att'(L0,M,L), '$put_attrs'(V,L) ; true ).
'$del_att'([],_,[]).
'$del_att'(att(N,B,R),M,L) :- ( N == M -> L = R ; L = att(N,B,R1), '$del_att'(R,M,R1) ).
put_attrs(V,L) :- '$put_attrs'(V,L).
del_attrs(V) :- ( attvar(V) -> '$put_attrs'(V,[]) ; true ).
freeze(V,G) :- '$must'(callable,G), ( nonvar(V) -> call(G) ; get_attr(V,freeze,G0) -> put_attr(V,freeze,'$and'(G0,G)) ; put_attr(V,freeze,G) ).
frozen(T,G) :- term_attvars(T,Vs), copy_term(Vs,Vs1,Gs), Vs = Vs1, '$conj'(Gs,G).
'$conj'([],true).
'$conj'([G|T],C) :- ( T == [] -> C = G ; C = (G,C1), '$conj'(T,C1) ).
dif(X,Y) :- unifiable(X,Y,U), !, ( U = [A=B|_] -> '$suspend'([A,B],_,dif(X,Y)) ; fail ).
dif(_,_).
when(C,G) :- '$must'(callable,G), '$when_ok'(C), '$when'(C,G).
'$when_ok'(C) :- var(C), !, '$inst_error'.
'$when_ok'(nonvar(_)) :- !.
'$when_ok'(ground(_)) :- !.
'$when_ok'(?=(_,_)) :- !.
'$when_ok'((A,B)) :- !, '$when_ok'(A), '$when_ok'(B).
'$when_ok'((A;B)) :- !, '$when_ok'(A), '$when_ok'(B).
'$when_ok'(C) :- '$dom_error'(when_condition,C).
'$when'(nonvar(X),G) :- ( nonvar(X) -> call(G) ; '$suspend'([X],_,'$when'(nonvar(X),G)) ).
'$when'(ground(T),G) :- term_variables(T,L), ( L = [V|_] -> '$suspend'([V],_,'$when'(ground(T),G)) ; call(G) ).
'$when'(?=(X,Y),G) :- ( ?=(X,Y) -> call(G) ; unifiable(X,Y,[A=B|_]), '$suspend'([A,B],_,'$when'(?=(X,Y),G)) ).
'$when'((A,B),G) :- '$when'(A,'$when'(B,G)).
'$when'((A;B),G) :- '$when'(A,'$when_or'(D,(A;B),G)), ( D == done -> true ; '$when'(B,'$when_or'(D,(A;B),G)) ).
'$when_or'(D,_,G) :- ( D == done -> true ; D = done, call(G) ).
copy_term(T,C,Gs) :- term_attvars(T,Vs), ( Vs == [] -> Gs = [], copy_term(T,C) ; findall(T-G,('$att_goals'(Vs,G,[]),'$del_all'(Vs)),[C-Gs]) ).
'$del_all'([]).
'$del_all'([V|T]) :- del_attrs(V), '$del_all'(T).
'$att_goals'([],L,L).
'$att_goals'([V|T],L0,L) :- ( get_attrs(V,A) -> '$att_goals'(A,V,L0,L1) ; L0 = L1 ), '$att_goals'(T,L1,L).
'$att_goals'([],_,L,L).
'$att_goals'(att(M,A,R),V,L0,L) :- '$att_goal'(M,A,V,L0,L1), !, '$att_goals'(R,V,L1,L).
'$att_goal'(freeze,G,V,L0,L) :- !, '$frozen'(G,V,L0,L).
'$att_goal'('$susp',S,_,L0,L) :- !, '$susp_goals'(S,L0,L).
'$att_goal'(M,_,V,L0,L) :- '$pred'(M:attribute_goals(_,_,_),K,_), K \== undefined, M:attribute_goals(V,L0,L), !.
'$att_goal'(M,A,V,[put_attr(V,M,A)|L],L).
'$frozen'('$and'(A,B),V,L0,L) :- !, '$frozen'(A,V,L0,L1), '$frozen'(B,V,L1,L).
'$frozen'(G,V,[freeze(V,G)|L],L).
'$susp_goals'([],L,L).
'$susp_goals'([s(D,G)|T],L0,L) :- ( D == done -> L0 = L1 ; D = done, '$susp_goal'(G,L0,L1) ), '$susp_goals'(T,L1,L).
'$susp_goal'(dif(X,Y),L0,L) :- !, unifiable(X,Y,U), ( U = [A=B] -> ( ( var(X) ; var(Y) ) -> L0 = [dif(X,Y)|L] ; L0 = [dif(A,B)|L] ) ; '$pairs_eq'(U,As,Bs), A =.. [f|As], B =.. [f|Bs], L0 = [dif(A,B)|L] ).
'$susp_goal'('$when'(C,G),[when(C1,G1)|L],L) :- !, '$when_goal'(G,C,C1,G1).
'$susp_goal'(G,[G|L],L).
'$when_goal'('$when'(B,G),A,(A,C),G1) :- !, '$when_goal'(G,B,C,G1).
'$when_goal'('$when_or'(done,C,G),_,C,G1) :- !, G1 = G.
'$when_goal'(G,C,C,G).
'$pairs_eq'([],[],[]).
'$pairs_eq'([A=B|T],[A|As],[B|Bs]) :- '$pairs_eq'(T,As,Bs).
b_setval(K,V) :- '$must'(atom,K), '$gvar'(G), put_attr(G,K,V).
b_getval(K,V) :- nb_getval(K,V).
nb_setval(K,V) :- '$nb_set'(K,V), '$gvar'(G), ( attvar(G) -> del_attr(G,K) ; true ).
nb_getval(K,V) :- '$must'(atom,K), '$gvar'(G), ( attvar(G), get_attr(G,K,V0) -> V = V0 ; '$nb_get'(K,V) ).

% ---- lists
append([],L,L).
append([H|T],L,[H|R]) :- append(T,L,R).
append(Ls,L) :- '$appendl'(Ls,L).
'$appendl'([],[]).
'$appendl'([L|Ls],R) :- append(L,R1,R), '$appendl'(Ls,R1).
member(X,[Y|T]) :- '$member'(T,X,Y).
'$member'(_,X,X).
'$member'([Y|T],X,_) :- '$member'(T,X,Y).
memberchk(X,L) :- member(X,L), !.
length(L,N) :- ( var(N) -> true ; integer(N) -> ( N < 0 -> '$dom_error'(not_less_than_zero,N) ; true ) ; '$type_error'(integer,N) ),
    '$len'(L,K,T), ( T == [] -> N = K ; integer(N) -> M is N-K, '$mklist'(M,T) ; T == N -> throw(error(resource_error(infinite_list),_)) ; '$length'(T,K,N) ).
'$length'([],N,N).
'$length'([_|T],K,N) :- K1 is K+1, '$length'(T,K1,N).
reverse(L,R) :- '$rev'(L,[],R).
'$rev'([],R,R).
'$rev'([H|T],A,R) :- '$rev'(T,[H|A],R).
nth0(I,L,E) :- integer(I), !, I >= 0, '$nth'(I,L,E).
nth0(I,L,E) :- var(I), '$nthv'(L,E,0,I).
nth1(I,L,E) :- integer(I), !, I >= 1, I0 is I-1, '$nth'(I0,L,E).
nth1(I,L,E) :- var(I), '$nthv'(L,E,1,I).
'$nth'(0,[E|_],E) :- !.
'$nth'(I,[_|T],E) :- I1 is I-1, '$nth'(I1,T,E).
'$nthv'([H|T],E,B,I) :- '$nthv'(T,H,E,B,I).
'$nthv'(_,H,H,B,B).
'$nthv'([H|T],_,E,B,I) :- B1 is B+1, '$nthv'(T,H,E,B1,I).
nth0(I,L,E,R) :- integer(I), !, I >= 0, '$nthr'(I,L,E,R).
nth0(I,L,E,R) :- var(I), '$nthrv'(L,E,R,0,I).
nth1(I,L,E,R) :- integer(I), !, I0 is I-1, nth0(I0,L,E,R).
nth1(I,L,E,R) :- nth0(I0,L,E,R), I is I0+1.
'$nthr'(0,[E|T],E,T) :- !.
'$nthr'(I,[H|T],E,[H|R]) :- I1 is I-1, '$nthr'(I1,T,E,R).
'$nthrv'([H|T],H,T,B,B).
'$nthrv'([H|T],E,[H|R],B,I) :- B1 is B+1, '$nthrv'(T,E,R,B1,I).
last([X],Y) :- !, X = Y.
last([_|T],X) :- last(T,X).
sum_list(L,S) :- '$sum'(L,0,S).
sumlist(L,S) :- '$sum'(L,0,S).
'$sum'([],S,S).
'$sum'([X|T],A,S) :- A1 is A+X, '$sum'(T,A1,S).
max_list([H|T],M) :- '$agg_max'(T,H,M).
min_list([H|T],M) :- '$agg_min'(T,H,M).
max_member(M,L) :- '$maxm'(L,M).
'$maxm'([H|T],M) :- '$maxm'(T,H,M).
'$maxm'([],M,M).
'$maxm'([H|T],A,M) :- ( H @> A -> '$maxm'(T,H,M) ; '$maxm'(T,A,M) ).
min_member(M,[H|T]) :- '$minm'(T,H,M).
'$minm'([],M,M).
'$minm'([H|T],A,M) :- ( H @< A -> '$minm'(T,H,M) ; '$minm'(T,A,M) ).
numlist(L,H,R) :- '$must'(integer,L), '$must'(integer,H), ( L > H -> R = [] ; '$numl'(L,H,R) ).
'$numl'(H,H,R) :- !, R = [H].
'$numl'(L,H,[L|T]) :- L1 is L+1, '$numl'(L1,H,T).
select(X,[X|T],T).
select(X,[H|T],[H|R]) :- select(X,T,R).
selectchk(X,L,R) :- select(X,L,R), !.
select(X,Xs,Y,Ys) :- '$select4'(Xs,X,Y,Ys).
'$select4'([X|T],X,Y,[Y|T]).
'$select4'([H|T],X,Y,[H|T2]) :- '$select4'(T,X,Y,T2).
exclude(_,[],[]).
exclude(P,[X|T],R) :- ( call(P,X) -> R = R1 ; R = [X|R1] ), exclude(P,T,R1).
include(_,[],[]).
include(P,[X|T],R) :- ( call(P,X) -> R = [X|R1] ; R = R1 ), include(P,T,R1).
partition(_,[],[],[]).
partition(P,[X|T],I,E) :- ( call(P,X) -> I = [X|I1], E = E1 ; I = I1, E = [X|E1] ), partition(P,T,I1,E1).
subtract([],_,[]).
subtract([X|T],L,R) :- ( memberchk(X,L) -> R = R1 ; R = [X|R1] ), subtract(T,L,R1).
intersection([],_,[]).
intersection([X|T],L,R) :- ( memberchk(X,L) -> R = [X|R1] ; R = R1 ), intersection(T,L,R1).
union([],L,L).
union([X|T],L,R) :- ( memberchk(X,L) -> R = R1 ; R = [X|R1] ), union(T,L,R1).
delete([],_,[]).
delete([X|T],E,R) :- ( X \= E -> R = [X|R1] ; R = R1 ), delete(T,E,R1).
permutation(L,P) :- ( is_list(L) -> true ; is_list(P) -> length(P,N), length(L,N) ; true ), '$perm'(L,P).
'$perm'([],[]).
'$perm'(L,[H|T]) :- select(H,L,R), '$perm'(R,T).
list_to_set(L,S) :- '$lts'(L,[],S).
'$lts'([],_,[]).
'$lts'([X|T],Seen,S) :- ( '$memq'(X,Seen) -> S = S1 ; S = [X|S1] ), '$lts'(T,[X|Seen],S1).
sumlist(L,A,S) :- '$sum'(L,A,S).
flatten(L,F) :- '$flat'(L,[],F0), !, F = F0.
'$flat'(V,T,[V|T]) :- var(V), !.
'$flat'([],T,T) :- !.
'$flat'([H|R],T,F) :- !, '$flat'(H,F1,F), '$flat'(R,T,F1).
'$flat'(A,T,[A|T]).
pairs_keys_values([],[],[]).
pairs_keys_values([K-V|T],[K|Ks],[V|Vs]) :- pairs_keys_values(T,Ks,Vs).
pairs_keys([],[]).
pairs_keys([K-_|T],[K|Ks]) :- pairs_keys(T,Ks).
pairs_values([],[]).
pairs_values([_-V|T],[V|Vs]) :- pairs_values(T,Vs).
maplist(G,L) :- '$ml'(L,G).
'$ml'([],_).
'$ml'([A|As],G) :- call(G,A), '$ml'(As,G).
maplist(G,L,M) :- '$ml'(L,M,G).
'$ml'([],[],_).
'$ml'([A|As],[B|Bs],G) :- call(G,A,B), '$ml'(As,Bs,G).
maplist(G,L,M,N) :- '$ml'(L,M,N,G).
'$ml'([],[],[],_).
'$ml'([A|As],[B|Bs],[C|Cs],G) :- call(G,A,B,C), '$ml'(As,Bs,Cs,G).
maplist(G,L,M,N,O) :- '$ml'(L,M,N,O,G).
'$ml'([],[],[],[],_).
'$ml'([A|As],[B|Bs],[C|Cs],[D|Ds],G) :- call(G,A,B,C,D), '$ml'(As,Bs,Cs,Ds,G).
foldl(G,L,A,B) :- '$fl'(L,G,A,B).
'$fl'([],_,A,A).
'$fl'([X|T],G,A,B) :- call(G,X,A,A1), '$fl'(T,G,A1,B).
foldl(G,L,M,A,B) :- '$fl'(L,M,G,A,B).
'$fl'([],[],_,A,A).
'$fl'([X|T],[Y|U],G,A,B) :- call(G,X,Y,A,A1), '$fl'(T,U,G,A1,B).
predsort(P,L,S) :- length(L,N), ( N == 0 -> S = [] ; '$psort'(P,N,L,_,S) ).
'$psort'(P,2,[A,B|L],L,R) :- !, call(P,D,A,B), '$psort2'(D,A,B,R).
'$psort'(_,1,[A|L],L,[A]) :- !.
'$psort'(P,N,L,E,R) :- N1 is N//2, N2 is N-N1, '$psort'(P,N1,L,L1,R1), '$psort'(P,N2,L1,E,R2), '$pmerge'(P,R1,R2,R).
'$psort2'(<,A,B,[A,B]).
'$psort2'(=,A,_,[A]).
'$psort2'(>,A,B,[B,A]).
'$pmerge'(_,[],R,R) :- !.
'$pmerge'(_,R,[],R) :- !.
'$pmerge'(P,[A|As],[B|Bs],R) :- call(P,D,A,B), '$pmerge'(D,P,A,B,As,Bs,R).
'$pmerge'(<,P,A,B,As,Bs,[A|R]) :- '$pmerge'(P,As,[B|Bs],R).
'$pmerge'(=,P,A,_,As,Bs,R) :- '$pmerge'(P,[A|As],Bs,R).
'$pmerge'(>,P,A,B,As,Bs,[B|R]) :- '$pmerge'(P,[A|As],Bs,R).

% ---- operators, flags
op(P,T,N) :- '$must'(integer,P), '$must'(atom,T), ( P >= 0, P =< 1200 -> true ; '$dom_error'(operator_priority,P) ),
    ( memberchk(T,[xfx,xfy,yfx,fy,fx,xf,yf]) -> true ; '$dom_error'(operator_specifier,T) ), '$op_list'(N,P,T).
'$op_list'(N,_,_) :- var(N), !, '$inst_error'.
'$op_list'([],P,T) :- !, '$op1'([],P,T).
'$op_list'([H|R],P,T) :- !, '$op_all'([H|R],P,T).
'$op_list'(N,P,T) :- '$op1'(N,P,T).
'$op_all'(L,_,_) :- var(L), !, '$inst_error'.
'$op_all'([],_,_) :- !.
'$op_all'([H|R],P,T) :- !, '$op1'(H,P,T), '$op_all'(R,P,T).
'$op_all'(L,_,_) :- '$type_error'(list,L).
'$op1'(N,P,T) :- '$must'(atom,N),
    ( N == (',') -> throw(error(permission_error(modify,operator,N),_)) ; true ),
    ( N == '|', ( \+ memberchk(T,[xfx,xfy,yfx]) ; P > 0, P < 1001 ) -> throw(error(permission_error(create,operator,N),_)) ; true ),
    ( ( N == [] ; N == {} ) -> throw(error(permission_error(create,operator,N),_)) ; true ),
    '$optype'(N,_,I,Po),
    ( ( T == xf ; T == yf ), I > 0, P > 0 -> throw(error(permission_error(create,operator,N),_)) ; true ),
    ( memberchk(T,[xfx,xfy,yfx]), Po > 0, P > 0 -> throw(error(permission_error(create,operator,N),_)) ; true ), '$op'(P,T,N).
current_op(P,T,N) :- ( var(P) -> true ; integer(P), P >= 0, P =< 1200 -> true ; '$dom_error'(operator_priority,P) ),
    ( var(T) -> true ; memberchk(T,[xfx,xfy,yfx,fy,fx,xf,yf]) -> true ; '$dom_error'(operator_specifier,T) ),
    ( var(N) -> true ; atom(N) -> true ; '$type_error'(atom,N) ), '$ops'(L), member(op(P,T,N),L).
current_prolog_flag(F,V) :- ( var(F) -> true ; atom(F) -> true ; '$type_error'(atom,F) ), '$flagv'(F,V).
'$flagv'(bounded,false).
'$flagv'(max_arity,65535).
'$flagv'(integer_rounding_function,toward_zero).
'$flagv'(max_tagged_integer,V) :- V is max_tagged_integer.
'$flagv'(min_tagged_integer,V) :- V is min_tagged_integer.
'$flagv'(char_conversion,V) :- '$flag'(4,N), '$nth'(N,[off,on],V).
'$flagv'(debug,off).
'$flagv'(iso,V) :- '$flag'(3,N), '$nth'(N,[false,true],V).
'$flagv'(double_quotes,V) :- '$flag'(0,N), '$nth'(N,[codes,chars,atom,string],V).
'$flagv'(unknown,V) :- '$flag'(1,N), '$nth'(N,[error,fail],V).
set_prolog_flag(F,V) :- ( ( var(F) ; var(V) ) -> '$inst_error' ; atom(F) -> true ; '$type_error'(atom,F) ), '$setflag'(F,V).
'$setflag'(double_quotes,V) :- !, ( nth0(N,[codes,chars,atom,string],V) -> '$flag'(0,N) ; '$dom_error'(flag_value,double_quotes+V) ).
'$setflag'(unknown,V) :- !, ( nth0(N,[error,fail],V) -> '$flag'(1,N) ; '$dom_error'(flag_value,unknown+V) ).
'$setflag'(char_conversion,V) :- !, ( nth0(N,[off,on],V) -> '$flag'(4,N) ; '$dom_error'(flag_value,char_conversion+V) ).
'$setflag'(iso,V) :- !, ( nth0(N,[false,true],V) -> '$flag'(3,N) ; '$dom_error'(flag_value,iso+V) ).
'$setflag'(F,V) :- ( '$flagv'(F,_) -> ( F == debug -> ( memberchk(V,[on,off]) -> true ; '$dom_error'(flag_value,F+V) ) ; throw(error(permission_error(modify,flag,F),_)) ) ; V = V, '$dom_error'(prolog_flag,F) ).

% ---- input output
open(F,M,S) :- open(F,M,S,[]).
open(F,M,S,O) :- ( ( var(F) ; var(M) ) -> '$inst_error' ; true ), '$opt_list'(O),
    ( atom(M) -> true ; '$type_error'(atom,M) ), ( var(S) -> true ; throw(error(uninstantiation_error(S),_)) ),
    ( atom(F) -> true ; '$dom_error'(source_sink,F) ), ( memberchk(M,[read,write,append]) -> true ; '$dom_error'(io_mode,M) ),
    '$oopts'(O,[],A,0,B), '$open'(F,M,S,A,B).
'$opt_list'(O) :- ( '$partial'(O) -> ( is_list(O) -> true ; '$inst_error' ) ; '$type_error'(list,O) ).
'$oopts'([],A,A,B,B).
'$oopts'([H|T],A0,A,B0,B) :- ( var(H) -> '$inst_error' ; '$oopt'(H,A0,A1,B0,B1) -> true ; '$dom_error'(stream_option,H) ), '$oopts'(T,A1,A,B1,B).
'$oopt'(alias(X),_,X,B,B) :- '$must'(atom,X).
'$oopt'(type(X),A,A,B0,B) :- '$optv'(X,[text,binary],N), B is B0 /\ \ 1 \/ N.
'$oopt'(reposition(X),A,A,B0,B) :- '$optv'(X,[false,true],N), B is B0 /\ \ 2 \/ N*2.
'$oopt'(eof_action(X),A,A,B0,B) :- '$optv'(X,[eof_code,error,reset],N), B is B0 /\ 3 \/ N*4.
'$oopt'(encoding(_),A,A,B,B).
'$oopt'(bom(_),A,A,B,B).
'$oopt'(create(_),A,A,B,B).
'$optv'(X,L,N) :- ( var(X) -> '$inst_error' ; nth0(N,L,X) -> true ).
close(S,O) :- '$opt_list'(O), '$copts'(O), close(S).
'$copts'([]).
'$copts'([H|T]) :- ( var(H) -> '$inst_error' ; H = force(X), ( var(X) -> '$inst_error' ; ( X == true ; X == false ) ) -> true ; '$dom_error'(close_option,H) ), '$copts'(T).
stream_property(S,P) :- ( var(S) -> true ; S = '$stream'(_) -> true ; '$dom_error'(stream,S) ),
    ( var(P) -> true ; atom(P), memberchk(P,[input,output]) -> true ; compound(P), functor(P,N,1), memberchk(N,[mode,alias,file_name,type,reposition,eof_action,end_of_stream,position]) -> true ; '$dom_error'(stream_property,P) ),
    ( var(S) -> '$streams'(L), member(S,L) ; true ), '$sprops'(S,Ps), member(P,Ps).
flush_output :- current_output(S), flush_output(S).
write(S,T) :- '$write'(S,T,4,1200).
writeq(S,T) :- '$write'(S,T,5,1200).
print(S,T) :- '$write'(S,T,5,1200).
writeln(T) :- write(T), nl.
writeln(S,T) :- write(S,T), nl(S).
write_canonical(T) :- write_canonical([],T).
write_canonical(S,T) :- '$write'(S,T,3,1200).
write_term(T,O) :- write_term([],T,O).
write_term(S,T,O) :- '$wopt'(O,0,F,1200,P), '$write'(S,T,F,P).
'$wopt'(L,_,_,_,_) :- var(L), !, '$inst_error'.
'$wopt'([],F,F,P,P) :- !.
'$wopt'([H|T],F0,F,P0,P) :- !, ( var(H) -> '$inst_error' ; '$wopt1'(H,F0,F1,P0,P1) -> true ; '$dom_error'(write_option,H) ), '$wopt'(T,F1,F,P1,P).
'$wopt'(L,_,_,_,_) :- '$type_error'(list,L).
'$wopt1'(quoted(B),F,G,P,P) :- '$bit'(B,1,F,G).
'$wopt1'(ignore_ops(B),F,G,P,P) :- '$bit'(B,2,F,G).
'$wopt1'(numbervars(B),F,G,P,P) :- '$bit'(B,4,F,G).
'$wopt1'(priority(N),F,F,_,N).
'$wopt1'(max_depth(_),F,F,P,P).
'$wopt1'(portray(_),F,F,P,P).
'$wopt1'(spacing(_),F,F,P,P).
'$bit'(true,N,F,G) :- G is F \/ N.
'$bit'(false,N,F,G) :- G is F /\ \ N.
put_char(C) :- ( var(C) -> '$inst_error' ; atom(C) -> '$put'(C) ; '$type_error'(character,C) ).
put_char(S,C) :- ( var(C) -> '$inst_error' ; atom(C) -> '$put'(S,C) ; '$type_error'(character,C) ).
put_code(C) :- '$must'(integer,C), '$put'(C).
put_code(S,C) :- '$must'(integer,C), '$put'(S,C).
put_byte(C) :- put_byte([],C).
put_byte(S,C) :- ( var(S) -> '$inst_error' ; var(C) -> '$inst_error' ; integer(C), C >= 0, C =< 255 -> '$put_byte'(S,C) ; '$type_error'(byte,C) ).
tab(N) :- '$tab'([],N).
tab(S,N) :- '$tab'(S,N).
get_code(C) :- '$in_code'(C), '$getc'([],C,0,0).
get_code(S,C) :- '$in_s'(S), '$in_code'(C), '$getc'(S,C,0,0).
peek_code(C) :- '$in_code'(C), '$getc'([],C,1,0).
peek_code(S,C) :- '$in_s'(S), '$in_code'(C), '$getc'(S,C,1,0).
get_char(C) :- '$in_char'(C), '$getc'([],X,0,0), '$c2c'(X,C).
get_char(S,C) :- '$in_s'(S), '$in_char'(C), '$getc'(S,X,0,0), '$c2c'(X,C).
peek_char(C) :- '$in_char'(C), '$getc'([],X,1,0), '$c2c'(X,C).
peek_char(S,C) :- '$in_s'(S), '$in_char'(C), '$getc'(S,X,1,0), '$c2c'(X,C).
get_byte(C) :- '$in_byte'(C), '$getc'([],C,0,1).
get_byte(S,C) :- '$in_s'(S), '$in_byte'(C), '$getc'(S,C,0,1).
peek_byte(C) :- '$in_byte'(C), '$getc'([],C,1,1).
peek_byte(S,C) :- '$in_s'(S), '$in_byte'(C), '$getc'(S,C,1,1).
'$in_s'(S) :- ( var(S) -> '$inst_error' ; true ).
'$in_code'(C) :- ( var(C) -> true ; integer(C) -> ( C >= -1, C =< 0x10ffff -> true ; throw(error(representation_error(in_character_code),_)) ) ; '$type_error'(integer,C) ).
'$in_char'(C) :- ( var(C) -> true ; C == end_of_file -> true ; atom(C), atom_length(C,1) -> true ; '$type_error'(in_character,C) ).
'$in_byte'(C) :- ( var(C) -> true ; integer(C), C >= -1, C =< 255 -> true ; '$type_error'(in_byte,C) ).
'$c2c'(-1,C) :- !, C = end_of_file.
'$c2c'(X,C) :- char_code(C,X).
is_stream(S) :- nonvar(S), S = '$stream'(_), catch('$sprops'(S,_),_,fail).
at_end_of_stream :- current_input(S), at_end_of_stream(S).
at_end_of_stream(S) :- '$in_s'(S), ( atom(S) -> stream_property(S1,alias(S)) ; S1 = S ), stream_property(S1,end_of_stream(E)), !, ( E == at ; E == past ), !.
at_end_of_stream(S) :- set_input(S), fail.
char_conversion(A,B) :- '$must_char'(A), '$must_char'(B), '$char_conv'(A,B).
'$must_char'(A) :- ( var(A) -> '$inst_error' ; atom(A), atom_length(A,1) -> true ; throw(error(representation_error(character),_)) ).
current_char_conversion(A,B) :- ( nonvar(A) -> '$must_char'(A), '$get_conv'(A,B) ; between(0,255,X), char_code(A,X), '$get_conv'(A,B0), B = B0 ).
read(T) :- '$read'([],T0,_,_,_,_), T = T0.
read(S,T) :- '$read'(S,T0,_,_,_,_), T = T0.
read_term(T,O) :- read_term([],T,O).
read_term(S,T,O) :- ( '$partial'(O) -> ( is_list(O) -> true ; '$inst_error' ) ; '$type_error'(list,O) ), '$read'(S,T0,N,_,Si,_), T = T0, term_variables(T0,V), '$ropt'(O,N,V,Si).
'$ropt'(L,_,_,_) :- var(L), !, '$inst_error'.
'$ropt'([],_,_,_) :- !.
'$ropt'(L,_,_,_) :- L \= [_|_], !, '$type_error'(list,L).
'$ropt'([H|T],N,V,S) :- ( var(H) -> '$inst_error' ; H = variable_names(X) -> X = N ; H = variables(X) -> X = V ; H = singletons(X) -> X = S ; true ), '$ropt'(T,N,V,S).
with_output_to(Spec,G) :- '$cap_on'(0), ( catch(G,E,true) -> true ; E = '$fail' ), '$cap_off'(A), ( nonvar(E) -> ( E == '$fail' -> fail ; throw(E) ) ; true ),
    ( Spec = atom(X) -> '$text_atom'(A,X) ; Spec = codes(X) -> atom_codes(A,X) ; Spec = codes(X,T) -> atom_codes(A,X0), append(X0,T,X) ; Spec = chars(X) -> atom_chars(A,X) ; Spec = string(X) -> X = A ; '$dom_error'(output_sink,Spec) ).
read_term_from_atom(A,T,_) :- '$parse'(A,T,_).

% ---- format
format(F) :- format(F,[]).
format(S,F,A) :- nonvar(S), ( S = atom(_) ; S = codes(_) ; S = codes(_,_) ; S = chars(_) ; S = string(_) ), !, with_output_to(S,format(F,A)).
format(S,F,A) :- current_output(O), set_output(S), ( catch(format(F,A),E,true) -> set_output(O), ( nonvar(E) -> throw(E) ; true ) ; set_output(O), fail ).
format(F,A) :- ( is_list(A) -> L = A ; L = [A] ), '$codes'(F,C), '$cap_on'(1), ( catch('$fmt'(C,L,[],0),E,true) -> true ; E = error(format(failed),_) ), '$cap_off'(T), ( nonvar(E) -> throw(E) ; write(T) ).
'$codes'(F,C) :- ( F == [] -> C = [] ; atomic(F) -> atom_codes(F,C) ; atom_codes(X,F), atom_codes(X,C) ).
'$fmt'([],A,_,_) :- !, ( A == [] -> true ; throw(error(format('too many arguments'),_)) ).
'$fmt'([0'~|T],A,P,L) :- !, '$fnum'(T,A,N,T1,A1), ( T1 = [C|T2] -> true ; throw(error(format('no directive'),_)) ), '$dir'(C,N,A1,A2,T2,P,P1,L,L1), '$fmt'(T2,A2,P1,L1).
'$fmt'([C|T],A,P,L) :- '$put'(C), '$fmt'(T,A,P,L).
'$fnum'([0'*|T],[N|A],N,T,A) :- !.
'$fnum'([0'`,C|T],A,C,T,A) :- !.
'$fnum'(T,A,N,T1,A) :- '$digs'(T,0,M,T1), ( T == T1 -> N = none ; N = M ).
'$digs'([C|T],A,N,R) :- C >= 0'0, C =< 0'9, !, B is A*10+C-0'0, '$digs'(T,B,N,R).
'$digs'(T,N,N,T).
'$def'(none,D,D) :- !.
'$def'(N,_,N).
'$dir'(0'w,_,[X|A],A,_,P,P,L,L) :- !, write(X).
'$dir'(0'p,_,[X|A],A,_,P,P,L,L) :- !, print(X).
'$dir'(0'q,_,[X|A],A,_,P,P,L,L) :- !, writeq(X).
'$dir'(0'a,_,[X|A],A,_,P,P,L,L) :- !, ( var(X) -> '$inst_error' ; write(X) ).
'$dir'(0'd,N,[X0|A],A,_,P,P,L,L) :- !, ( integer(X0) -> X = X0 ; var(X0) -> '$inst_error' ; X is X0, integer(X) -> true ; '$type_error'(integer,X0) ), '$def'(N,0,D), '$fmtd'(X,D,'').
'$dir'(0'D,N,[X|A],A,_,P,P,L,L) :- !, '$must'(integer,X), '$def'(N,0,D), '$fmtd'(X,D,',').
'$dir'(0'n,N,A,A,_,P,P,L,L) :- !, '$def'(N,1,K), '$times'(K,10).
'$dir'(0'c,N,[X|A],A,_,P,P,L,L) :- !, '$def'(N,1,K), '$times'(K,X).
'$dir'(0'r,N,[X|A],A,_,P,P,L,L) :- !, '$must'(integer,X), '$radix'(X,N,87).
'$dir'(0'R,N,[X|A],A,_,P,P,L,L) :- !, '$must'(integer,X), '$radix'(X,N,55).
'$dir'(0's,_,[X|A],A,_,P,P,L,L) :- !, '$codes'(X,C), '$puts'(C).
'$dir'(0'~,_,A,A,_,P,P,L,L) :- !, '$put'(0'~).
'$dir'(0'i,_,[_|A],A,_,P,P,L,L) :- !.
'$dir'(0'e,N,[X|A],A,_,P,P,L,L) :- !, '$def'(N,6,D), Y is float(X), '$ffloat'(Y,D,e,T), write(T).
'$dir'(0'f,N,[X|A],A,_,P,P,L,L) :- !, '$def'(N,6,D), Y is X, '$ffloat'(Y,D,f,T), write(T).
'$dir'(0'g,_,[X|A],A,_,P,P,L,L) :- !, Y is float(X), '$ffloat'(Y,6,g,T), write(T).
'$dir'(0't,N,A,A,_,P,[C-Pos|P],L,L) :- !, '$def'(N,32,C), '$pos'(Pos).
'$dir'(0'|,N,A,A,_,P,[],_,L1) :- !, '$pos'(Pos), '$def'(N,Pos,To), '$column'(P,To,L1).
'$dir'(0'+,N,A,A,_,P,[],L,L1) :- !, '$def'(N,8,K), To is L+K, '$column'(P,To,L1).
'$dir'(C,_,A,_,_,_,_,_,_) :- memberchk(C,"wpqadDcrRsiefg"), A == [], !, throw(error(format('not enough arguments'),_)).
'$dir'(C,_,_,_,_,_,_,_,_) :- char_code(X,C), throw(error(existence_error(format_directive,X),_)).
'$times'(N,_) :- N =< 0, !.
'$times'(N,C) :- '$put'(C), M is N-1, '$times'(M,C).
'$puts'([]).
'$puts'([C|T]) :- '$put'(C), '$puts'(T).
'$pos'(P) :- current_output(S), '$stream_info'(S,_,P,_,_,_).
'$column'(P,To,To1) :- '$pos'(Pos), Pad is To-Pos, ( Pad =< 0 -> To1 = Pos ; To1 = To, '$fill'(P,Pad) ).
'$fill'([],Pad) :- !, '$times'(Pad,32).
'$fill'(P,Pad) :- '$fillpad'(P,Pad).
'$radix'(X,N,_) :- N == none, !, X = X, throw(error(format('no radix'),_)).
'$radix'(X,N,B) :- ( X < 0 -> '$put'(0'-), Y is -X ; Y = X ), '$rad'(Y,N,B,[],L), '$puts'(L).
'$rad'(X,N,B,A,L) :- D is X mod N, ( D < 10 -> C is D+48 ; C is D+B ), Y is X//N, ( Y =:= 0 -> L = [C|A] ; '$rad'(Y,N,B,[C|A],L) ).
'$fmtd'(X,D,Sep) :- ( X < 0 -> '$put'(0'-), Y is -X ; Y = X ), number_codes(Y,C), length(C,N),
    ( D =:= 0 -> '$group'(C,N,Sep) ; N > D -> K is N-D, '$cut'(K,C,A,B), '$group'(A,K,Sep), '$put'(0'.), '$puts'(B) ; Z is D-N, '$puts'("0."), '$times'(Z,0'0), '$puts'(C) ).
'$group'(C,_,'') :- !, '$puts'(C).
'$group'([],_,_).
'$group'([C|T],N,S) :- '$put'(C), M is N-1, ( M > 0, M mod 3 =:= 0 -> write(S) ; true ), '$group'(T,M,S).
'$cut'(0,L,[],L) :- !.
'$cut'(N,[H|T],[H|A],B) :- M is N-1, '$cut'(M,T,A,B).

% ---- DCG
dcg_translate_rule((H,PB-->B),(H1:-Bd)) :- !, '$dcg_nt'(H,S0,S,H1), '$dcg_body'(B,S0,S1,B1), '$dcg_term'(PB,S,S1,B2), Bd = (B1,B2).
dcg_translate_rule((H-->B),(H1:-B1)) :- ( var(H) -> '$inst_error' ; true ), '$dcg_nt'(H,S0,S,H1), '$dcg_body'(B,S0,S,B1).
'$dcg_nt'(H,S0,S,H1) :- ( callable(H) -> true ; '$type_error'(callable,H) ), H =.. L, append(L,[S0,S],L1), H1 =.. L1.
'$dcg_body'(V,S0,S,phrase(V,S0,S)) :- var(V), !.
'$dcg_body'(M:G,S0,S,M:G1) :- !, '$dcg_body'(G,S0,S,G1).
'$dcg_body'((A,B),S0,S,(A1,B1)) :- !, '$dcg_body'(A,S0,S1,A1), '$dcg_body'(B,S1,S,B1).
'$dcg_body'((A;B),S0,S,(A1;B1)) :- !, '$dcg_body'(A,S0,S,A1), '$dcg_body'(B,S0,S,B1).
'$dcg_body'((A|B),S0,S,(A1;B1)) :- !, '$dcg_body'(A,S0,S,A1), '$dcg_body'(B,S0,S,B1).
'$dcg_body'((A->B),S0,S,(A1->B1)) :- !, '$dcg_body'(A,S0,S1,A1), '$dcg_body'(B,S1,S,B1).
'$dcg_body'(\+A,S0,S,(\+A1,S0=S)) :- !, '$dcg_body'(A,S0,_,A1).
'$dcg_body'(!,S0,S,(!,S0=S)) :- !.
'$dcg_body'([],S0,S,S0=S) :- !.
'$dcg_body'({G},S0,S,(G,S0=S)) :- !.
'$dcg_body'(call(G),S0,S,call(G,S0,S)) :- !.
'$dcg_body'(G,S0,S,G1) :- G =.. [call|A], !, append(A,[S0,S],A1), G1 =.. [call|A1].
'$dcg_body'(L,S0,S,G) :- is_list(L), !, '$dcg_term'(L,S0,S,G).
'$dcg_body'(L,_,_,_) :- L = [_|_], !, '$type_error'(list,L).
'$dcg_body'(N,S0,S,G) :- '$dcg_nt'(N,S0,S,G).
'$dcg_term'(L,S0,S,S0=L1) :- append(L,S,L1).
phrase(G,L) :- phrase(G,L,[]).
phrase(G,L,R) :- ( var(G) -> '$inst_error' ; callable(G) -> true ; '$type_error'(callable,G) ), '$chk_list'(L), '$chk_list'(R), '$dcg_body'(G,S0,S,B), S0 = L, S = R, call(B).

% ---- consult
:- '$dynamic'('$mod_file'/3).
:- '$dynamic'('$loaded'/2).
consult(L) :- '$strip_module'(L,user,M,L1), '$consult'(L1,M).
'$consult'(L,_) :- var(L), !, '$inst_error'.
'$consult'([],_) :- !.
'$consult'([H|T],M) :- !, '$consult'(H,M), '$consult'(T,M).
'$consult'(L,M) :- '$known_lib'(L), !, M = M.
'$consult'(F,M) :- '$file'(F,P), '$load_file'(P,M,Mod), ( Mod == M -> true ; '$mod_file'(Mod,_,Ex), '$import_all'(Ex,Mod,M) ).
'$load_file'(P,M,Mod) :- open(P,read,S), '$cur_load'(Old), '$curmod'(OldM), '$flag'(0,Dq), nb_getval('$init',I0), nb_getval('$path',P0),
    '$load_id'(_), '$curmod'(M), nb_setval('$init',[]), nb_setval('$path',P), retractall('$loaded'(P,_)), assertz('$loaded'(P,M)),
    ( catch('$load'(S,P),E,true) -> true ; true ), close(S), '$curmod'(Mod),
    '$load_id'(Old), ( nonvar(E) -> '$curmod'(OldM), '$flag'(0,Dq), nb_setval('$init',I0), nb_setval('$path',P0), throw(E) ; true ),
    nb_getval('$init',I), nb_setval('$init',[]), reverse(I,I1), '$inits'(I1),
    '$curmod'(OldM), '$flag'(0,Dq), nb_setval('$init',I0), nb_setval('$path',P0).
'$inits'([]).
'$inits'([G|T]) :- '$directive'(G,0), '$inits'(T).
[H|T] :- consult([H|T]).
ensure_loaded(F0) :- '$strip_module'(F0,user,M,F), ( '$known_lib'(F) -> true ; '$file'(F,P), '$loaded'(P,_) -> '$use'(P,M,all) ; '$consult'(F,M) ).
use_module(F0) :- '$strip_module'(F0,user,M,F), '$use_file'(F,M,all).
use_module(F0,I) :- '$strip_module'(F0,user,M,F), '$use_file'(F,M,I).
reexport(F0) :- reexport(F0,all).
reexport(F0,I) :- '$strip_module'(F0,user,M,F), '$use_file'(F,M,I), '$file'(F,P), '$loaded'(P,Mod), '$mod_file'(Mod,_,Ex0), '$exported'(I,Ex0,Ex1), retract('$mod_file'(M,Q,Ex)), append(Ex,Ex1,Ex2), assertz('$mod_file'(M,Q,Ex2)).
'$exported'(all,L,L).
'$exported'(except(X),L,R) :- subtract(L,X,R).
'$exported'([],_,[]).
'$exported'([H|T],L,[H1|R]) :- ( H = (_/A as N) -> H1 = N/A ; H1 = H ), '$exported'(T,L,R).
'$use_file'(F,_,_) :- var(F), !, '$inst_error'.
'$use_file'([],_,_) :- !.
'$use_file'([H|T],M,I) :- !, '$use_file'(H,M,I), '$use_file'(T,M,I).
'$use_file'(F,_,_) :- '$known_lib'(F), !.
'$use_file'(F,M,I) :- '$mod_file'(F,_,Ex), atom(F), \+ catch('$file'(F,_),_,fail), !, '$import_list'(I,Ex,F,M).
'$use_file'(F,M,I) :- '$file'(F,P), ( '$loaded'(P,_) -> true ; '$load_file'(P,M,_) ), '$use'(P,M,I).
'$use'(P,M,I) :- '$loaded'(P,Mod), ( '$mod_file'(Mod,P,Ex) -> '$import_list'(I,Ex,Mod,M) ; true ).
'$import_list'(all,Ex,F,M) :- !, '$import_all'(Ex,F,M).
'$import_list'(except(X),Ex,F,M) :- !, subtract(Ex,X,Ex1), '$import_all'(Ex1,F,M).
'$import_list'([],_,_,_) :- !.
'$import_list'([H|T],Ex,F,M) :- !, '$import1'(H,F,M), '$import_list'(T,Ex,F,M).
'$import_list'(X,_,_,_) :- '$type_error'(list,X).
'$import_all'([],_,_).
'$import_all'([H|T],F,M) :- '$import1'(H,F,M), '$import_all'(T,F,M).
'$import1'(op(_,_,_),_,_) :- !.
'$import1'((N/A as N1),F,M) :- !, '$import'(M,F,N,N1,A).
'$import1'(N//A0,F,M) :- !, A is A0+2, '$import'(M,F,N,N,A).
'$import1'(N/A,F,M) :- '$import'(M,F,N,N,A).
import_module(M,user) :- '$mod_file'(M,_,_).
import(P0) :- '$strip_module'(P0,user,F,N/A), '$curmod'(M), '$import'(M,F,N,N,A).
current_module(M) :- ( atom(M) -> ( memberchk(M,[user,system]) -> true ; '$mod_file'(M,_,_) -> true ; '$preds'(M,L), L \== [] ) ; member(M,[user,system]) ; '$mod_file'(M,_,_) ).
module(M) :- '$must'(atom,M), '$curmod'(M).
module_property(M,P) :- '$mod_file'(M,F,Ex), ( P = file(F) ; P = exports(Ex) ).
context_module(M) :- '$curmod'(M).
strip_module(T,M,P) :- '$strip_module'(T,user,M,P).
'$known_lib'(L) :- nonvar(L), L = library(X), atom(X), memberchk(X,[lists,apply,debug,readutil,strings,option,error,aggregate,between,system,format,charsio,terms,pairs,backcomp,edinburgh,ansi_term,tabling,prolog_stack,when,dif,gensym,random,assoc,ordsets,ugraphs,dcg_basics,yall,occurs,solution_sequences,nb_set,rbtrees,arithmetic,statistics,main,date,thread,'dcg/basics','dcg/high_order',apply_macros,lazy_lists,heaps,varnumbers,prolog_code,quasi_quotations,pio,pure_input,iso_ext,freeze,attvar,coinduction,settings,record,persistency,csv,shell,process,filesex,url,socket,optparse,listing,prolog_source,make,check,edit,threadutil,shlib,www_browser,utf8,base64,base32,md5,sha,crypto,uuid,readln,tables,portray_text,pprint,prolog_xref,wise_mappings]), \+ '$lib_file'(X,_).
'$lib_file'(X,P) :- '$libdir'(D), '$text_atom'(X,X1), atomic_list_concat([D,/,X1,'.pl'],P0), exists_file(P0), '$realpath'(P0,P).
include(F) :- '$file'(F,P), open(P,read,S), ( catch('$load'(S,P),E,true) -> true ; true ), close(S), ( nonvar(E) -> throw(E) ; true ).
'$file'(user,'/dev/stdin') :- !.
'$file'(F,_) :- var(F), !, '$inst_error'.
'$file'(library(X),P) :- '$path_name'(X,X1), '$lib_file'(X1,P), !.
'$file'(F,P) :- F \= library(_), ( atom(F) -> F1 = F ; string(F) -> '$text_atom'(F,F1) ; F = (_/_) -> '$path_name'(F,F1) ; '$type_error'(atom,F) ),
    ( nb_getval('$path',P0), P0 \== [], \+ sub_atom(F1,0,1,_,/), file_directory_name(P0,D), atomic_list_concat([D,/,F1],F2) ; F2 = F1 ),
    member(E,['','.pl','.pro','.prolog']), atom_concat(F2,E,P1), '$isfile'(P1), !, ( '$realpath'(P1,P) -> true ; P = P1 ).
'$file'(F,_) :- throw(error(existence_error(source_sink,F),_)).
'$path_name'(A/B,P) :- !, '$path_name'(A,A1), '$path_name'(B,B1), atomic_list_concat([A1,/,B1],P).
'$path_name'(A,A).
file_directory_name(F,D) :- atom_codes(F,C), ( append(X,[0'/|Y],C), \+ memberchk(0'/,Y) -> ( X == [] -> D = (/) ; atom_codes(D,X) ) ; D = '.' ).
file_base_name(F,B) :- atom_codes(F,C), ( append(_,[0'/|Y],C), \+ memberchk(0'/,Y) -> atom_codes(B,Y) ; atom_codes(B,C) ).
'$isfile'(P) :- exists_file(P), \+ catch(( open(P,read,S), peek_code(S,_), close(S), fail ),_,true).
'$load'(S,P) :- repeat, catch('$load1'(S,P,T),E,('$print_error'(E),T=x)), T == end_of_file, !.
'$load1'(S,P,T) :- '$read'(S,T,_,_,Si,L), ( T == end_of_file -> true ; '$singles'(Si,T,P,L), '$handle'(T,L) ).
'$begin_module'(M,Ex) :- '$must'(atom,M), '$must'(list,Ex), nb_getval('$path',P), retractall('$mod_file'(M,_,_)), assertz('$mod_file'(M,P,Ex)), retractall('$loaded'(P,_)), assertz('$loaded'(P,M)),
    '$curmod'(M), ( '$libdir'(D), sub_atom(P,0,_,_,D) -> '$sysmod'(M) ; true ), '$exp_ops'(Ex).
'$exp_ops'([]).
'$exp_ops'([H|T]) :- ( H = op(P,Y,N) -> op(P,Y,N) ; true ), '$exp_ops'(T).
'$singles'([],_,_,_) :- !.
'$singles'(_,(:-_),_,_) :- !.
'$singles'(Si,_,P,L) :- '$names'(Si,N), format(user_error,'Warning: ~w:~w: Singleton variables: ~w~n',[P,L,N]).
'$names'([],[]).
'$names'([N=_|T],[N|R]) :- '$names'(T,R).
'$handle'(T,L) :- '$curmod'(M), ( '$pred'(M:term_expansion(_,_),K,_), K \== undefined, catch(M:term_expansion(T,T1),_,fail) -> true ; '$pred'(term_expansion(_,_),K2,_), K2 \== undefined, catch(term_expansion(T,T1),_,fail) -> true ; T1 = T ), '$handle1'(T1,L).
'$handle1'(T,_) :- var(T), !, '$inst_error'.
'$handle1'([],_) :- !.
'$handle1'([A|B],L) :- !, '$handle1'(A,L), '$handle1'(B,L).
'$handle1'((:-module(M,Ex)),_) :- !, '$begin_module'(M,Ex).
'$handle1'((:-G),L) :- !, '$curmod'(M), ( M == user -> '$directive'(G,L) ; '$directive'(M:G,L) ).
'$handle1'((?-G),L) :- !, '$directive'(G,L).
'$handle1'((H-->B),_) :- !, dcg_translate_rule((H-->B),C), '$add'(C).
'$handle1'(C,_) :- '$add'(C).
'$directive'(G,L) :- ( catch(G,E,('$print_error'(E),E=E)) -> true ; format(user_error,'Warning: line ~w: Goal (directive) failed: ~q~n',[L,G]) ), !.
initialization(G) :- nb_getval('$init',L), nb_setval('$init',[G|L]).
initialization(G,_) :- initialization(G).
load_files(F,_) :- consult(F).
expand_term(T,T2) :- ( '$pred'(term_expansion(_,_),K,_), K \== undefined, term_expansion(T,T1) -> true ; T1 = T ), ( nonvar(T1), T1 = (_-->_) -> dcg_translate_rule(T1,T2) ; T2 = T1 ).
expand_goal(G,G).

% ---- listing
listing(S) :- '$strip_module'(S,user,M,P), '$listing'(P,M).
'$listing'(N/A,M) :- !, functor(H,N,A), ( '$pred'(M:H,dynamic,_) -> format(':- dynamic ~q.~n~n',[N/A]), ( clause(M:H,B), portray_clause((H:-B)), fail ; nl ) ; true ).
'$listing'(N,M) :- '$preds'(M,L), ( member(N/A,L), '$listing'(N/A,M), fail ; true ).
portray_clause(C) :- \+ \+ ( numbervars(C,0,_), '$pc'(C) ).
'$pc'((H:-true)) :- !, writeq(H), write('.'), nl.
'$pc'((H:-B)) :- !, writeq(H), write(' :-'), '$pb'(B,1,999), write('.'), nl.
'$pc'(H) :- writeq(H), write('.'), nl.
'$ind'(N) :- nl, K is N*4, tab(K).
'$pb'((A,B),N,_) :- !, '$pb'(A,N,999), write(','), '$pb'(B,N,1000).
'$pb'(G,N,_) :- ( G = (_;_) ; G = (_->_) ; G = (_*->_) ), !, '$ind'(N), write('(   '), '$pd'(G,N), '$ind'(N), write(')').
'$pb'(G,N,P) :- '$ind'(N), '$write'([],G,13,P).
'$pd'((A;B),N) :- !, '$pd'(A,N), '$ind'(N), write(';   '), '$pd'(B,N).
'$pd'((A->B),N) :- !, '$pi'(A,N), '$ind'(N), write('->  '), '$pi'(B,N).
'$pd'((A*->B),N) :- !, '$pi'(A,N), '$ind'(N), write('*-> '), '$pi'(B,N).
'$pd'(A,N) :- '$pi'(A,N).
'$pi'((A,B),N) :- !, '$pi'(A,N), write(','), N1 is N+1, '$pb'(B,N1,999).
'$pi'(G,N) :- ( G = (_;_) ; G = (_->_) ), !, N1 is N+1, write('(   '), '$pd'(G,N1), '$ind'(N1), write(')').
'$pi'(G,_) :- '$write'([],G,13,999).

% ---- system
statistics(K,V) :- ( K == runtime -> '$stat'(runtime,T), V = [T,0] ; K == cputime -> '$stat'(cputime,V) ; K == process_cputime -> '$stat'(cputime,V) ; ( K == walltime ; K == real_time ) -> '$stat'(walltime,T), V = [T,0] ; '$stat'(K,V) ).
time(G) :- '$stat'(inferences,I0), '$stat'(cputime,T0), ( catch(G,E,true) -> R = yes ; R = no ), '$stat'(cputime,T1), '$stat'(inferences,I1),
    T is T1-T0, I is I1-I0-5, ( T > 0 -> Li is truncate(I/T) ; Li = 0 ), format(user_error,'% ~D inferences, ~3f CPU (~D Lips)~n',[I,T,Li]), ( nonvar(E) -> throw(E) ; R == yes ).

% ---- top level
'$print_error'(E) :- flush_output, '$msg'(E), flush_output(user_error).
'$msg'(E) :- var(E), !, format(user_error,'Error: unknown~n',[]).
'$msg'('$interrupt') :- !, format(user_error,'% interrupted~n',[]).
'$msg'(error(F,C)) :- !, ( nonvar(C), C = context(P,_), P = PN/_, \+ sub_atom(PN,0,1,_,'$') -> format(user_error,'Error: ~q: ',[P]) ; format(user_error,'Error: ',[]) ), '$msgf'(F), nl(user_error).
'$msg'(E) :- format(user_error,'Error: uncaught exception: ~q~n',[E]).
'$msgf'(F) :- var(F), !, write(user_error,unknown).
'$msgf'(existence_error(procedure,P)) :- !, format(user_error,'Unknown procedure ~q',[P]).
'$msgf'(existence_error(T,P)) :- !, format(user_error,'~w `~q'' does not exist',[T,P]).
'$msgf'(type_error(T,V)) :- !, format(user_error,'Type error: `~w'' expected, found `~q''',[T,V]).
'$msgf'(domain_error(T,V)) :- !, format(user_error,'Domain error: `~w'' expected, found `~q''',[T,V]).
'$msgf'(instantiation_error) :- !, write(user_error,'Arguments are not sufficiently instantiated').
'$msgf'(evaluation_error(E)) :- !, format(user_error,'Arithmetic: evaluation error: ~q',[E]).
'$msgf'(syntax_error(E)) :- !, format(user_error,'Syntax error: ~w',[E]).
'$msgf'(resource_error(E)) :- !, format(user_error,'Resource error: ~w',[E]).
'$msgf'(permission_error(A,T,C)) :- !, format(user_error,'No permission to ~w ~w `~q''',[A,T,C]).
'$msgf'(F) :- writeq(user_error,F).
'$main'(Args) :- nb_setval('$init',[]), nb_setval('$path',[]), '$args'(Args,true,Q), ( Q == quiet -> true ; Q == halt -> halt ; format('true-prolog 0.1 (64 bit)~n',[]) ), '$top'.
'$args'([],Q,Q).
'$args'(['-q'|T],_,Q) :- !, '$args'(T,quiet,Q).
'$args'(['--iso'|T],Q0,Q) :- !, '$flag'(3,1), '$args'(T,Q0,Q).
'$args'(['-g',G|T],_,Q) :- !, ( catch(( '$parse'(G,T0,_), call(T0) ),E,('$print_error'(E),halt(2))) -> true ; format(user_error,'Warning: goal failed: ~w~n',[G]), halt(1) ), '$args'(T,quiet,Q).
'$args'(['-t',halt|T],_,Q) :- !, '$args'(T,halt,Q).
'$args'(['--'|_],Q,Q) :- !.
'$args'([F|T],Q0,Q) :- catch(consult(F),E,'$print_error'(E)), '$args'(T,Q0,Q).
'$top' :- repeat, catch('$query',E,('$print_error'(E),fail)), fail.
'$query' :- ( '$tty' -> write('?- '), flush_output ; true ), '$read'(user_input,G,N,_,_,_), ( G == end_of_file -> ( '$tty' -> nl ; true ), halt ; true ), '$run'(G,N).
'$run'(G,N) :- '$visible'(N,N1), '$choice'(C0), ( '$ask'(G,D), '$answer'(N1), ( D == det -> write('.'), nl ; '$more' ) -> true ; write('false.'), nl ), C0 = C0, flush_output.
'$ask'(G,D) :- '$choice'(B0), call(G), '$choice'(B1), ( B0 == B1 -> D = det ; D = nondet ).
'$visible'([],[]).
'$visible'([N=V|T],R) :- ( sub_atom(N,0,1,_,'_') -> R = R1 ; R = [N=V|R1] ), '$visible'(T,R1).
'$answer'(L) :- '$bound'(L,B), ( B == [] -> write(true) ; '$pr'(B) ).
'$bound'([],[]).
'$bound'([N=V|T],R) :- ( var(V) -> ( '$same'(T,V,M) -> R = [N=M|R1] ; R = R1 ) ; R = [N=V|R1] ), '$bound'(T,R1).
'$same'([N=W|T],V,M) :- ( V == W -> M = '$name'(N) ; '$same'(T,V,M) ).
'$pr'([X]) :- !, '$pr1'(X).
'$pr'([X|T]) :- '$pr1'(X), write(','), nl, '$pr'(T).
'$pr1'(N='$name'(M)) :- !, write(N), write(' = '), write(M).
'$pr1'(N=V) :- write(N), write(' = '), ( atom(V), '$optype'(V,P,I,S), P+I+S > 0 -> write('('), writeq(V), write(')') ; '$write'([],V,5,699) ).
'$more' :- ( '$tty' -> flush_output, '$line'(C), ( C == 0'; -> fail ; true ) ; write(' ;'), nl, write('...'), nl ).
'$line'(C) :- '$getc'(user_input,C,0,0), ( C == 10 -> true ; C == -1 -> true ; '$skip' ).
'$skip' :- '$getc'(user_input,C,0,0), ( C == 10 -> true ; C == -1 -> true ; '$skip' ).
:- '$system'.
:- '$meta_list'([call(0),call(1,?),call(2,?,?),call(3,?,?,?),call(4,?,?,?,?),call(5,?,?,?,?,?),call(6,?,?,?,?,?,?),call(7,?,?,?,?,?,?,?),once(0),ignore(0),not(0),forall(0,0),findall(?,0,-),findall(?,0,-,?),
   bagof(?,^,-),setof(?,^,-),aggregate_all(?,0,-),catch(0,?,0),call_cleanup(0,0),setup_call_cleanup(0,0,0),freeze(?,0),when(?,0),maplist(1,?),maplist(2,?,?),maplist(3,?,?,?),maplist(4,?,?,?,?),
   foldl(3,?,?,?),foldl(4,?,?,?,?),include(1,?,?),exclude(1,?,?),partition(1,?,?,?),predsort(3,?,?),with_output_to(?,0),time(0),phrase(//,?),phrase(//,?,?),apply(:,?),
   assert(:),asserta(:),assertz(:),retract(:),retractall(:),abolish(:),clause(:,?),dynamic(:),discontiguous(:),meta_predicate(:),initialization(0),initialization(0,?),
   current_predicate(:),current_predicate(?,:),predicate_property(:,?),listing(:),consult(:),ensure_loaded(:),use_module(:),use_module(:,?),reexport(:),reexport(:,?)],user).
:- maplist('$library',[append/3,append/2,member/2,memberchk/2,reverse/2,nth0/3,nth1/3,nth0/4,nth1/4,last/2,sum_list/2,sumlist/2,sumlist/3,max_list/2,min_list/2,
   max_member/2,min_member/2,numlist/3,select/3,selectchk/3,select/4,exclude/3,include/3,partition/4,subtract/3,intersection/3,union/3,delete/3,
   permutation/2,list_to_set/2,flatten/2,pairs_keys_values/3,pairs_keys/2,pairs_values/2,maplist/2,maplist/3,maplist/4,maplist/5,foldl/4,foldl/5,predsort/3,
   otherwise/0,time/1,plus/3,succ/2,must_be/2,type_error/2,domain_error/2,instantiation_error/1,aggregate_all/3,apply/2,sformat/3,length/2,ignore/1,portray_clause/1,listing/1]).
