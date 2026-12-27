m :- open('/tmp/claude-1000/s/917659035552/scratchpad/exports.pl',read,S), repeat, read(S,T), ( T == end_of_file -> ! ; T = lib(L,E), findall(P,(member(P,E),P = N/A,\+ has(N,A)),Ms), length(E,X), length(Ms,Y), write(L), write(' '), write(Y/X), write(' '), print(Ms), nl, fail ).
has(N,A) :- functor(H,N,A), predicate_property(H,defined), !.
