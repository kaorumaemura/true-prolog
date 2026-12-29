#include "tp.h"
#include <pthread.h>
#include <signal.h>
#include <sys/mman.h>
#include <sys/resource.h>
extern const char boot_pl[];
static int gargc; static char **gargv;
static void boot(void)
{
    Stream s = { .mem = (char *)boot_pl, .mlen = strlen(boot_pl), .line = 1, .used = true };
    Word add = functor(atom_s("$add"), 1), dcg = functor(atom_s("-->"), 2), tr = functor(atom_s("dcg_translate_rule"), 2);
    for (;;) {
	jmp_buf jb; M.jb = &jb; Word *h = M.H; int r;
	if (setjmp(jb)) { Buf b = { 0 }; write_term(&b, instantiate(M.ball), W_QUOTE, 1200); fprintf(stderr, "boot: line %ld: %s\n", s.line, b.s); exit(2); }
	Word t = read_term(&s); if (t == ATOM(eof)) break;
	if (TAG(t) == STR && *PTR(t) == F_neck1) r = solve(PTR(t)[1]);
	else if (TAG(t) == STR && *PTR(t) == dcg) { Word v = mkvar(); r = solve(mkstr(F_comma, mkstr(tr, t, v), mkstr(add, v))); }
	else r = solve(mkstr(add, t));
	if (r != 1) { Buf b = { 0 }; bputs(&b, ""); if (M.ball) write_term(&b, instantiate(M.ball), W_QUOTE, 1200); fprintf(stderr, "boot: line %ld: failed %s\n", s.line, b.s); exit(2); }
	M.H = h;
    }
}
static void *start(void *a)
{
    M.climit = (char *)a + (1 << 20);
    init_terms(); init_engine(); init_arith(); init_streams(); init_ops(); init_builtins(); init_table(); init_sys(); boot();
    Word l = NIL; for (int i = gargc; --i > 0;) l = mkcons(atom_s(gargv[i]), l);
    int r = solve(mkstr(functor(atom_s("$main"), 1), l)); fflush(NULL); exit(r == 1 ? 0 : 2);
}
int main(int argc, char **argv)
{
    gargc = argc; gargv = argv; pthread_t t; pthread_attr_t at; pthread_attr_init(&at);
    size_t n = (size_t)CSTACK; void *p = mmap(NULL, n, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE | MAP_STACK, -1, 0);
    if (p == MAP_FAILED || pthread_attr_setstack(&at, p, n) || pthread_create(&t, &at, start, p)) { perror("thread"); return 2; }
    sigset_t ss; sigemptyset(&ss); sigaddset(&ss, SIGTSTP); pthread_sigmask(SIG_BLOCK, &ss, NULL);	/* ^Z must stop the thread which edits the line */
    pthread_join(t, NULL); return 0;
}
