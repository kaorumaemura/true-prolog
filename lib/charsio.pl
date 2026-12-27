:- module(charsio,[atom_to_chars/2,format_to_chars/3,number_to_chars/2,open_chars_stream/2,read_from_chars/2,with_output_to_chars/2,write_to_chars/2]).
:- meta_predicate with_output_to_chars(0,?).
atom_to_chars(A,C) :- format(codes(C),'~w',[A]).
number_to_chars(A,C) :- number_codes(A,C).
write_to_chars(T,C) :- format(codes(C),'~w',[T]).
format_to_chars(F,A,C) :- format(codes(C),F,A).
with_output_to_chars(G,C) :- with_output_to(codes(C),G).
open_chars_stream(C,S) :- open_string(C,S).
read_from_chars(C,T) :- ( C == [] -> T = end_of_file ; term_to_atom(T0,C), T = T0 ).
