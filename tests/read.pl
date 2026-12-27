% ways of writing which are used in big programs. each line of read.in is read and written
:- open('read.in',read,S), repeat, catch(read(S,T),error(E,_),(T=err(E))), ( T==end_of_file -> ! ; writeq(T), nl, fail ), close(S).
