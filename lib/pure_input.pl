% phrase_from_file/2,3: the file is read at once
:- module(pure_input,[phrase_from_file/2,phrase_from_file/3]).
:- meta_predicate(phrase_from_file(//,?)). :- meta_predicate(phrase_from_file(//,?,?)).
phrase_from_file(G,F) :- phrase_from_file(G,F,[]).
phrase_from_file(G,F,O) :- read_file_to_codes(F,Cs,O), phrase(G,Cs).
