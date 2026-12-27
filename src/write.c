/* writer */
#include "tp.h"
static bool symch(int c) { return c > 0 && c < 128 && strchr("+-*/\\^<>=~:.?@#&$", c); }
static bool alnum(int c) { return c == '_' || (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c >= 0x80; }
static bool solo(const char *s, size_t n)	/* no quote needed? */
{
    if (!n) return false;
    unsigned char c = s[0];
    if ((c >= 'a' && c <= 'z') || c >= 0xc3) {
	for (size_t i = 0; i < n; i++) if (!alnum((unsigned char)s[i])) return false;
	if (c >= 0x80) { int x; u8_get(s, &x); if (x == 0x3000 || x < 0xaa) return false; }
	return true;
    }
    if (symch(c)) { for (size_t i = 0; i < n; i++) if (!symch((unsigned char)s[i])) return false; return !(n == 1 && c == '.') && !(n >= 2 && s[0] == '/' && s[1] == '*'); }
    return !strcmp(s, "[]") || !strcmp(s, "!") || !strcmp(s, ";") || !strcmp(s, "{}");
}
/* put text. add space when it would join to the previous token */
static void tok(Buf *b, const char *s, size_t n)
{
    if (b->n && n) {
	unsigned char p = b->s[b->n - 1], c = s[0];
	if ((alnum(p) && alnum(c)) || (symch(p) && symch(c)) || (p == ',' && c != ' ' && 0)) bputc(b, ' ');
    }
    bput(b, s, n);
}
void write_atom(Buf *b, Word a, int fl)
{
    const char *s = ANAME(a); size_t n = ALEN(a);
    if (!(fl & W_QUOTE) || solo(s, n)) { tok(b, s, n); return; }
    if (b->n && b->s[b->n - 1] == '\'') bputc(b, ' ');
    bputc(b, '\'');
    for (size_t i = 0; i < n;) {
	int c, l = u8_get(s + i, &c);
	switch (c) {
	case '\'': bputs(b, "\\'"); break; case '\\': bputs(b, "\\\\"); break; case '\n': bputs(b, "\\n"); break;
	case '\t': bputs(b, "\\t"); break; case 7: bputs(b, "\\a"); break; case 8: bputs(b, "\\b"); break;
	case 12: bputs(b, "\\f"); break; case 11: bputs(b, "\\v"); break; case 13: bputs(b, "\\r"); break;
	default: if (c < 32 || c == 127) { char t[16]; snprintf(t, 16, "\\x%x\\", c); bputs(b, t); } else bput(b, s + i, l);
	}
	i += l;
    }
    bputc(b, '\'');
}
static void wt(Buf *b, Word t, int fl, int prec);
static void warg(Buf *b, Word t, int fl) { wt(b, t, fl, 999); }
static void open_par(Buf *b)
{ if (b->n) { unsigned char p = b->s[b->n - 1]; if (alnum(p) || p == '\'') bputc(b, ' '); } bputc(b, '('); }
static void operand(Buf *b, Word t, int fl, int prec)	/* atom that is an operator needs () */
{
    DEREF(t);
    if (TAG(t) == ATM && !(fl & W_IGNORE)) { OpDef *o = get_op(t); if (o->pre || o->inf || o->post) { bputc(b, '('); write_atom(b, t, fl); bputc(b, ')'); return; } }
    wt(b, t, fl, prec);
}
static void wt(Buf *b, Word t, int fl, int prec)
{
    check_c(); DEREF(t);
    char tmp[64];
    switch (TAG(t)) {
    case REF: snprintf(tmp, 64, "_G%lu", (unsigned long)((Word *)t - M.heap)); tok(b, tmp, strlen(tmp)); return;
    case INT: case BOX: { Buf n = { 0 }; num_str(&n, t); tok(b, n.s, n.n); free(n.s); return; }
    case ATM: write_atom(b, t, fl); return;
    case LST: {
	bputc(b, '[');
	for (;;) {
	    Word *p = PTR(t); warg(b, p[0], fl); t = deref(p[1]);
	    if (TAG(t) != LST) break;
	    bputc(b, ',');
	}
	if (t != NIL) { bputc(b, '|'); warg(b, t, fl); }
	bputc(b, ']'); return; }
    }
    Word *p = PTR(t), f = *p, n = FNAME(f); int ar = FARITY(f);
    if ((fl & W_NUMVAR) && f == F_var) {
	Word i = deref(p[1]);
	if (TAG(i) == INT && IVAL(i) >= 0) {
	    int k = snprintf(tmp, 64, "%c", (int)('A' + IVAL(i) % 26)); if (IVAL(i) >= 26) k += snprintf(tmp + k, 60, "%ld", (long)(IVAL(i) / 26));
	    tok(b, tmp, k); return; }
    }
    if (!(fl & W_IGNORE)) {
	if (f == F_curly) { bputc(b, '{'); wt(b, p[1], fl, 1200); bputc(b, '}'); return; }
	OpDef *o = get_op(n);
	if (ar == 2 && o->inf) {
	    int q = o->inf, l = o->tinf == YFX ? q : q - 1, r = o->tinf == XFY ? q : q - 1; bool par = q > prec;
	    if (par) open_par(b);
	    operand(b, p[1], fl, l);
	    if (n == ATOM(comma)) bputc(b, ',');
	    else if (n == ATOM(bar)) bputc(b, '|');
	    else {
		int c = (unsigned char)ANAME(n)[0];
		bool sp = alnum(c) || n == ATOM(arrow) || n == ATOM(neck) || n == ATOM(softarrow) || !strcmp(ANAME(n), "-->");
		if (n == ATOM(arrow) || n == ATOM(neck) || n == ATOM(softarrow)|| !strcmp(ANAME(n), "-->")) sp = false;
		if (sp || (fl & W_SPACE)) bputc(b, ' ');
		write_atom(b, n, fl);
		if (sp || (fl & W_SPACE)) bputc(b, ' ');
	    }
	    operand(b, p[2], fl, r);
	    if (par) bputc(b, ')');
	    return;
	}
	if (ar == 1 && o->pre) {
	    int q = o->pre, r = o->tpre == FY ? q : q - 1; bool par = q > prec;
	    if (par) open_par(b);
	    write_atom(b, n, fl);
	    Word a = deref(p[1]);
	    if (is_num(a) && (n == ATOM(minus) || n == ATOM(plus))) bputc(b, ' ');	/* - 1 is not number -1 */
	    /* operand that begins with '(' must be separated */
	    size_t at = b->n; operand(b, a, fl, r);
	    if (b->n > at && b->s[at] == '(') { bputc(b, ' '); memmove(b->s + at + 1, b->s + at, b->n - at - 1); b->s[at] = ' '; }
	    if (par) bputc(b, ')');
	    return;
	}
	if (ar == 1 && o->post) {
	    int q = o->post, l = o->tpost == YF ? q : q - 1; bool par = q > prec;
	    if (par) open_par(b);
	    operand(b, p[1], fl, l); write_atom(b, n, fl); if (par) bputc(b, ')');
	    return;
	}
    }
    write_atom(b, n, fl); bputc(b, '(');
    for (int i = 1; i <= ar; i++) { if (i > 1) bputc(b, ','); warg(b, p[i], fl); }
    bputc(b, ')');
}
void write_term(Buf *b, Word t, int flags, int prec) { wt(b, t, flags, prec); }
