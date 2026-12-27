:- module(codesio,[format_to_codes/3,open_codes_stream/2,read_from_codes/2,with_output_to_codes/2,write_to_codes/2,write_term_to_codes/3]).
:- meta_predicate with_output_to_codes(0,?).
write_to_codes(T,C) :- format(codes(C),'~w',[T]).
write_term_to_codes(T,C,O) :- with_output_to(codes(C),write_term(T,O)).
format_to_codes(F,A,C) :- format(codes(C),F,A).
with_output_to_codes(G,C) :- with_output_to(codes(C),G).
open_codes_stream(C,S) :- open_string(C,S).
read_from_codes(C,T) :- ( C == [] -> T = end_of_file ; term_to_atom(T0,C), T = T0 ).
