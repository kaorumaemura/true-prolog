/* clause list of predicate and hash index by first argument */
#include "tp.h"
typedef struct { Word key; Clause *first, *last; int n; } Slot;
struct Index { size_t size, used; Slot s[]; };
static inline size_t hash(Word k) { k *= 0x9E3779B97F4A7C15UL; return k ^ k >> 32; }
static Slot *slot(struct Index *x, Word k)
{ size_t m = x->size - 1, i = hash(k) & m; while (x->s[i].key && x->s[i].key != k) i = (i + 1) & m; return &x->s[i]; }
/* hash of first DEEP nodes of term, 0 when there is a variable among them. terms which unify have the same hash */
#define DEEP 48
static bool deep(Word t, Word *h, int *left)
{
    for (;;) {
	DEREF(t); if (--*left < 0) return true;
	Word w, *p = PTR(t); int n;
	switch (TAG(t)) {
	case REF: case MRK: return false;
	case LST: w = F_dot; n = 2; break;
	case STR: w = *p++; n = FARITY(w); break;
	case BOX: w = *p ^ p[1] * 31; n = 0; break;
	default: w = t; n = 0;
	}
	*h = (*h ^ w) * 0x9E3779B97F4A7C15UL; *h ^= *h >> 29;
	if (!n) return true;
	for (; n > 1; n--) { if (!deep(*p++, h, left)) return false; if (*left <= 0) return true; }
	t = *p;
    }
}
Word deep_key(Word t) { Word h = 1; int left = DEEP; return deep(t, &h, &left) ? h << 3 | MRK : 0; }

static void drop(Pred *p, int v)
{
    if (!p->index[v]) return;
    free(p->index[v]); p->index[v] = NULL; for (Clause *c = p->first; c; c = c->next) c->idx[v] = false;
}
#define SAME 8	/* so many clauses of same functor: deep index is made */
static void put(Pred *p, Clause *c, bool end, int v)
{
    if (c->key[v] == DK_NONE && v) return;
    Slot *s = slot(p->index[v], c->key[v]); c->idx[v] = true; c->k[v].next = c->k[v].prev = NULL; s->n++;
    if (!s->first) { if (!s->key) { s->key = c->key[v]; p->index[v]->used++; } s->first = s->last = c; }
    else if (end) { c->k[v].prev = s->last; s->last->k[v].next = c; s->last = c; }
    else { c->k[v].next = s->first; s->first->k[v].prev = c; s->first = c; }
    if (!v && s->n >= SAME && TAG(s->key) == HDR && !p->index[1] && !p->nvar[1] && p->nclauses >= p->dmin) p->dmin = -1;	/* wanted */
}
bool make_index(Pred *p, int v)
{
    size_t n = 32; while (n < (size_t)(p->nclauses + p->ndead) * 3) n *= 2;
    free(p->index[v]); p->index[v] = calloc(1, sizeof(struct Index) + n * sizeof(Slot)); p->index[v]->size = n;
    for (Clause *c = p->first; c; c = c->next) put(p, c, true, v);
    if (!v && p->dmin < 0) { p->dmin = 0; make_index(p, 1); }
    return true;
}
Clause *index_first(Pred *p, Word k) { return slot(p->index[LV(k)], k)->first; }
void link_clause(Pred *p, Clause *c, bool end)
{
    if (p->look) { free(p->look); p->look = NULL; }
    c->pred = p; c->born = ++M.gen; p->nclauses++;
    if (!p->first) p->first = p->last = c;
    else if (end) { c->prev = p->last; p->last->next = c; p->last = c; }
    else { c->next = p->first; p->first->prev = c; p->first = c; }
    if (!end) p->alive = NULL;
    for (int v = 1; v >= 0; v--) {
	if (!c->key[v]) { p->nvar[v]++; if (p->index[v]) { drop(p, v); if (v) p->dmin = p->nclauses * 2; } }	/* dmin: not to make and drop it again and again */
	else if (p->index[v]) { if (p->index[v]->used * 2 > p->index[v]->size) make_index(p, v); else put(p, c, end, v); }
    }
    if (p->dmin < 0) { p->dmin = 0; if (!p->index[1]) make_index(p, 1); }
}
/* next pointers of erased clause are kept */
static void unlink_clause(Clause *c)
{
    Pred *p = c->pred; for (int v = 0; v < 2; v++) if (!c->key[v]) p->nvar[v]--;
    if (p->look) { free(p->look); p->look = NULL; }
    if (p->alive == c) p->alive = NULL;
    if (c->prev) c->prev->next = c->next; else p->first = c->next;
    if (c->next) c->next->prev = c->prev; else p->last = c->prev;
    for (int v = 0; v < 2; v++) if (c->idx[v]) {
	Slot *s = slot(p->index[v], c->key[v]); Clause *a = c->k[v].next, *b = c->k[v].prev; s->n--;
	if (b) b->k[v].next = a; else s->first = a;
	if (a) a->k[v].prev = b; else s->last = b;
    }
}
/* logical update view: a running iterator must see clauses that are erased after its start.
   so erased clause is unlinked only when no choice point iterates over the predicate. tried at call of it */
void sweep(Pred *p, Choice *b)	/* b: newest choice point to check */
{
    int d = 0, n = 0; static uint64_t g[32];	/* generations of running iterators. when many: from g[0] to g[1] */
    bool many = false;
    for (; b; b = b->prev, d++) {
	bool use = false;
	if (b->kind == C_CLAUSE) use = b->pred == p;
	else if (b->kind == C_ND && b->pred == M.pclause) { Word h = deref(b->a[0]); use = (is_atom(h) ? functor(h, 0) : TAG(h) == LST ? F_dot : TAG(h) == STR ? *PTR(h) : 0) == p->fun; }
	if (!use) continue;
	if (n == 32) { many = true; for (int i = 1; i < 32; i++) { if (g[i] < g[0]) { uint64_t x = g[0]; g[0] = g[i]; g[i] = x; } } for (int i = 2; i < 32; i++) if (g[i] > g[1]) g[1] = g[i]; n = 33; }
	if (many) { if (b->gen < g[0]) g[0] = b->gen; if (b->gen > g[1]) g[1] = b->gen; } else g[n++] = b->gen;
    }
    Clause *keep = NULL; int k = 0;
    for (Clause *c = p->dead, *x; c; c = x) {
	x = c->dnext; bool see = many && c->born <= g[1] && c->died > g[0];
	if (!many) for (int i = 0; i < n && !see; i++) see = c->born <= g[i] && c->died > g[i];
	if (see) { c->dnext = keep; keep = c; k++; } else { unlink_clause(c); clause_garbage(c); }
    }
    p->dead = keep; p->ndead = k; p->dlimit = k * 2 + 8 + d / 4;
}
/* first living clause. clauses before p->alive are all erased */
Clause *first_alive(Pred *p)
{
    Clause *c = p->alive ? p->alive : p->first;
    while (c && c->died != ~0UL) c = c->next;
    return p->alive = c;
}
void erase_clause(Clause *c)
{
    if (c->died != ~0UL) return;
    Pred *p = c->pred; c->died = ++M.gen; p->nclauses--; c->dnext = p->dead; p->dead = c;
    p->ndead++;
}
/* all clauses at once (consult again, abolish) */
void erase_all(Pred *p)
{
    for (Clause *c = p->dead, *n; c; c = n) { n = c->dnext; unlink_clause(c); clause_garbage(c); }
    p->dead = NULL; p->ndead = 0; drop(p, 0); drop(p, 1); p->dmin = 0;
    while (p->first) { Clause *c = p->first; c->died = ++M.gen; p->nclauses--; unlink_clause(c); clause_garbage(c); }
}
/* clauses by deep key if there is one, else by key */
Clause *ix_n;
Clause *ix_first(Pred *p, Word a, Word k, uint64_t gen)
{
    DEEPEN(p, k, a); Clause *c;
    if (p->kind == P_DYN) { c = start_dyn(p, k, gen); ix_n = c ? skip_dyn(knext(c, k), k, gen) : NULL; }
    else { c = skip_static(kfirst(p, k), k); ix_n = c ? next_static(c, k) : NULL; }
    return c;
}
Clause *ix_next(Pred *p, Clause *c, Word a, Word k, uint64_t gen)
{ DEEPEN(p, k, a); return p->kind == P_DYN ? skip_dyn(knext(c, k), k, gen) : next_static(c, k); }
/* result for functor is not remembered when there is a deep index */
Clause *look_miss(Pred *p, Word a, Word k, Look *s)
{
    Clause *c = ix_first(p, a, k, 0);
    if (!(p->index[1] && TAG(k) == HDR)) { s->key = k; s->c = c; s->n = ix_n; }
    return c;
}
