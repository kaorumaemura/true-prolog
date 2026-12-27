/* '$alldistinct'(Doms, Dels): Doms is a list of domains (list of intervals L-H, finite). Fails when the variables cannot
   take different values. Dels: for each variable the list of values which are in no solution.
   maximum matching of variables and values, then an edge stays only if it is in the matching, in a strongly
   connected component, or on a path from a free value */
#include "tp.h"
#define IS_LIST(t) (TAG(t) == LST)
#define args_of(t) (PTR(t) + 1)
#define MAXEDGE 200000
static int cmpi(const void *a, const void *b) { Int x = *(const Int *)a, y = *(const Int *)b; return x < y ? -1 : x > y; }
bool all_distinct(Word ds, Word *out)
{
    size_t n = 0, e = 0; Word t, d;
    for (t = deref(ds); IS_LIST(t); t = deref(PTR(t)[1]), n++)
	for (d = deref(PTR(t)[0]); IS_LIST(d); d = deref(PTR(d)[1])) {
	    Word *iv = args_of(deref(PTR(d)[0])), a = deref(iv[0]), b = deref(iv[1]);
	    if (TAG(a) != INT || TAG(b) != INT || IVAL(b) - IVAL(a) >= MAXEDGE || (e += IVAL(b) - IVAL(a) + 1) > MAXEDGE) goto none;
	}
    if (!n) { *out = NIL; return true; }
    Int *val = malloc((e + 1) * sizeof *val), *u = malloc((e + 1) * sizeof *u);
    int *st = malloc((n + 1) * sizeof(int)), *ed = malloc((e + 1) * sizeof(int));	/* var i has values ed[st[i]..st[i+1]-1] */
    size_t k = 0, i = 0, m = 0;
    for (t = deref(ds); IS_LIST(t); t = deref(PTR(t)[1])) {
	st[i++] = k;
	for (d = deref(PTR(t)[0]); IS_LIST(d); d = deref(PTR(d)[1])) {
	    Word *iv = args_of(deref(PTR(d)[0])); for (Int x = IVAL(deref(iv[0])); x <= IVAL(deref(iv[1])); x++) val[k++] = x;
	}
    }
    st[n] = k; memcpy(u, val, k * sizeof *u); qsort(u, k, sizeof *u, cmpi);
    for (i = 0; i < k; i++) if (!m || u[m - 1] != u[i]) u[m++] = u[i];
    for (i = 0; i < k; i++) ed[i] = (Int *)bsearch(&val[i], u, m, sizeof *u, cmpi) - u;
    int *mx = malloc((n + 1) * sizeof(int)), *my = malloc((m + 1) * sizeof(int)), *seen = calloc(m + 1, sizeof(int)), *from = malloc((m + 1) * sizeof(int)), *q = malloc((n + m + 1) * sizeof(int));
    int *num = calloc(n + 1, sizeof(int)), *low = malloc((n + 1) * sizeof(int)), *comp = malloc((n + 1) * sizeof(int)), *pos = malloc((n + 1) * sizeof(int)), *stk = malloc((n + 1) * sizeof(int));
    int *rs = calloc(m + 2, sizeof(int)), *rv = malloc((k + 1) * sizeof(int)); char *reach = calloc(n + 1, 1);
    bool ok = m >= n;
    for (i = 0; i < m; i++) my[i] = -1;
    for (i = 0; i < n; i++) mx[i] = -1;
    for (i = 0; ok && i < n; i++) {	/* augmenting path, breadth first */
	int h = 0, tl = 0, end = -1; q[tl++] = i;
	while (h < tl && end < 0) {
	    int x = q[h++];
	    for (int j = st[x]; j < st[x + 1]; j++) {
		int v = ed[j]; if (seen[v] == (int)i + 1) continue;
		seen[v] = i + 1; from[v] = x; if (my[v] < 0) { end = v; break; } q[tl++] = my[v];
	    }
	}
	if (end < 0) { ok = false; break; }
	for (int v = end; v >= 0; ) { int x = from[v], nx = mx[x]; mx[x] = v; my[v] = x; v = nx; }
    }
    if (ok) {
	int cnt = 0, nc = 0, sp = 0, cs = 0;	/* components (Tarjan without recursion): x -> owner of each value of x */
	for (i = 0; i < n; i++) if (!num[i]) {
	    q[cs++] = i; num[i] = low[i] = ++cnt; pos[i] = st[i]; stk[sp++] = i; comp[i] = -1;
	    while (cs) {
		int x = q[cs - 1];
		if (pos[x] < st[x + 1]) {
		    int y = my[ed[pos[x]++]]; if (y < 0 || y == x) continue;
		    if (!num[y]) { q[cs++] = y; num[y] = low[y] = ++cnt; pos[y] = st[y]; stk[sp++] = y; comp[y] = -1; }
		    else if (comp[y] < 0 && num[y] < low[x]) low[x] = num[y];
		} else {
		    cs--; if (cs && low[x] < low[q[cs - 1]]) low[q[cs - 1]] = low[x];
		    if (low[x] == num[x]) { int y; do { y = stk[--sp]; comp[y] = nc; } while (y != x); nc++; }
		}
	    }
	}
	for (i = 0; i < k; i++) rs[ed[i] + 1]++;
	for (i = 0; i < m; i++) rs[i + 1] += rs[i];
	for (i = 0; i < m; i++) from[i] = rs[i];
	for (i = 0; i < n; i++) for (int j = st[i]; j < st[i + 1]; j++) rv[from[ed[j]]++] = i;
	int h = 0, tl = 0;
	for (i = 0; i < m; i++) if (my[i] < 0) q[tl++] = i;
	while (h < tl) { int v = q[h++]; for (int j = rs[v]; j < rs[v + 1]; j++) if (!reach[rv[j]]) { reach[rv[j]] = 1; q[tl++] = mx[rv[j]]; } }
	need(2 * (n + k) + 8); Word r = NIL;
	for (i = n; i-- > 0;) {
	    Word l = NIL;
	    for (int j = st[i + 1]; j-- > st[i];) { int x = my[ed[j]]; if (x >= 0 && x != (int)i && comp[x] != comp[i] && !reach[x]) l = mkcons(MKINT(val[j]), l); }
	    r = mkcons(l, r);
	}
	*out = r;
    }
    free(val); free(u); free(st); free(ed); free(mx); free(my); free(seen); free(from); free(q); free(num); free(low); free(comp); free(pos); free(stk); free(rs); free(rv); free(reach);
    return ok;
none:	/* too large: no pruning */
    for (n = 0, t = deref(ds); IS_LIST(t); t = deref(PTR(t)[1])) n++;
    need(2 * n + 8); t = NIL; while (n--) t = mkcons(NIL, t);
    *out = t; return true;
}
