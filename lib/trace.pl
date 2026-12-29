:- module(trace,[trace/0,notrace/0,tracing/0,debug/0,nodebug/0,spy/1,nospy/1,nospyall/0]).
% Queries are run by the interpreter below, which stops at each port. When a program calls trace, '$trap' tells the engine
% to give the next goals of the program to rest/1. '$trace_in' is yes while the interpreter runs, so that its own goals are not given
% '$trace': off, creep or leap (only spy points), used by the next query. '$trace_step': what is shown now: all, max(Depth), leap, none
:- dynamic spied/3.
trace :- nb_setval('$trace',creep), nb_setval('$trace_step',all), start.
start :- ( nb_getval('$trace_in',no) -> '$trap'(1) ; true ).
notrace :- ( spied(_,_,_) -> debug ; nodebug ).
tracing :- nb_getval('$trace',creep).
debug :- nb_setval('$trace',leap), nb_setval('$trace_step',leap), start.
nodebug :- '$trap'(0), nb_setval('$trace',off), nb_setval('$trace_step',none).
spy(S) :- specs(S,L), forall(member(M:N/A,L),( ( spied(M,N,A) -> true ; assertz(spied(M,N,A)) ), format(user_error,'% Spy point on ~q~n',[N/A]) )), ( nb_getval('$trace',off) -> debug ; true ).
nospy(S) :- specs(S,L), forall(member(M:N/A,L),( retract(spied(M,N,A)) -> format(user_error,'% No spy point on ~q~n',[N/A]) ; true )).
nospyall :- retractall(spied(_,_,_)), ( nb_getval('$trace',leap) -> nodebug ; true ).
specs(S,L) :- '$strip_module'(S,user,M,P), ( var(P) -> throw(error(instantiation_error,_)) ; P = N/A, atom(N), integer(A) -> L = [M:P]
    ; atom(P) -> findall(M:P/A,(member(M1,[M,system]),'$preds'(M1,Ps),member(P/A,Ps)),L0), sort(L0,L), ( L == [] -> throw(error(existence_error(procedure,P),_)) ; true )
    ; throw(error(type_error(predicate_indicator,P),_)) ).

top(G) :- nb_getval('$trace',T), ( T == creep -> S = all ; T == leap -> S = leap ; S = none ), nb_setval('$trace_step',S), inside(G,top).
rest(G) :- inside(G,rest).
inside(G,W) :- nb_setval('$trace_in',yes), '$trap'(0), b_setval('$trace_up',[]), '$choice'(K), inside(K,G,W).
inside(K,G,W) :- '$choice'(K1), catch(sub(G,user,1),E,passed(E,W)), '$choice'(K2), ( K1 == K2 -> '$body'(!,K), leave(W) ; leave(W) ; nb_setval('$trace_in',yes), '$trap'(0), fail ).
inside(_,_,W) :- leave(W), fail.
% one goal without control constructs, or it would be given to the tracer
passed(E,W) :- leave(W), throw(E).
leave(W) :- nb_setval('$trace_in',no), ( W == rest, \+ nb_getval('$trace',off) -> '$trap'(1) ; true ).

% go(Goal,Module,Depth,Cut): Cut is the choice point which ! goes back to
go(G,M,_,_) :- var(G), !, call(M:G).
go(M:G,_,D,C) :- atom(M), !, go(G,M,D,C).
go(true,_,_,_) :- !.
go(!,_,_,C) :- !, '$body'(!,C).
go((A,B),M,D,C) :- !, go(A,M,D,C), go(B,M,D,C).
go((A;B),M,D,C) :- !, alt(A,B,M,D,C).
go((A->B),M,D,C) :- !, ( sub(A,M,D) -> go(B,M,D,C) ).
go((A*->B),M,D,C) :- !, sub(A,M,D), go(B,M,D,C).
go(\+A,M,D,_) :- !, \+ sub(A,M,D).
go(G,M,D,_) :- ( hidden(G) -> call(M:G) ; port(G,M,D) ).
alt(I,E,M,D,C) :- nonvar(I), I = (A->B), !, ( sub(A,M,D) -> go(B,M,D,C) ; go(E,M,D,C) ).
alt(I,E,M,D,C) :- nonvar(I), I = (A*->B), !, ( sub(A,M,D) *-> go(B,M,D,C) ; go(E,M,D,C) ).
alt(A,_,M,D,C) :- go(A,M,D,C).
alt(_,B,M,D,C) :- go(B,M,D,C).
sub(G,M,D) :- body(G), !, '$choice'(C), go(G,M,D,C).
sub(G,M,_) :- call(M:G).	% this makes the error
body(G) :- var(G), !.
body((A,B)) :- !, body(A), body(B).
body((A;B)) :- !, body(A), body(B).
body((A->B)) :- !, body(A), body(B).
body((A*->B)) :- !, body(A), body(B).
body(_:G) :- !, body(G).
body(G) :- callable(G).
hidden(G) :- callable(G), functor(G,N,A), ( sub_atom(N,0,1,_,$), N \== $ -> true ; memberchk(N/A,[trace/0,notrace/0,tracing/0,debug/0,nodebug/0,spy/1,nospy/1,nospyall/0]) ).

% ---- ports
port(G,M,D) :- show('Call',G,M,D,A), ( A == fail -> failed(G,M,D) ; try(G,M,D) ).
try(G,M,D) :- nb_setval('$trace_retry',no), '$choice'(K), try(K,G,M,D).
try(K,G,M,D) :- '$choice'(K1), catch(run(G,M,D),E,raised(E,G,M,D)), '$choice'(K2), left(K1,K2,K,G,M,D).
try(_,G,M,D) :- ( nb_getval('$trace_retry',yes) -> try(G,M,D) ; failed(G,M,D) ).
left(K1,K1,K,G,M,D) :- !, show('Exit',G,M,D,A), ( A == go -> '$body'(!,K) ; again(A) ).
left(K1,_,_,G,M,D) :- show('Exit',G,M,D,A), ( A == go -> true ; A == retry -> '$body'(!,K1), again(A) ; fail ).
left(_,_,_,G,M,D) :- show('Redo',G,M,D,A), A == fail, fail.
again(A) :- ( A == retry -> nb_setval('$trace_retry',yes) ; true ), fail.
failed(G,M,D) :- show('Fail',G,M,D,A), A == retry, try(G,M,D).
raised(E,G,M,D) :- ( E == '$interrupt' -> true ; show('Exception',G,M,D,_) ), throw(E).

% ---- one call
run(G,M,D) :- D1 is D+1, ( callable(G), predicate_property(M:G,defined) -> true ; true ), kind(G,M,K), b_getval('$trace_up',S), b_setval('$trace_up',[D-(M:G)|S]), run(K,G,M,D1), b_setval('$trace_up',S).
kind(G,M,K) :- ( callable(G), functor(G,N,A), \+ '$tabled_pred'(N,A,M,_), '$pred'(M:G,K0,_) -> ( K0 == static, functor(H,N,A), \+ '$srcs'(M:H,0,_,_) -> K = system ; K = K0 ) ; K = system ).
run(static,G,M,D) :- !, findall(R,'$refs'(M:G,R),Rs), '$choice'(C), member(R,Rs), '$ref_src'(R,H,B), ( nonvar(H), H = M1:H1 -> true ; M1 = user, H1 = H ), H1 = G, go(B,M1,D,C).
run(dynamic,G,M,D) :- !, '$choice'(C), clause(M:G,B), go(B,M,D,C).
run(_,G,M,D) :- ( compound(G), functor(G,N,A), \+ memberchk(N/A,[freeze/2,when/2,at_halt/1,tnot/1,initialization/1,initialization/2]), '$get_meta'(M:G,T) -> atom_chars(T,Cs), G =.. [N|As], wrap(Cs,As,Bs,M,D), G1 =.. [N|Bs] ; G1 = G ), call(M:G1).
% goals in arguments are traced too
wrap([],[],[],_,_).
wrap([C|Cs],[A|As],[B|Bs],M,D) :- ( nonvar(A), wrap1(C,A,B,M,D) -> true ; B = A ), wrap(Cs,As,Bs,M,D).
wrap1('0',A,trace:sub(A,M,D),M,D) :- callable(A).
wrap1(^,A,B,M,D) :- ( A = V^G, nonvar(G) -> B = V^B1, wrap1(^,G,B1,M,D) ; callable(A), B = trace:sub(A,M,D) ).
wrap1(/,A,trace:nonterminal(A,M,D),M,D) :- callable(A).
wrap1(C,A,trace:closure(A,M,D),M,D) :- char_type(C,digit(W)), W > 0, W < 8, callable(A).
nonterminal(S,M,D,X,Y) :- dcg_translate_rule((x-->S),(x(X,Y):-B)), sub(B,M,D).
closure(P,M,D,A) :- add(P,M,[A],D).
closure(P,M,D,A,B) :- add(P,M,[A,B],D).
closure(P,M,D,A,B,C) :- add(P,M,[A,B,C],D).
closure(P,M,D,A,B,C,E) :- add(P,M,[A,B,C,E],D).
closure(P,M,D,A,B,C,E,F) :- add(P,M,[A,B,C,E,F],D).
closure(P,M,D,A,B,C,E,F,G) :- add(P,M,[A,B,C,E,F,G],D).
closure(P,M,D,A,B,C,E,F,G,H) :- add(P,M,[A,B,C,E,F,G,H],D).
add(P0,M0,L,D) :- '$strip_module'(M0:P0,user,M,P), ( callable(P) -> P =.. [N|As], append(As,L,Bs), G =.. [N|Bs], sub(G,M,D) ; G =.. [call,M:P|L], call(G) ).

% ---- show(Port,Goal,Module,Depth,Answer): Answer is go, fail or retry
show(P,G,M,D,A) :- nb_getval('$trace_step',S), ( shown(S,G,M,D) -> ask(P,G,M,D,A) ; A = go ).
shown(all,_,_,_).
shown(max(N),_,_,D) :- D =< N.
shown(leap,G,M,_) :- callable(G), functor(G,N,A), ( spied(M,N,A) -> true ; spied(system,N,A) ).
ask(P,G,M,D,A) :- ask(P,G,M,D,12,A).
ask(P,G,M,D,Max,A) :- flush_output(user_output), format(user_error,'   ~w: ',[P]), goal(D-(M:G),Max),
    ( '$tty' -> write(user_error,' ? '), flush_output(user_error), '$ask_key'(C), ( command(C,P,D,A0) -> A = A0 ; C == 0'w -> ask(P,G,M,D,0,A) ; ( C == 0'g -> parents ; help ), ask(P,G,M,D,A) ) ; nl(user_error), A = go ).
goal(D-(M:G),Max) :- ( M == user -> G1 = G ; G1 = M:G ), format(user_error,'(~d) ',[D]), \+ \+ write_term(user_error,G1,[quoted(true),numbervars(true),max_depth(Max),priority(999)]).
% the goals which called this one. the nearest is the last
parents :- b_getval('$trace_up',S), ( S == [] -> write(user_error,'     no parent goals'), nl(user_error) ; parents(S,20) ).
parents([],_) :- !.
parents(S,0) :- !, length(S,N), format(user_error,'     ... ~d more~n',[N]).
parents([X|S],N) :- N1 is N-1, parents(S,N1), write(user_error,'     '), goal(X,12), nl(user_error).
command(10,_,_,go) :- nb_setval('$trace_step',all).
command(32,_,_,go) :- nb_setval('$trace_step',all).
command(0'c,_,_,go) :- nb_setval('$trace_step',all).
command(0's,P,D,go) :- ( memberchk(P,['Call','Redo']) -> nb_setval('$trace_step',max(D)) ; nb_setval('$trace_step',all) ).
command(0'l,_,_,go) :- nb_setval('$trace_step',leap).
command(0'n,_,_,go) :- nodebug.
command(-1,_,_,go) :- nl(user_error), nodebug.
command(0'r,P,_,retry) :- memberchk(P,['Exit','Fail']), nb_setval('$trace_step',all).
command(0'f,P,_,fail) :- memberchk(P,['Call','Exit']), nb_setval('$trace_step',all).
command(0'a,_,_,_) :- throw('$interrupt').
help :- write(user_error,'   Enter: next            s: skip to the end of this goal\n   l: to next spy point   n: no more tracing\n   r: retry (Exit, Fail)  f: fail (Call, Exit)\n   g: parent goals        w: write all of this goal\n   a: abort\n').
