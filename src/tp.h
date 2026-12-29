/* true-prolog: common definitions */
#ifndef TP_H
#define TP_H
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
#include <setjmp.h>
#include <gmp.h>

/* ---- term: 64 bit word, low 3 bits are tag ----
   REF pointer to cell. unbound variable points to itself. always on heap
   STR pointer to functor cell, arguments follow
   LST pointer to 2 cells (head, tail)
   BOX pointer to header cell, payload follows (float, big integer, string)
   HDR functor cell or header of box */
typedef uint64_t Word;
typedef int64_t Int;
enum { REF, STR, LST, ATM, INT, BOX, MRK, HDR };
#define TAG(w)   ((unsigned)((w) & 7))
#define PTR(w)   ((Word *)((w) & ~(Word)7))
#define MK(p, t) ((Word)(p) | (t))

#define IMAX (((Int)1 << 60) - 1)
#define IMIN (-((Int)1 << 60))
#define FITS(i)   ((i) >= IMIN && (i) <= IMAX)
#define MKINT(i)  (((Word)(Int)(i) << 3) | INT)
#define IVAL(w)   ((Int)(w) >> 3)
#define MKATM(i)  (((Word)(i) << 3) | ATM)
#define AIDX(w)   ((w) >> 3)

/* header: index<<32 | size<<8 | kind<<3 | HDR */
enum { K_FUN, K_FLT, K_BIGP, K_BIGN, K_STG, K_RAT };	/* string: first word is number of bytes, then UTF-8 filled with 0.
   rational: first word is sign<<63 | size of numerator, then numerator and denominator. always reduced, denominator > 1 */
#define MKHDR(i, n, k) (((Word)(i) << 32) | ((Word)(n) << 8) | ((Word)(k) << 3) | HDR)
#define HSIZE(h) ((unsigned)(((h) >> 8) & 0xffffff))
#define HKIND(h) ((unsigned)(((h) >> 3) & 31))
#define FIDX(h)  ((unsigned)((h) >> 32))
#define MAXARITY 0xffff

/* attributed variable: cell which has pointer of tag MRK to att(Module,Value,More). it is alone on heap (never an argument
   of a structure), so REF is the only way to it. DEREF stops at the cell: result is REF, same as plain variable */
#define DEREF(w) do { while (TAG(w) == REF) { Word v_ = *(Word *)(w); if (v_ == (w) || TAG(v_) == MRK) break; (w) = v_; } } while (0)
#define IS_ATT(v) (TAG(v) == MRK && (v) >> 40)	/* v: content of cell. small numbers are temporary marks */
static inline Word deref(Word w) { DEREF(w); return w; }

typedef struct { char *s; uint32_t len, hash; Word next; } Atom;
typedef struct Pred Pred;
typedef struct { Word name; int arity; uint32_t next; Pred *pred; } Functor;
extern Atom *atoms; extern Functor *functors;
extern size_t natoms, nfunctors;

/* ---- code ---- */
typedef struct Clause {
    struct { struct Clause *next, *prev; } k[2];	/* clauses of same key, when idx is true */
    struct Clause *prev;
    struct Clause *dnext;	/* list of erased clauses which are still linked */
    Pred *pred;
    struct Record *src;		/* source term of dynamic clause */
    int ref;			/* number of clause reference, 0 = none */
    int ncode;
    /* used at every call: near the code */
    uint64_t born, died;
    Word key[2];		/* [0] first argument: 0 = variable, 1 = float or big integer, functor of compound term.
				   [1] deep key: hash of ground compound term. 0 = has variable, DK_NONE = not compound */
    struct Clause *next;
    bool idx[2], guard;		/* guard: begins with tests, see pure() of compile.c */
    Word code[];
} Clause;

enum { P_UNDEF, P_USER, P_DYN, P_CDET, P_CND, P_CODE, P_BODY, P_CALLN, P_GOAL, P_ALIAS	/* code is Pred */ };
typedef struct { Word key; Clause *c, *n; } Look;
#define LOOKS 16
typedef bool (*CFun)(Word *A);
/* nondeterministic: *st is state, first 0. 0 = fail, 1 = last, 2 = more */
typedef int (*NFun)(Word *A, Word *st);
struct Pred {
    int kind, arity;
    Word fun;
    Clause *first, *last;
    int nclauses;
    CFun c; NFun nd; Word *code;
    bool builtin, dynamic, discontiguous, defined;
    int file;			/* load id, to replace when consulted again */
    Look *look;			/* cache of static predicate */
    Clause *alive;		/* hint for first_alive */
    Clause *dead; int ndead, dlimit;
    int nvar[2], dmin;		/* number of clauses whose key is 0. dmin: make deep index when there are so many clauses */
    Word mod;			/* module, 0 = user or system */
    Pred *base;			/* predicate of module: the one of same name in user */
    Pred *lib;			/* original library predicate which user replaced */
    char *meta;			/* meta_predicate, one character for one argument */
    struct Index *index[2];	/* hash tables of key[0] and key[1]. only when nvar = 0 */
};

typedef struct Record { size_t n; Word root; int nvars; Word w[]; } Record;

typedef struct Choice {
    struct Choice *prev;
    Word *h, *e, *etop, *cp;
    Word **tr;
    void *alt;
    Pred *pred;
    uint64_t gen;
    int kind, n;
    Word a[];
} Choice;
enum { C_CLAUSE, C_CODE, C_ND, C_CATCH, C_BARRIER };

/* environment: e[0]=previous e[1]=continuation e[2]=size e[3..]=Y */
#define EH 3

typedef struct {
    Word *H, *HB, *E, *CP;
    Word **TR;
    Choice *B, *B0;
    Word *heap, *hmax, *hlim, *hreal, *stack, *smax;	/* hlim: heap = force gc, heap+1 = wake up, else same as hreal */
    bool trap;			/* the next goal of the program is given to the tracer */
    int nwk;			/* number of bindings of attributed variables which are not told yet */
    bool anyatt;
    Word **trail, **tmax;
    char *cstack, *cmax;
    uint64_t gen, inf;
    Pred *cur;			/* for context of error */
    Pred *pclause;		/* $clause/3 */
    jmp_buf *jb;
    Record *ball;
    volatile int sig;
    char *climit;		/* limit of C stack */
} Machine;
extern Machine M;
extern Word X[];
#define NX 70000

/* atoms used in C */
#define ATOMS \
 A(nil,"[]") A(dot,".") A(curly,"{}") A(minus,"-") A(plus,"+") A(comma,",") A(semi,";") A(arrow,"->") \
 A(softarrow,"*->") A(not,"\\+") A(cut,"!") A(neck,":-") A(query,"?-") A(true,"true") A(fail,"fail") A(false,"false") \
 A(eq,"=") A(star,"*") A(bar,"|") A(error,"error") A(var,"$VAR") A(eof,"end_of_file") A(call,"call") A(slash,"/") \
 A(caret,"^") A(user,"user") A(empty,"") A(lt,"<") A(gt,">") A(context,"context") A(is,"is") A(colon,":") A(lbrace,"{") \
 A(codes,"codes") A(chars,"chars") A(atom,"atom") A(on,"on") A(off,"off") A(system,"system")
enum {
#define A(n, s) I_##n,
    ATOMS
#undef A
    I_LAST
};
#define ATOM(n) MKATM(I_##n)
#define NIL ATOM(nil)

/* term.c */
Word atom_n(const char *s, size_t n);
Word atom_s(const char *s);
#define ANAME(w) (atoms[AIDX(w)].s)
#define ALEN(w)  (atoms[AIDX(w)].len)
Word functor(Word name, int arity);
#define FNAME(h) (functors[FIDX(h)].name)
#define FARITY(h) HSIZE(h)
Pred *get_pred(Word fun);
void init_terms(void);
void need(size_t n);
bool unify(Word a, Word b);
bool unify_oc(Word a, Word b);
int  compare(Word a, Word b);
void undo(Word **to);
void attbind(Word *a, Word v);
void set_cell(Word *a, Word v);	/* destructive, undone by backtracking */
void undo_cell(Word *e);
Word wake_list(void);
/* old values of cells. entry of trail is index<<3|1 */
typedef struct { Word *a; Word old; bool att; } Old;
extern Old *olds; extern size_t nolds;
static inline void bind(Word *a, Word v)
{ if (__builtin_expect(*a != MK(a, REF), 0)) { attbind(a, v); return; } *a = v; if (a < M.HB) *M.TR++ = a; }
Word mkvar(void);
Word mkcons(Word h, Word t);
bool all_distinct(Word ds, Word *out);
#ifndef CSTACK
#define CSTACK (1L << 30)
#endif
#define CSTACKSZ (CSTACK - (1L << 20))
/* cyclic.c */
extern int cyc_state; extern bool rec_cyc;
bool is_cyclic(Word t);
bool give_up(Word a, Word b);
int cyc_match(Word a, Word b, int mode);
bool cyc_vars(Word t, bool (*vf)(Word v), bool att);
void cyc_rec(Word t, bool att, size_t (*alloc)(size_t), Word *(*cell)(size_t), int *nvars);
Word cyc_factor(Word t, bool named);
int vt_new(void); void vt_free(Int i); int vt_find(Int i, Word t, bool add, bool *isnew); int vt_count(Int i);
#define PENDF (1 << 24)	/* in M.nwk: there are pending cleanups */
extern int npend; void add_pend(Word g); Word pend_goal(int i);
Word mkstr(Word fun, ...);
Word mkint(Int i);
Word mkflt(double d);
Word mkbig(mpz_t z); Word mkrat(mpq_t q);	/* q is reduced */
Word mkstg(const char *s, size_t n);
#define SLEN(w) (PTR(w)[1])
#define SPTR(w) ((char *)(PTR(w) + 2))
Word mklist(Word *w, size_t n, Word tail);
Word mkcodes(const char *s, size_t n, Word tail);
Word mkchars(const char *s, size_t n, Word tail);
Record *record(Word t, bool att);
Record *vt_term(Int i, Int k); Record **vt_val(Int i, Int k);
Record *record_tmp(Word t, bool att);	/* att: with attributes */
Word instantiate(Record *r);
Word copy_term(Word t, bool att);
Word att_vars(Word t);
void check_c(void);
Word term_vars(Word t, Word tail);
bool ground(Word t);
Int list_len(Word l);		/* -1 partial, -2 not list */
static inline bool is_flt(Word w) { return TAG(w) == BOX && HKIND(*PTR(w)) == K_FLT; }
static inline bool is_big(Word w) { return TAG(w) == BOX && (HKIND(*PTR(w)) == K_BIGP || HKIND(*PTR(w)) == K_BIGN); }
static inline bool is_rat(Word w) { return TAG(w) == BOX && HKIND(*PTR(w)) == K_RAT; }
static inline bool is_int(Word w) { return TAG(w) == INT || is_big(w); }
static inline bool is_num(Word w) { return TAG(w) == INT || (TAG(w) == BOX && HKIND(*PTR(w)) != K_STG); }
static inline bool is_var(Word w) { return TAG(w) == REF; }
static inline bool is_atom(Word w) { return TAG(w) == ATM; }
static inline bool is_stg(Word w) { return TAG(w) == BOX && HKIND(*PTR(w)) == K_STG; }
static inline bool is_atomic(Word w) { return TAG(w) == ATM || TAG(w) == INT || TAG(w) == BOX; }
static inline bool is_cmp(Word w) { return TAG(w) == STR || TAG(w) == LST; }
static inline bool is_callable(Word w) { return is_atom(w) || is_cmp(w); }
static inline double fval(Word w) { double d; memcpy(&d, PTR(w) + 1, 8); return d; }
static inline Word funof(Word w) { return TAG(w) == STR ? *PTR(w) : MKHDR(0, 0, 0); }
extern Word F_dot, F_comma, F_semi, F_arrow, F_soft, F_not, F_neck, F_neck1, F_query1, F_eq, F_minus2, F_minus1,
    F_curly, F_var, F_slash, F_caret, F_error, F_call1, F_is, F_colon;
/* errors */
_Noreturn void throw_term(Word t);
_Noreturn void err(Word formal);
_Noreturn void type_err(const char *t, Word c);
_Noreturn void dom_err(const char *t, Word c);
_Noreturn void inst_err(void);
_Noreturn void eval_err(const char *s);
_Noreturn void res_err(const char *s);
_Noreturn void perm_err(const char *a, const char *t, Word c);
_Noreturn void exist_err(const char *t, Word c);
_Noreturn void rep_err(const char *t);
_Noreturn void syntax_err(const char *s);
Word pi_of(Word fun);
/* utf8 */
int u8_get(const char *s, int *c);
int u8_put(char *s, int c);
size_t u8_len(const char *s, size_t n);

/* buffer */
typedef struct { char *s; size_t n, cap; } Buf;
void bput(Buf *b, const char *s, size_t n);
void bputs(Buf *b, const char *s);
void bputc(Buf *b, int c);	/* code point */

/* arith.c */
void init_arith(void);
Word eval(Word t);
Word ar2(int op, Word a, Word b);
Word ar1(int op, Word a);
int  num_cmp(Word a, Word b);
double num_d(Word w); void rat_parts(Word w, Word *n, Word *d); void rat_fix(Buf *b, Word w, int digits); Word parse_rat(const char *s, size_t n);
#define TESTC(c, op) ((c) == 2 ? (0 op 1) && (1 op 0) : (c) op 0)	/* result of num_cmp. nan: only =\= is true */
Word int_root(Word n, Word i, Word *rem);
int  arith_op(Word name, int arity);	/* -1 = none */
Word parse_num(const char *s, size_t n, int base);
void num_str(Buf *b, Word w);
enum { AR_ADD, AR_SUB, AR_MUL };
enum { AR1_EVAL };

/* stream.c read.c write.c */
typedef struct {
    FILE *f; Word name, alias, mode; int pb[8], npb;
    long line, pos, col; bool used, tty, eof, binary, repos, past; int eofact;	/* 0 eof_code 1 error 2 reset */
    char *mem; size_t mlen, mpos; Buf *out;
} Stream;
extern Stream streams[]; extern int cur_in, cur_out;
int  sgetc(Stream *s);
int  edit_getc(void); int edit_key(void); void edit_out(const char *p, size_t n); void edit_hist(bool on);	/* edit.c */
void sungetc(Stream *s, int c);
int  speekc(Stream *s);
void sput(Stream *s, const char *p, size_t n);
int  new_stream(void);
void init_streams(void);
extern int fl_src;	/* keep source of static clauses, for listing */
extern int fl_conv, conv_tab[256];	/* char_conversion */
Word mkstream(int i); void chk_type(Stream *s, bool binary);
Stream *out_stream(Word w); Stream *in_stream(Word w);
typedef struct { short pre, inf, post; unsigned char tpre, tinf, tpost; } OpDef;
enum { XFX, XFY, YFX, FY, FX, XF, YF };
OpDef *get_op(Word a);
void init_ops(void);
Word ops_list(void);
bool add_op(int p, Word type, Word name);
extern Word read_names, read_vars, read_single; extern long read_line;
Word read_term(Stream *s);	/* sets read_names etc. */
Word parse_string(const char *p, size_t n);
extern int fl_dq, fl_unknown, fl_occurs, fl_iso;	/* fl_iso: no extension of syntax */
enum { W_QUOTE = 1, W_IGNORE = 2, W_NUMVAR = 4, W_SPACE = 8, W_NAMES = 16 /* '$varname'(Atom) is the name */ };	/* and max_depth << 8 */
void write_term(Buf *b, Word t, int flags, int prec);
void write_atom(Buf *b, Word a, int flags);

/* compile.c */
Clause *compile_clause(Word head, Word body, bool dyn, Word mod, Word src);	/* mod: module of body */
void check_body(Word b, Word whole);

/* engine.c */
int  solve(Word goal);		/* 1 yes 0 no -1 exception in M.ball */
void init_engine(void);
/* module.c */
extern Word curmod;
void set_trap(bool on);	/* engine.c */
bool is_ctl(Word f); Word trace_body(Word b, Word mod); bool is_sysmod(Word m); void add_sysmod(Word m);
Word strip_mod(Word t, Word *m);
Pred *mpred(Word mod, Word f);
Word qualify(Word m, Word t);
Word expand_body(Word b, Word mod);
Pred *call_colon(Word g, int k);
Word wrap_control(Word g, Word mod);
void enter_alias(Pred *p, Pred *t);
/* index.c */
void erase_clause(Clause *c);
void link_clause(Pred *p, Clause *c, bool end);
void erase_all(Pred *p);
void sweep(Pred *p, Choice *b);
Clause *first_alive(Pred *p);
bool make_index(Pred *p, int v);
Clause *index_first(Pred *p, Word key);
Word deep_key(Word t);
#define MINIDX 8
/* key of call is deep when its tag is MRK */
#define DK_NONE ((Word)INT)
#define LV(k) (TAG(k) == MRK)
#define MATCH(c, k) (!(c)->key[LV(k)] || !(k) || (c)->key[LV(k)] == (k))
/* k: key[0] of call, a: first argument */
#define DEEPEN(p, k, a) do { if ((p)->nclauses >= MINIDX && TAG(k) == HDR && ((p)->index[1] || (!(p)->index[0] && !(p)->nvar[0] && make_index(p, 0) && (p)->index[1]))) { Word d_ = deep_key(a); if (d_) k = d_; } } while (0)
static inline Clause *kfirst(Pred *p, Word k)
{ return k && (LV(k) || (p->nclauses >= MINIDX && !p->nvar[0] && (p->index[0] || make_index(p, 0)))) ? index_first(p, k) : p->first; }
static inline Clause *knext(Clause *c, Word k) { int v = LV(k); return c->idx[v] && c->key[v] == k ? c->k[v].next : c->next; }
static inline Clause *skip_static(Clause *c, Word k) { while (c && !MATCH(c, k)) c = c->next; return c; }
static inline Clause *next_static(Clause *c, Word k) { int v = LV(k); return c->idx[v] && c->key[v] == k ? c->k[v].next : skip_static(c->next, k); }
static inline Clause *skip_dyn(Clause *c, Word k, uint64_t g)
{ while (c && !(MATCH(c, k) && c->born <= g && c->died > g)) c = knext(c, k); return c; }
static inline Clause *start_dyn(Pred *p, Word k, uint64_t g)
{ Clause *c = kfirst(p, k); return skip_dyn(c == p->first && p->ndead ? first_alive(p) : c, k, g); }
/* called by run() only when there are many clauses, so that its usual path has no test for deep keys. next one is put in ix_n */
Clause *ix_first(Pred *p, Word a, Word k, uint64_t gen);
Clause *ix_next(Pred *p, Clause *c, Word a, Word k, uint64_t gen);
Clause *look_miss(Pred *p, Word a, Word k, Look *s);
extern Clause *ix_n;
#define MATCH0(c, k) (!(c)->key[0] || !(k) || (c)->key[0] == (k))
static inline Clause *skip0(Clause *c, Word k) { while (c && !MATCH0(c, k)) c = c->next; return c; }
static inline Clause *dskip0(Clause *c, Word k, uint64_t g)
{ while (c && !(MATCH0(c, k) && c->born <= g && c->died > g)) c = c->idx[0] && c->key[0] == k ? c->k[0].next : c->next; return c; }
/* gc.c */
#ifndef GCMIN
#define GCMIN ((size_t)1 << 20)	/* words allocated between gc */
#endif
void gc(int arity);
void clause_garbage(Clause *c);
extern Int gc_count, gc_ms, gc_freed;
/* builtins.c */
void init_builtins(void); void init_table(void); void init_sys(void);
extern Clause **crefs;	/* clauses which have a reference */
void arith_seed(unsigned long n);
void defdet(const char *name, int ar, CFun f);
void defnd(const char *name, int ar, NFun f);
bool text_of(Word w, Buf *b);

enum op {
    HALT_, GET_XVAL, GET_YVAR, GET_YVAL, GET_CONST, GET_LIST, GET_STRUCT, GET_BOX,
    U_XVAR, U_XVAL, U_YVAR, U_YVAL, U_CONST, U_VOID, U_BOX, MOVE,
    PUT_XVAR, PUT_YVAR, PUT_YVAL, PUT_CONST, PUT_LIST, PUT_STRUCT, PUT_BOX,
    S_XVAR, S_XVAL, S_YVAR, S_YVAL, S_CONST, S_VOID, S_LIST,
    INIT_Y, ALLOC, DEALLOC, CALL, EXEC, D_EXEC, PROCEED, D_PROCEED,
    CUT_NECK, GET_LEVEL, CUT_Y, TRY_ELSE, TRUST, JUMP, SOFTCUT, FAIL_, BCALL,
    T_VAR, T_NONVAR, T_ATOM, T_INTEGER, T_ATOMIC, T_COMPOUND, T_NUMBER, T_CALLABLE, T_FLOAT,
    T_EQ, T_NEQ, C_LT, C_GT, C_LE, C_GE, C_EQ, C_NE, CI_LT, CI_GT, CI_LE, CI_GE, CI_EQ, CI_NE,
    A_ADD, A_SUB, A_MUL, A_ADDI, A_OP2, A_OP1, CATCH_, POPCATCH, NOP_,
    TRY_, GL_XX, GL_VX, GL_YY, GL_XY, GL_YX, GL_0X, PL_VV, PL_VX, U_XVAR2, U_XVAL2, S_XVAL2, MOVE2, PUT_YVAL2, GET_YVAR2, WAKE_, RESUME_, ARG_, ARG_U
};
#define OP4(o, a, b, c, d) ((Word)(o) | (Word)(a) << 16 | (Word)(b) << 28 | (Word)(c) << 40 | (Word)(d) << 52)	/* 12 bits each */
#define OP(o, a, b, c) ((Word)(o) | (Word)(a) << 16 | (Word)(b) << 32 | (Word)(c) << 48)
#endif
