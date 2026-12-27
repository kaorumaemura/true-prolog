% module which reexports library predicates
:- module(modlib_r,[own/1]).
:- reexport(library(pairs)).
:- reexport(library(lists),[last/2]).
own(1).
