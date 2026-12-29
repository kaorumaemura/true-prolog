CC = gcc
CFLAGS = -O2 -g -fno-gcse -falign-labels=32 -fno-crossjumping -Wall -Wno-misleading-indentation -flto=auto
SRC = src/term.c src/arith.c src/stream.c src/edit.c src/read.c src/write.c src/compile.c src/engine.c src/gc.c src/index.c src/module.c src/match.c src/cyclic.c src/table.c src/sys.c src/builtins.c src/main.c

all:
OBJ = $(SRC:src/%.c=build/%.o) build/boot.o

tpl: $(OBJ)
	$(CC) $(CFLAGS) -o $@ $(OBJ) -lgmp -lm -lpthread
# table of library predicates for autoload
lib/INDEX.pl: tpl tests/mkindex.pl $(filter-out lib/INDEX.pl,$(wildcard lib/*.pl lib/dcg/*.pl))
	./tpl -q tests/mkindex.pl -g "mk('$@')" -t halt
all: tpl lib/INDEX.pl
build/%.o: src/%.c src/tp.h | build
	$(CC) $(CFLAGS) -c $< -o $@
build/boot.c: src/boot.pl | build
	{ echo 'const char boot_pl[] = {'; od -An -v -tu1 $< | sed 's/ *\([0-9][0-9]*\)/\1,/g'; echo '0};'; } > $@
build/boot.o: build/boot.c
	$(CC) $(CFLAGS) -c $< -o $@
build:
	mkdir -p build
.PHONY: test
test: all
	tests/run.sh
