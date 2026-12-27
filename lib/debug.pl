:- module(debug,[assertion/1,debug/1,debug/3,debugging/0,debugging/1,debugging/2,list_debug_topics/0,nodebug/1,debug_message_context/1]).
:- meta_predicate assertion(0).
:- dynamic topic/2.
debug(T) :- retractall(topic(T,_)), assertz(topic(T,true)).
nodebug(T) :- retractall(topic(T,_)), assertz(topic(T,false)).
debugging(T) :- debugging(T,true).
debugging(T,B) :- topic(T,B).
debugging :- list_debug_topics.
list_debug_topics :- forall(topic(T,B),format(user_error,'~q ~w~n',[T,B])).
debug(T,F,A) :- ( topic(T1,true), subsumes_term(T1,T) -> format(user_error,'% ',[]), format(user_error,F,A), nl(user_error) ; true ).
debug_message_context(_).
assertion(G) :- ( \+ \+ catch(G,E,(print_message(error,E),fail)) -> G ; G = _:G1, format(user_error,'Assertion failed: ~q~n',[G1]), throw(error(assertion_failed(G),_)) ), !.
