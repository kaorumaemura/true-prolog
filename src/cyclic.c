/* cyclic terms. the usual routines run without any check of cycles. when a walk is suspiciously long they give up
   and set cyc_found, then the slow routines here do it again with a table of visited cells.
   also: table of variants ('$vt_*'), base of tabling and distinct/1 */
#include "tp.h"
int cyc_state;	/* of the operation which is running. 0: not checked, 1: checked and no cycle, 2: cyclic */
/* map from address to value */
typedef struct { Word *k, *v; size_t n, cap; } Map;
static Word *slot(Map *m, Word key, bool *isnew)
{
    if (m->n * 2 >= m->cap) {
	Map o = *m; m->cap = o.cap ? o.cap * 2 : 1024; m->k = calloc(m->cap, 8); m->v = malloc(m->cap * 8);
	for (size_t i = 0; i < o.cap; i++) if (o.k[i]) { size_t h = (o.k[i] >> 3) * 0x9e3779b97f4a7c15UL >> 20 & (m->cap - 1); while (m->k[h]) h = (h + 1) & (m->cap - 1); m->k[h] = o.k[i]; m->v[h] = o.v[i]; }
	free(o.k); free(o.v);
    }
    size_t h = (key >> 3) * 0x9e3779b97f4a7c15UL >> 20 & (m->cap - 1); while (m->k[h] && m->k[h] != key) h = (h + 1) & (m->cap - 1);
    *isnew = !m->k[h]; if (*isnew) { m->k[h] = key; m->n++; } return &m->v[h];
}
static void mfree(Map *m) { free(m->k); free(m->v); *m = (Map){ 0 }; }
typedef struct { Word *w; size_t n, cap; } Stk;
static void push(Stk *s, Word w) { if (s->n == s->cap) s->w = realloc(s->w, (s->cap = s->cap * 2 + 256) * 8); s->w[s->n++] = w; }
static Word *cargs(Word t, int *n) { if (TAG(t) == LST) { *n = 2; return PTR(t); } *n = FARITY(*PTR(t)); return PTR(t) + 1; }
/* walk of a tree. budget is over: maybe cyclic */
static bool small(Word t, Int *budget, int depth)
{
    for (;;) {
	DEREF(t); if (!is_cmp(t)) return true;
	int n; Word *p = cargs(t, &n); if ((*budget -= n) < 0 || depth > 100000) return false;
	for (; n > 1; n--) if (!small(*p++, budget, depth + 1)) return false;
	t = *p;
    }
}
bool is_cyclic(Word t)
{
    Int budget = M.H - M.heap + 1024;	/* a tree is not larger than the heap */ DEREF(t); if (!is_cmp(t) || small(t, &budget, 0)) return false;
    Map m = { 0 }; Stk s = { 0 }; bool nw, r = false; *slot(&m, t, &nw) = 1; push(&s, t); push(&s, 0);	/* 1: on path, 2: finished */
    while (s.n) {
	Word x = s.w[s.n - 2], i = s.w[s.n - 1]; int n; Word *p = cargs(x, &n);
	if (i == (Word)n) { *slot(&m, x, &nw) = 2; s.n -= 2; continue; }
	s.w[s.n - 1]++; Word y = deref(p[i]); if (!is_cmp(y)) continue;
	Word *v = slot(&m, y, &nw); if (nw) { *v = 1; push(&s, y); push(&s, 0); } else if (*v == 1) { r = true; break; }
    }
    mfree(&m); free(s.w); return r;
}
/* called in a long walk: give up if one of the terms is cyclic */
bool give_up(Word a, Word b) { if (!cyc_state) cyc_state = is_cyclic(a) || (b && is_cyclic(b)) ? 2 : 1; return cyc_state == 2; }
static Word find(Map *m, Word x) { bool nw; for (;;) { Word *v = slot(m, x, &nw); if (nw) { *v = x; return x; } if (*v == x) return x; x = *v; } }
/* compare cells of a pair which is not walked yet as if they were equal. mode 0: unify, 1: compare */
int cyc_match(Word a, Word b, int mode)
{
    cyc_state = 0; Map m = { 0 }; Stk s = { 0 }; int r = 0; bool nw; push(&s, b); push(&s, a);
    while (s.n && !r) {
	a = deref(s.w[--s.n]); b = deref(s.w[--s.n]); if (a == b) continue;
	if (!is_cmp(a) || !is_cmp(b)) { r = mode ? compare(a, b) : !unify(a, b); continue; }
	Word fa = TAG(a) == LST ? F_dot : *PTR(a), fb = TAG(b) == LST ? F_dot : *PTR(b);
	if (fa != fb) { if (!mode) r = 1; else { int x = FARITY(fa), y = FARITY(fb); r = x != y ? (x < y ? -1 : 1) : compare(FNAME(fa), FNAME(fb)); } continue; }
	Word ra = find(&m, a), rb = find(&m, b); if (ra == rb) continue;
	*slot(&m, ra, &nw) = rb;
	int n; Word *p = cargs(a, &n), *q = cargs(b, &n); while (n-- > 0) { push(&s, q[n]); push(&s, p[n]); }
    }
    mfree(&m); free(s.w); return r;
}
/* variables in order of depth first. vf is called for each new one. returns false when vf did */
bool cyc_vars(Word t, bool (*vf)(Word v), bool att)
{
    cyc_state = 0; Map m = { 0 }; Stk s = { 0 }; bool nw, r = true; push(&s, t);
    while (s.n && r) {
	t = deref(s.w[--s.n]); if (is_atomic(t)) continue;
	slot(&m, t, &nw); if (!nw) continue;
	if (is_var(t)) { Word c = *PTR(t); r = vf(t); if (att && IS_ATT(c)) push(&s, MK(PTR(c), STR)); continue; }
	int n; Word *p = cargs(t, &n); while (n-- > 0) push(&s, p[n]);
    }
    mfree(&m); free(s.w); return r;
}
/* record with cycles and sharing. w[] is grown by alloc */
void cyc_rec(Word t, bool att, size_t (*alloc)(size_t), Word *(*cell)(size_t), int *nvars)
{
    cyc_state = 0; Map m = { 0 }; Stk s = { 0 }; bool nw; *nvars = 0; push(&s, 0); push(&s, t);
    while (s.n) {
	t = deref(s.w[--s.n]); size_t to = s.w[--s.n], o; int n; Word *p, *v;
	if (TAG(t) == ATM || TAG(t) == INT) { *cell(to) = t; continue; }
	if (TAG(t) == BOX) { p = PTR(t); n = HSIZE(*p) + 1; o = alloc(n); *cell(to) = o * 8 | BOX; memcpy(cell(o), p, n * 8); continue; }
	v = slot(&m, t, &nw);
	if (is_var(t)) {
	    if (!nw) { *cell(to) = *v * 8 | REF; continue; }
	    if (!IS_ATT(*(Word *)t) || !att) { *v = to; *cell(to) = to * 8 | REF; ++*nvars; continue; }
	    o = alloc(1); *v = o; *cell(to) = o * 8 | REF; to = o; p = PTR(*(Word *)t); o = alloc(4); *cell(to) = o * 8 | MRK; *cell(o++) = *p++; n = 3;
	}
	else if (!nw) { *cell(to) = *v * 8 | TAG(t); continue; }
	else if (TAG(t) == LST) { o = alloc(2); *v = o; *cell(to) = o * 8 | LST; p = PTR(t); n = 2; }
	else { p = PTR(t); n = FARITY(*p); o = alloc(n + 1); *v = o; *cell(to) = o * 8 | STR; *cell(o++) = *p++; }
	while (n-- > 0) { push(&s, o + n); push(&s, p[n]); }
    }
    mfree(&m); free(s.w);
}
/* term without cycles for write: @(Template, [Var=Term,...]) */
Word cyc_factor(Word t, bool named)
{
    Map m = { 0 }; Stk s = { 0 }, b = { 0 }; bool nw; int k = 0; Word nm = functor(atom_s("$CYC"), 1);
    t = deref(t); *slot(&m, t, &nw) = 1; push(&s, t); push(&s, 0);	/* find targets of back edges. value: 1 on path, 2 done, 4 target */
    while (s.n) {
	Word x = s.w[s.n - 2], i = s.w[s.n - 1]; int n; Word *p = cargs(x, &n);
	if (i == (Word)n) { Word *v = slot(&m, x, &nw); *v = (*v & 4) | 2; s.n -= 2; continue; }
	s.w[s.n - 1]++; Word y = deref(p[i]); if (!is_cmp(y)) continue;
	Word *v = slot(&m, y, &nw); if (nw) { *v = 1; push(&s, y); push(&s, 0); } else if (*v & 1 && !(*v & 4)) { *v |= 4; push(&b, y); }
    }
    Map names = { 0 }; Word l = NIL, res = 0;
    for (size_t i = 0; i < b.n; i++) { char z[32]; sprintf(z, "S_%d", ++k); Word v = named ? mkstr(nm, atom_s(z)) : mkvar(); *slot(&names, b.w[i], &nw) = v; }
    for (size_t i = b.n + 1; i-- > 0;) {	/* copy each target, other targets are replaced by their names */
	Word top = i == b.n ? t : b.w[i], out = mkvar(), o0 = out; s.n = 0; push(&s, out); push(&s, top); bool first = i < b.n;
	while (s.n) {
	    Word x = deref(s.w[--s.n]), to = s.w[--s.n];
	    if (!is_cmp(x)) { *(Word *)to = x; continue; }
	    if (!first) { Word *v = slot(&m, x, &nw); if (*v & 4) { *(Word *)to = *slot(&names, x, &nw); continue; } }
	    first = false; int n; Word *p = cargs(x, &n); bool l2 = TAG(x) == LST; need(n + 1); Word *q = M.H; M.H += n + !l2; *(Word *)to = l2 ? MK(q, LST) : MK(q, STR); if (!l2) *q++ = *PTR(x);
	    for (int j = 0; j < n; j++) { q[j] = MK(q + j, REF); push(&s, (Word)(q + j)); push(&s, p[j]); }
	}
	out = o0; if (i == b.n) res = out; else l = mkcons(mkstr(F_eq, *slot(&names, b.w[i], &nw), out), l);
    }
    mfree(&m); mfree(&names); free(s.w); free(b.w);
    return mkstr(functor(atom_s("@"), 2), res, l);
}

/* ---- table of variants: terms equal up to names of variables have the same number */
typedef struct { Record **t; uint64_t *h; Record **val; int n, cap; int *tab; int tcap; bool used; } VT;
static VT *vts; static int nvts;
static uint64_t rhash(Record *r) { uint64_t h = r->root + r->n; for (size_t i = 0; i < r->n; i++) h = (h ^ r->w[i]) * 0x100000001b3UL ^ h >> 29; return h; }
static bool req(Record *a, Record *b) { return a->n == b->n && a->root == b->root && !memcmp(a->w, b->w, a->n * 8); }
int vt_new(void)
{
    int i = 0; while (i < nvts && vts[i].used) i++;
    if (i == nvts) { int o = nvts; nvts = nvts * 2 + 16; vts = realloc(vts, nvts * sizeof *vts); memset(vts + o, 0, (nvts - o) * sizeof *vts); }
    vts[i].used = true; return i;
}
static VT *vt(Int i) { if (i < 0 || i >= nvts || !vts[i].used) exist_err("table", MKINT(i)); return &vts[i]; }
void vt_free(Int i) { VT *v = vt(i); for (int k = 0; k < v->n; k++) { free(v->t[k]); free(v->val[k]); } free(v->t); free(v->h); free(v->val); free(v->tab); memset(v, 0, sizeof *v); }
/* number of term, -1 if not there and !add */
int vt_find(Int i, Word t, bool add, bool *isnew)
{
    VT *v = vt(i); Record *r = record_tmp(t, false); uint64_t h = rhash(r); *isnew = false;
    if (v->tcap) for (int j = h & (v->tcap - 1); v->tab[j]; j = (j + 1) & (v->tcap - 1)) { int k = v->tab[j] - 1; if (v->h[k] == h && req(v->t[k], r)) return k; }
    if (!add) return -1;
    if (v->n * 2 >= v->tcap) {
	free(v->tab); v->tcap = v->tcap ? v->tcap * 2 : 16; v->tab = calloc(v->tcap, sizeof(int));
	for (int k = 0; k < v->n; k++) { int j = v->h[k] & (v->tcap - 1); while (v->tab[j]) j = (j + 1) & (v->tcap - 1); v->tab[j] = k + 1; }
    }
    if (v->n == v->cap) { v->cap = v->cap * 2 + 8; v->t = realloc(v->t, v->cap * sizeof *v->t); v->h = realloc(v->h, v->cap * 8); v->val = realloc(v->val, v->cap * sizeof *v->val); }
    size_t z = sizeof(Record) + r->n * 8; int k = v->n++; v->t[k] = memcpy(malloc(z), r, z); v->h[k] = h; v->val[k] = NULL;
    int j = h & (v->tcap - 1); while (v->tab[j]) j = (j + 1) & (v->tcap - 1);
    v->tab[j] = k + 1; *isnew = true; return k;
}
int vt_count(Int i) { return vt(i)->n; }
Record *vt_term(Int i, Int k) { VT *v = vt(i); return k < 0 || k >= v->n ? NULL : v->t[k]; }
Record **vt_val(Int i, Int k) { VT *v = vt(i); return k < 0 || k >= v->n ? NULL : &v->val[k]; }
