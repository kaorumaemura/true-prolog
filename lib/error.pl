:- module(error,[current_type/3,domain_error/2,existence_error/2,existence_error/3,instantiation_error/1,is_of_type/2,must_be/2,permission_error/3,representation_error/1,resource_error/1,syntax_error/1,type_error/2,uninstantiation_error/1,is_list_or_partial/1]).
existence_error(T,V) :- throw(error(existence_error(T,V),_)).
existence_error(T,V,In) :- throw(error(existence_error(T,V,In),_)).
permission_error(A,T,C) :- throw(error(permission_error(A,T,C),_)).
representation_error(R) :- throw(error(representation_error(R),_)).
resource_error(R) :- throw(error(resource_error(R),_)).
syntax_error(M) :- throw(error(syntax_error(M),_)).
uninstantiation_error(T) :- throw(error(uninstantiation_error(T),_)).
is_list_or_partial(L) :- '$partial'(L).
current_type(T,X,'$has_type'(T,X)) :- clause_type(T).
clause_type(T) :- member(T,[any,atom,atomic,between(_,_),boolean,callable,char,chars,code,codes,text,compound,constant,float,ground,cyclic,acyclic,integer,nonneg,positive_integer,negative_integer,nonvar,number,oneof(_),pair,proper_list,list,list(_),symbol,var,rational,string,encoding,type]).
