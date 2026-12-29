/* atoms, functors, unify, compare, copy, errors */
#include "tp.h"
#include <stdarg.h>
Machine M;
Atom *atoms; Functor *functors;
size_t natoms, nfunctors;
static size_t capatoms, capfun;
static Word *ahash; static size_t nahash;
static uint32_t *fhash; static size_t nfhash;
Word F_dot, F_comma, F_semi, F_arrow, F_soft, F_not, F_neck, F_neck1, F_query1, F_eq, F_minus2, F_minus1,
    F_curly, F_var, F_slash, F_caret, F_error, F_call1, F_is, F_colon;

static uint32_t hash_str(const char *s, size_t n)
{ uint32_t h = 2166136261u; while (n--) h = (h ^ (unsigned char)*s++) * 16777619u; return h; }

Word atom_n(const char *s, size_t n)
{
    uint32_t h = hash_str(s, n);
    if (natoms >= nahash) {
	free(ahash); nahash = nahash ? nahash * 2 : 4096;
	ahash = calloc(nahash, 8);	/* index+1 */
	for (size_t i = 0; i < natoms; i++) { Word *b = &ahash[atoms[i].hash & (nahash - 1)]; atoms[i].next = *b; *b = i + 1; }
    }
    Word *b = &ahash[h & (nahash - 1)];
    for (Word i = *b; i; i = atoms[i - 1].next) {
	Atom *a = &atoms[i - 1];
	if (a->hash == h && a->len == n && !memcmp(a->s, s, n)) return MKATM(i - 1);
    }
    if (natoms == capatoms) atoms = realloc(atoms, (capatoms = capatoms ? capatoms * 2 : 4096) * sizeof *atoms);
    Atom *a = &atoms[natoms];
    a->s = malloc(n + 1); memcpy(a->s, s, n); a->s[n] = 0;
    a->len = n; a->hash = h; a->next = *b; *b = natoms + 1;
    return MKATM(natoms++);
}
Word atom_s(const char *s) { return atom_n(s, strlen(s)); }

Word functor(Word name, int ar)
{
    uint32_t h = (uint32_t)(AIDX(name) * 31 + ar);
    if (nfunctors >= nfhash) {
	free(fhash); nfhash = nfhash ? nfhash * 2 : 4096; fhash = calloc(nfhash, 4);
	for (size_t i = 0; i < nfunctors; i++) {
	    uint32_t *b = &fhash[(uint32_t)(AIDX(functors[i].name) * 31 + functors[i].arity) & (nfhash - 1)];
	    functors[i].next = *b; *b = i + 1; }
    }
    uint32_t *b = &fhash[h & (nfhash - 1)];
    for (uint32_t i = *b; i; i = functors[i - 1].next)
	if (functors[i - 1].name == name && functors[i - 1].arity == ar) return MKHDR(i - 1, ar, K_FUN);
    if (nfunctors == capfun) functors = realloc(functors, (capfun = capfun ? capfun * 2 : 4096) * sizeof *functors);
    functors[nfunctors] = (Functor){ name, ar, *b, NULL }; *b = nfunctors + 1;
    return MKHDR(nfunctors++, ar, K_FUN);
}
Pred *get_pred(Word f)
{
    Functor *p = &functors[FIDX(f)];
    if (!p->pred) { p->pred = calloc(1, sizeof(Pred)); p->pred->fun = f; p->pred->arity = p->arity; }
    return p->pred;
}
void init_terms(void)
{
#define A(n, s) atom_s(s);
    ATOMS
#undef A
#define F(v, a, n) v = functor(ATOM(a), n)
    F(F_dot, dot, 2); F(F_comma, comma, 2); F(F_semi, semi, 2); F(F_arrow, arrow, 2); F(F_soft, softarrow, 2);
    F(F_not, not, 1); F(F_neck, neck, 2); F(F_neck1, neck, 1); F(F_query1, query, 1); F(F_eq, eq, 2);
    F(F_minus2, minus, 2); F(F_minus1, minus, 1); F(F_curly, curly, 1); F(F_var, var, 1); F(F_slash, slash, 2);
    F(F_caret, caret, 2); F(F_error, error, 2); F(F_call1, call, 1); F(F_is, is, 2); F(F_colon, colon, 2);
}

/* ---- heap ---- */
void need(size_t n) { if (M.H + n + 4096 > M.hmax) res_err("memory"); }
void check_c(void) { char c; if (&c < M.climit) cyc_state = 0, res_err("c_stack"); }
Word mkvar(void) { need(1); Word *p = M.H++; return *p = MK(p, REF); }
Word mkcons(Word h, Word t) { need(2); Word *p = M.H; M.H += 2; p[0] = h; p[1] = t; return MK(p, LST); }
Word mkstr(Word f, ...)
{
    va_list ap; int n = FARITY(f); need(n + 1);
    Word *p = M.H; M.H += n + 1; p[0] = f;
    va_start(ap, f); for (int i = 1; i <= n; i++) p[i] = va_arg(ap, Word); va_end(ap);
    return MK(p, STR);
}
Word mkflt(double d) { need(2); Word *p = M.H; M.H += 2; p[0] = MKHDR(0, 1, K_FLT); memcpy(p + 1, &d, 8); return MK(p, BOX); }
Word mkbig(mpz_t z)
{
    if (mpz_fits_slong_p(z)) { Int i = mpz_get_si(z); if (FITS(i)) return MKINT(i); }
    size_t n = mpz_size(z); if (n > 0xffffff) res_err("memory");
    need(n + 1);
    Word *p = M.H; M.H += n + 1;
    p[0] = MKHDR(0, n, mpz_sgn(z) < 0 ? K_BIGN : K_BIGP);
    memcpy(p + 1, mpz_limbs_read(z), n * 8);
    return MK(p, BOX);
}
Word mkrat(mpq_t q)
{
    mpz_ptr a = mpq_numref(q), b = mpq_denref(q); if (!mpz_cmp_ui(b, 1)) return mkbig(a);
    size_t n = mpz_size(a), m = mpz_size(b); if (n + m + 1 > 0xffffff) res_err("memory");
    need(n + m + 2); Word *p = M.H; M.H += n + m + 2;
    p[0] = MKHDR(0, n + m + 1, K_RAT); p[1] = n | (Word)(mpz_sgn(a) < 0) << 63;
    memcpy(p + 2, mpz_limbs_read(a), n * 8); memcpy(p + 2 + n, mpz_limbs_read(b), m * 8); return MK(p, BOX);
}
Word mkstg(const char *s, size_t n)
{
    size_t k = (n + 7) / 8; if (k + 1 > 0xffffff) res_err("string_length"); need(k + 2); Word *p = M.H; M.H += k + 2;
    p[0] = MKHDR(0, k + 1, K_STG); p[1] = n; if (k) { p[k + 1] = 0; memcpy(p + 2, s, n); } return MK(p, BOX);
}
Word mkint(Int i)
{ if (FITS(i)) return MKINT(i); mpz_t z; mpz_init_set_si(z, i); Word w = mkbig(z); mpz_clear(z); return w; }
Word mklist(Word *w, size_t n, Word tail)
{
    if (!n) return tail;
    need(2 * n); Word *p = M.H; M.H += 2 * n;
    for (size_t i = 0; i < n; i++) { p[2*i] = w[i]; p[2*i+1] = i + 1 < n ? MK(p + 2*i + 2, LST) : tail; }
    return MK(p, LST);
}
static Word mktext(const char *s, size_t n, Word tail, bool codes)
{
    if (!n) return tail;
    size_t k = u8_len(s, n); need(2 * k); Word *p = M.H; M.H += 2 * k; const char *e = s + n;
    for (size_t i = 0; i < k; i++) {
	int c, l = u8_get(s, &c);
	p[2*i] = codes ? MKINT(c) : atom_n(s, l);
	p[2*i+1] = i + 1 < k ? MK(p + 2*i + 2, LST) : tail; s += l;
    }
    (void)e; return MK(p, LST);
}
Word mkcodes(const char *s, size_t n, Word t) { return mktext(s, n, t, true); }
Word mkchars(const char *s, size_t n, Word t) { return mktext(s, n, t, false); }

void undo(Word **to) { while (M.TR > to) { Word *a = *--M.TR; if ((Word)a & 1) undo_cell(a); else *a = MK(a, REF); } }

/* ---- attributed variables, destructive assignment ---- */
Old *olds; size_t nolds; static size_t capolds;
static struct { Word att, v; } *wk; static int capwk;
void undo_cell(Word *e)
{ size_t i = (Word)e >> 3; nolds = i; *olds[i].a = olds[i].att ? MK(PTR(olds[i].old), MRK) : olds[i].old; M.nwk = 0; }
void set_cell(Word *a, Word v)
{
    if (nolds == capolds) olds = realloc(olds, (capolds = capolds * 2 + 256) * sizeof *olds);
    Word o = *a; bool m = TAG(o) == MRK; olds[nolds] = (Old){ a, m ? MK(PTR(o), STR) : o, m };
    *M.TR++ = (Word *)((Word)nolds++ << 3 | 1); *a = v;
    if (M.TR > M.tmax) M.hlim = M.heap;
}
void attbind(Word *a, Word v)
{
    int n = M.nwk & (PENDF - 1);
    if (n == capwk) wk = realloc(wk, (capwk = capwk * 2 + 64) * sizeof *wk);
    wk[n].att = MK(PTR(*a), STR); wk[n].v = v; M.nwk++; set_cell(a, v);
    if (M.hlim != M.heap) M.hlim = M.heap + 1;
}
int npend; static Word *pend; static int cpend;	/* goals of setup_call_cleanup whose choice point was cut. they run at next call or failure */
void add_pend(Word g) { if (npend == cpend) pend = realloc(pend, (cpend = cpend * 2 + 16) * 8); pend[npend++] = g; M.nwk |= PENDF; if (M.hlim != M.heap) M.hlim = M.heap + 1; }
Word pend_goal(int i) { return pend[i]; }
Word wake_list(void)	/* [wakeup(Att,Value),...] */
{
    int n = M.nwk & (PENDF - 1); M.nwk = 0; if (M.hlim == M.heap + 1 && !M.trap) M.hlim = M.hreal;
    need(5 * n); Word f = functor(atom_s("wakeup"), 2), l = NIL; for (int i = n; i-- > 0;) l = mkcons(mkstr(f, wk[i].att, wk[i].v), l);
    if (npend) { int k = npend; npend = 0; need(5 * k); while (k-- > 0) l = mkcons(mkstr(f, pend[k], NIL), l); }
    return l;
}

/* ---- unify ---- */
static bool box_eq(Word a, Word b)
{ Word *p = PTR(a), *q = PTR(b); return p[0] == q[0] && !memcmp(p + 1, q + 1, HSIZE(p[0]) * 8); }
#define LONG 100000
#define DEEP(p) ((char *)&(p) < M.climit + (CSTACKSZ - (2L << 20)))	/* 2MB of C stack is used */
static bool uni(Word a, Word b)
{
    for (unsigned k = 0;; k++) {
	DEREF(a); DEREF(b);
	if (a == b) return true;
	unsigned ta = TAG(a), tb = TAG(b);
	if (ta == REF) {
	    if (tb == REF && *(Word *)a != a && *(Word *)b != b) { if (a < b) attbind((Word *)a, b); else attbind((Word *)b, a); }	/* both have attributes: older to younger */
	    else if (tb == REF && (b > a ? *(Word *)b == b : *(Word *)a != a && *(Word *)b == b)) bind((Word *)b, a); else bind((Word *)a, b);
	    return true;
	}
	if (tb == REF) { bind((Word *)b, a); return true; }
	if (ta != tb) return false;
	Word *p = PTR(a), *q = PTR(b); int n;
	switch (ta) {
	case LST: n = 2; break;
	case STR: if (*p != *q) return false; n = FARITY(*p); p++; q++; break;
	case BOX: return box_eq(a, b);
	default: return false;
	}
	if (__builtin_expect(k == LONG || DEEP(n), 0)) { check_c(); if (give_up(a, b)) return false; }
	for (; n > 1; n--, p++, q++) if (*p != *q && !uni(*p, *q)) return false;
	a = *p; b = *q;
    }
}
bool unify(Word a, Word b)
{
    bool r = uni(a, b);
    if (__builtin_expect(cyc_state, 0)) { bool c = cyc_state == 2; cyc_state = 0; if (!r && c) return !cyc_match(a, b, 0); }
    return r;
}
static Word ocv; static bool ocf(Word v) { return v != ocv; }
static bool occurs(Word v, Word t)
{
    for (unsigned k = 0;; k++) {
	DEREF(t);
	if (t == v) return true;
	Word *p = PTR(t); int n;
	if (TAG(t) == LST) n = 2; else if (TAG(t) == STR) { n = FARITY(*p); p++; } else return false;
	if (k == LONG || DEEP(n)) { check_c(); if (give_up(t, 0)) { ocv = v; return !cyc_vars(t, ocf, false); } }
	for (; n > 1; n--, p++) if (occurs(v, *p)) return true;
	t = *p;
    }
}
static bool uoc(Word a, Word b)
{
    for (unsigned k = 0;; k++) {
	DEREF(a); DEREF(b);
	if (a == b) return true;
	if (TAG(a) == REF) { if (occurs(a, b)) return false; return unify(a, b); }
	if (TAG(b) == REF) { if (occurs(b, a)) return false; return unify(a, b); }
	if (TAG(a) != TAG(b)) return false;
	Word *p = PTR(a), *q = PTR(b); int n;
	if (TAG(a) == LST) n = 2;
	else if (TAG(a) == STR) { if (*p != *q) return false; n = FARITY(*p); p++; q++; }
	else return unify(a, b);
	if (k == LONG || DEEP(n)) { check_c(); if (give_up(a, b)) return false; }
	for (; n > 1; n--) if (!uoc(*p++, *q++)) return false;
	a = *p; b = *q;
    }
}
bool unify_oc(Word a, Word b) { bool r = uoc(a, b), c = cyc_state == 2; cyc_state = 0; return r || (c && !cyc_match(a, b, 0)); }

/* ---- standard order: Var < Number < String < Atom < Compound ---- */
static int rank(Word w)
{
    switch (TAG(w)) {
    case REF: return 0; case INT: return 1; case ATM: return 3;
    case BOX: return HKIND(*PTR(w)) == K_STG ? 2 : 1; default: return 5;
    }
}
static int cmp_atom(Word a, Word b)
{
    Atom *x = &atoms[AIDX(a)], *y = &atoms[AIDX(b)];
    size_t n = x->len < y->len ? x->len : y->len; int c = memcmp(x->s, y->s, n);
    return c ? c : x->len < y->len ? -1 : x->len > y->len;
}
static int cmp(Word a, Word b)
{
    for (unsigned k = 0;; k++) {
	DEREF(a); DEREF(b);
	if (a == b) return 0;
	int ra = rank(a), rb = rank(b);
	if (ra != rb) return ra < rb ? -1 : 1;
	switch (ra) {
	case 0: return a < b ? -1 : 1;
	case 1: {
	    if (TAG(a) == INT && TAG(b) == INT) return IVAL(a) < IVAL(b) ? -1 : 1;
	    int c = num_cmp(a, b); if (c == 2) { bool x = is_flt(a) && fval(a) != fval(a), y = is_flt(b) && fval(b) != fval(b); return x && y ? 0 : x ? -1 : 1; } if (c) return c;
	    return is_flt(a) == is_flt(b) ? 0 : is_flt(a) ? -1 : 1; }
	case 3: return cmp_atom(a, b);
	case 2: { size_t x = SLEN(a), y = SLEN(b); int c = memcmp(SPTR(a), SPTR(b), x < y ? x : y); return c ? c : x < y ? -1 : x > y; }
	}
	Word fa = TAG(a) == LST ? F_dot : *PTR(a), fb = TAG(b) == LST ? F_dot : *PTR(b);
	if (fa != fb) {
	    if (FARITY(fa) != FARITY(fb)) return FARITY(fa) < FARITY(fb) ? -1 : 1;
	    return cmp_atom(FNAME(fa), FNAME(fb));
	}
	Word *p = PTR(a) + (TAG(a) == STR), *q = PTR(b) + (TAG(b) == STR);
	if (__builtin_expect(k == LONG || DEEP(fa), 0)) { check_c(); if (give_up(a, b)) return 1; }
	for (int n = FARITY(fa); n > 1; n--) { int c = cmp(*p++, *q++); if (c) return c; }
	a = *p; b = *q;
    }
}
int compare(Word a, Word b)
{
    int c = cmp(a, b);
    if (__builtin_expect(cyc_state, 0)) { bool y = cyc_state == 2; cyc_state = 0; if (y) return cyc_match(a, b, 1); }
    return c;
}

/* ---- record: term outside of heap. address is relative to w[] ---- */
static Record *R; static size_t rcap; static Word **rv, *ro; static size_t nrv, caprv;
/* cells marked during the walk and their contents */
static void unmark(void) { while (nrv) { nrv--; *rv[nrv] = ro[nrv]; } }
static void setmark(Word *p, Word m)
{
    if (nrv == caprv) { caprv = caprv ? caprv * 2 : 256; rv = realloc(rv, caprv * sizeof *rv); ro = realloc(ro, caprv * 8); }
    ro[nrv] = *p; rv[nrv++] = p; *p = m;
}
static size_t rlim = ~0UL; static jmp_buf *rjb; bool rec_cyc;	/* the last record is cyclic */
static size_t ralloc(size_t n)
{
    size_t o = R->n;
    if (o > rlim && rjb) longjmp(*rjb, 1);	/* larger than the heap: is it cyclic? */
    if (o > (size_t)1 << 29) { unmark(); free(R); R = NULL; res_err("memory"); }	/* maybe a cyclic term */
    if (o + n > rcap) { rcap = (o + n) * 2 + 64; R = realloc(R, sizeof(Record) + rcap * 8); }
    R->n += n; return o;
}
static Word *rcell(size_t i) { return &R->w[i]; }
static bool ratt;
static void rec(size_t slot, Word w)
{
    for (;;) {
	if (TAG(w) == MRK) { R->w[slot] = (w >> 3) * 8 | REF; return; }	/* cell in a term was a variable, and it is marked already */
	DEREF(w);
	Word *p = PTR(w); size_t o; int n;
	switch (TAG(w)) {
	case REF: {
	    Word v = *p;
	    if (v == w || (IS_ATT(v) && !ratt)) { R->w[slot] = slot * 8 | REF; setmark(p, (Word)slot << 3 | MRK); return; }
	    if (!IS_ATT(v)) { R->w[slot] = (v >> 3) * 8 | REF; return; }
	    o = ralloc(1); R->w[slot] = o * 8 | REF; setmark(p, (Word)o << 3 | MRK);
	    slot = o; p = PTR(v); n = 3; o = ralloc(4); R->w[slot] = o * 8 | MRK; R->w[o++] = *p++; break; }
	case LST: o = ralloc(2); R->w[slot] = o * 8 | LST; n = 2; break;
	case STR: n = FARITY(*p); o = ralloc(n + 1); R->w[slot] = o * 8 | STR; R->w[o++] = *p++; break;
	case BOX: n = HSIZE(*p) + 1; o = ralloc(n); R->w[slot] = o * 8 | BOX; memcpy(R->w + o, p, n * 8); return;
	default: R->w[slot] = w; return;
	}
	char c; if (&c < M.climit) { if (rjb) longjmp(*rjb, 1); unmark(); res_err("c_stack"); }
	for (; n > 1; n--) rec(o++, *p++);
	slot = o; w = *p;
    }
}
/* result is in work area: valid until next call */
Record *record_tmp(Word t, bool att)
{
    DEREF(t);
    if (!R) { rcap = 1024; R = malloc(sizeof(Record) + rcap * 8); }
    R->n = 0; nrv = 0; R->nvars = 0; ratt = att;
    if (TAG(t) == ATM || TAG(t) == INT) { R->root = t; return R; }
    rec_cyc = false; rlim = M.H - M.heap + 1024; jmp_buf jb; rjb = &jb;
    if (setjmp(jb)) {	/* start again */
	unmark(); R->n = 0; rjb = NULL;
	if (is_cyclic(t)) { ralloc(1); cyc_rec(t, ratt, ralloc, rcell, &R->nvars); R->root = 0; rec_cyc = true; return R; }
    }
    ralloc(1); rec(0, t); R->root = 0; R->nvars = nrv; unmark(); rjb = NULL;
    return R;
}
Record *record(Word t, bool att)
{
    record_tmp(t, att); size_t n = sizeof(Record) + R->n * 8; Record *r = memcpy(malloc(n), R, n);
    if (rcap > 1 << 20) { free(R); R = NULL; }
    return r;
}
Word instantiate(Record *r)
{
    if (!r->n) return r->root;
    need(r->n);
    Word *p = M.H, base = (Word)p; size_t n = r->n; M.H += n;
    for (size_t i = 0; i < n; i++) {
	Word w = r->w[i];
	switch (TAG(w)) {
	case REF: case STR: case LST: case BOX: case MRK: p[i] = w + base; break;
	case HDR: p[i] = w;
	    if (HKIND(w)) { size_t k = HSIZE(w); memcpy(p + i + 1, r->w + i + 1, k * 8); i += k; }
	    break;
	default: p[i] = w;
	}
    }
    return p[0];
}
Word copy_term(Word t, bool att)
{
    DEREF(t); if (is_atomic(t)) return t;
    Record *r = record_tmp(t, att); need(r->n); return instantiate(r);
}
static bool tvatt;	/* only attributed variables, and look into attributes */
static bool tvf(Word v) { if (!tvatt || IS_ATT(*PTR(v))) setmark(PTR(v), MRK); return true; }
static void tv(Word w)
{
    for (unsigned k = 0;; k++) {
	if (__builtin_expect(cyc_state == 2, 0)) return;
	DEREF(w); Word *p = PTR(w); int n;
	switch (TAG(w)) {
	case REF: {
	    Word v = *p; if (v != w && !IS_ATT(v)) return;
	    if (!tvatt) { setmark(p, MRK); return; }
	    if (v == w) return;
	    setmark(p, MRK); p = PTR(v) + 1; n = 3; break; }
	case LST: n = 2; break;
	case STR: n = FARITY(*p++); break;
	default: return;
	}
	if (__builtin_expect(k == LONG || DEEP(n), 0)) { if (give_up(w, 0)) return; char c; if (&c < M.climit) { unmark(); check_c(); } }
	for (; n > 1; n--) tv(*p++);
	w = *p;
    }
}
Word term_vars(Word t, Word tail)
{
    nrv = 0; tv(t); if (cyc_state == 2) { unmark(); cyc_vars(t, tvf, tvatt); } cyc_state = 0; size_t n = nrv; unmark();
    need(2 * n);
    return mklist((Word *)rv, n, tail);	/* address = REF */
}
Word att_vars(Word t) { tvatt = true; Word r = term_vars(t, NIL); tvatt = false; return r; }
static bool grf(Word v) { (void)v; return false; }
static bool grd(Word w)
{
    for (unsigned k = 0;; k++) {
	DEREF(w); Word *p = PTR(w); int n;
	switch (TAG(w)) { case REF: return false; case LST: n = 2; break; case STR: n = FARITY(*p++); break; default: return true; }
	if (__builtin_expect(k == LONG || DEEP(n), 0)) { check_c(); if (give_up(w, 0)) return true; }
	for (; n > 1; n--) if (!grd(*p++)) return false;
	w = *p;
    }
}
bool ground(Word w) { bool r = grd(w); if (cyc_state == 2) r = cyc_vars(w, grf, false); cyc_state = 0; return r; }
Int list_len(Word l)
{
    Int n = 0; DEREF(l); Word slow = l;
    while (TAG(l) == LST) {
	n++; l = PTR(l)[1]; DEREF(l);
	if (!(n & 1)) { slow = PTR(slow)[1]; DEREF(slow); if (slow == l && TAG(l) == LST) return -2; }
    }
    return l == NIL ? n : is_var(l) ? -1 : -2;
}

/* ---- errors ---- */
_Noreturn void throw_term(Word t) { if (M.ball) free(M.ball); M.ball = NULL; char *cl = M.climit; M.climit -= 700000; M.ball = record(t, false); M.climit = cl; longjmp(*M.jb, 1); }
Word pi_of(Word f) { Pred *p = functors[FIDX(f)].pred; if (p && p->mod) return mkstr(F_colon, p->mod, pi_of(p->base->fun)); return mkstr(F_slash, FNAME(f), MKINT(FARITY(f))); }
_Noreturn void err(Word formal)
{
    if (M.H + 100 > M.hmax) M.H = M.hmax - 100;
    Word *p = M.H; M.H += 10; Word c = MK(p + 9, REF); p[9] = c;
    if (M.cur) {
	p[0] = F_slash; p[1] = FNAME(M.cur->base ? M.cur->base->fun : M.cur->fun); p[2] = MKINT(M.cur->arity);
	p[3] = functor(ATOM(context), 2); p[4] = MK(p, STR); p[5] = c; c = MK(p + 3, STR);
    }
    p[6] = F_error; p[7] = formal; p[8] = c;
    throw_term(MK(p + 6, STR));
}
static Word e2(const char *n, const char *a, Word c) { M.hmax += 256; Word t = mkstr(functor(atom_s(n), 2), atom_s(a), c); M.hmax -= 256; return t; }
static Word e1(const char *n, const char *a) { M.hmax += 256; Word t = mkstr(functor(atom_s(n), 1), atom_s(a)); M.hmax -= 256; return t; }
_Noreturn void type_err(const char *t, Word c) { err(e2("type_error", t, c)); }
_Noreturn void dom_err(const char *t, Word c) { err(e2("domain_error", t, c)); }
_Noreturn void exist_err(const char *t, Word c) { err(e2("existence_error", t, c)); }
_Noreturn void inst_err(void) { err(atom_s("instantiation_error")); }
_Noreturn void eval_err(const char *s) { err(e1("evaluation_error", s)); }
_Noreturn void res_err(const char *s) { M.H = M.H > M.hmax - 8192 ? M.hmax - 8192 : M.H; err(e1("resource_error", s)); }
_Noreturn void rep_err(const char *s) { err(e1("representation_error", s)); }
_Noreturn void syntax_err(const char *s) { err(e1("syntax_error", s)); }
_Noreturn void perm_err(const char *a, const char *t, Word c)
{ err(mkstr(functor(atom_s("permission_error"), 3), atom_s(a), atom_s(t), c)); }

/* ---- utf8, buffer ---- */
int u8_get(const char *s, int *c)
{
    const unsigned char *p = (const unsigned char *)s;
    if (p[0] < 0x80) { *c = p[0]; return 1; }
    if (p[0] >= 0xc2 && p[0] < 0xe0 && (p[1] & 0xc0) == 0x80) { *c = (p[0] & 31) << 6 | (p[1] & 63); return 2; }
    if (p[0] >= 0xe0 && p[0] < 0xf0 && (p[1] & 0xc0) == 0x80 && (p[2] & 0xc0) == 0x80) { *c = (p[0] & 15) << 12 | (p[1] & 63) << 6 | (p[2] & 63); return 3; }
    if (p[0] >= 0xf0 && p[0] < 0xf5 && (p[1] & 0xc0) == 0x80 && (p[2] & 0xc0) == 0x80 && (p[3] & 0xc0) == 0x80) { *c = (p[0] & 7) << 18 | (p[1] & 63) << 12 | (p[2] & 63) << 6 | (p[3] & 63); return 4; }
    *c = p[0]; return 1;
}
int u8_put(char *s, int c)
{
    if (c < 0x80) { s[0] = c; return 1; }
    if (c < 0x800) { s[0] = 0xc0 | c >> 6; s[1] = 0x80 | (c & 63); return 2; }
    if (c < 0x10000) { s[0] = 0xe0 | c >> 12; s[1] = 0x80 | (c >> 6 & 63); s[2] = 0x80 | (c & 63); return 3; }
    s[0] = 0xf0 | c >> 18; s[1] = 0x80 | (c >> 12 & 63); s[2] = 0x80 | (c >> 6 & 63); s[3] = 0x80 | (c & 63); return 4;
}
size_t u8_len(const char *s, size_t n)
{ size_t k = 0; const char *e = s + n; int c; while (s < e) { s += u8_get(s, &c); k++; } return k; }
void bput(Buf *b, const char *s, size_t n)
{
    if (b->n + n + 1 > b->cap) b->s = realloc(b->s, b->cap = (b->n + n + 1) * 2 + 32);
    if (n) memcpy(b->s + b->n, s, n);
    b->n += n; b->s[b->n] = 0;
}
void bputs(Buf *b, const char *s) { bput(b, s, strlen(s)); }
void bputc(Buf *b, int c) { char t[4]; bput(b, t, u8_put(t, c)); }
