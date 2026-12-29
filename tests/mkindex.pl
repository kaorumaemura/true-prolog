% makes lib/INDEX.pl: auto(Library,[Name/Arity,...]). it is read when an unknown procedure is called
mk(F) :- files(Fs), open(F,write,S), format(S,'% made by tests/mkindex.pl. do not edit~n',[]), all(Fs,S), close(S).
files([aggregate,ansi_term,apply,assoc,backcomp,base64,charsio,codesio,ctypes,date,debug,edinburgh,error,gensym,heaps,lists,main,nb_set,occurs,option,ordsets,pairs,prolog_code,pure_input,random,rbtrees,readutil,solution_sequences,strings,terms,trace,ugraphs,varnumbers,yall]).
all([],_).
all([L|T],S) :- atomic_list_concat(['lib/',L,'.pl'],P), open(P,read,I), read(I,(:-module(_,Ex))), close(I), pis(Ex,Ps), write_term(S,auto(L,Ps),[quoted(true)]), write(S,'.'), nl(S), all(T,S).
pis([],[]).
pis([H|T],R) :- ( H = N/A -> R = [N/A|R1] ; H = N//A0 -> A is A0+2, R = [N/A|R1] ; R = R1 ), pis(T,R1).
