/* streams and operators */
#include "tp.h"
#include <unistd.h>
#define NSTR 256
Stream streams[NSTR]; int cur_in, cur_out = 1;
int fl_conv, conv_tab[256];
static OpDef *ops; static size_t nops;

int new_stream(void)
{
    for (int i = 3; i < NSTR; i++) if (!streams[i].used) {
	memset(&streams[i], 0, sizeof(Stream)); streams[i].used = true; streams[i].line = 1; return i; }
    res_err("max_files");
}
void init_streams(void)
{
    FILE *f[3] = { stdin, stdout, stderr }; const char *n[3] = { "user_input", "user_output", "user_error" };
    for (int i = 0; i < 3; i++) {
	streams[i] = (Stream){ .f = f[i], .alias = atom_s(n[i]), .mode = atom_s(i ? "append" : "read"), .used = true, .line = 1, .tty = isatty(i) };
	streams[i].eofact = i ? 0 : 2;
    }
}
int sgetc(Stream *s)
{
    int c;
    if (s->npb) c = s->pb[--s->npb];
    else if (s->mem) {
	if (s->mpos >= s->mlen) c = -1;
	else if (s->binary) c = (unsigned char)s->mem[s->mpos++];
	else s->mpos += u8_get(s->mem + s->mpos, &c);
    } else if (s == streams && s->tty && !s->binary && (c = edit_getc()) != -2) { if (c == '\n') streams[1].col = 0; }
    else {
	c = getc(s->f); if (c == '\n' && s->tty) streams[1].col = 0;	/* echo of enter moves the cursor */
	if (c >= 0xc2 && !s->binary) {
	    char t[5] = { c }; int n = c < 0xe0 ? 2 : c < 0xf0 ? 3 : 4;
	    for (int i = 1; i < n; i++) { int d = getc(s->f); if ((d & 0xc0) != 0x80) { if (d != EOF) ungetc(d, s->f); break; } t[i] = d; }
	    u8_get(t, &c);
	}
	if (c < 0 && s->tty) clearerr(s->f);
    }
    if (c >= 0) { s->pos++; if (c == '\n') { s->line++; s->col = 0; } else s->col++; }
    return c;
}
void sungetc(Stream *s, int c) { s->pb[s->npb++] = c; if (c >= 0) { s->pos--; if (c == '\n') s->line--; else s->col--; } }
int speekc(Stream *s) { int c = sgetc(s); sungetc(s, c); return c; }
void sput(Stream *s, const char *p, size_t n)
{
    if (s->out) bput(s->out, p, n); else { fwrite(p, 1, n, s->f); if (s->tty) edit_out(p, n); }
    for (size_t i = 0; i < n; i++) if (p[i] == '\n') { s->line++; s->col = 0; } else if ((p[i] & 0xc0) != 0x80) s->col++;
}
static Stream *find(Word w)
{
    DEREF(w);
    if (is_var(w)) inst_err();
    if (is_atom(w)) {
	for (int i = NSTR - 1; i >= 0; i--) if (streams[i].used && streams[i].alias == w) return &streams[i];
	exist_err("stream", w);
    }
    if (TAG(w) == STR && *PTR(w) == functor(atom_s("$stream"), 1)) {
	Word i = deref(PTR(w)[1]);
	if (TAG(i) == INT && IVAL(i) >= 0 && IVAL(i) < NSTR && streams[IVAL(i)].used) return &streams[IVAL(i)];
	exist_err("stream", w);
    }
    dom_err("stream_or_alias", w);
}
Stream *out_stream(Word w)
{ if (!w) return &streams[cur_out]; Stream *s = find(w); if (s->mode == atom_s("read")) perm_err("output", "stream", w); return s; }
Stream *in_stream(Word w)
{ if (!w) return &streams[cur_in]; Stream *s = find(w); if (s->mode != atom_s("read")) perm_err("input", "stream", w); return s; }

void chk_type(Stream *s, bool b)
{
    if (s->binary != b) perm_err(s->mode == atom_s("read") ? "input" : "output", b ? "text_stream" : "binary_stream", mkstream(s - streams));
}
/* ---- operators ---- */
OpDef *get_op(Word a) { static OpDef none; size_t i = AIDX(a); return i < nops ? &ops[i] : &none; }
static void setop(int p, int type, Word name)
{
    size_t i = AIDX(name);
    if (i >= nops) { size_t n = (i + 1) * 2; ops = realloc(ops, n * sizeof *ops); memset(ops + nops, 0, (n - nops) * sizeof *ops); nops = n; }
    if (type == FY || type == FX) { ops[i].pre = p; ops[i].tpre = type; }
    else if (type == XF || type == YF) { ops[i].post = p; ops[i].tpost = type; }
    else { ops[i].inf = p; ops[i].tinf = type; }
}
static const char *tn[] = { "xfx", "xfy", "yfx", "fy", "fx", "xf", "yf" };
bool add_op(int p, Word type, Word name)
{ for (int i = 0; i < 7; i++) if (!strcmp(ANAME(type), tn[i])) { setop(p, i, name); return true; } return false; }
Word ops_list(void)
{
    Word l = NIL, f = functor(atom_s("op"), 3);
    for (size_t i = 0; i < nops; i++) {
	OpDef *o = &ops[i];
	if (o->pre) l = mkcons(mkstr(f, MKINT(o->pre), atom_s(tn[o->tpre]), MKATM(i)), l);
	if (o->inf) l = mkcons(mkstr(f, MKINT(o->inf), atom_s(tn[o->tinf]), MKATM(i)), l);
	if (o->post) l = mkcons(mkstr(f, MKINT(o->post), atom_s(tn[o->tpost]), MKATM(i)), l);
    }
    return l;
}
void init_ops(void)
{
    static const struct { int p, t; const char *n; } d[] = {
	{1200,XFX,":- -->"},{1200,FX,":- ?-"},{1100,XFY,"; |"},{1105,XFY,"|"},{1050,XFY,"-> *->"},{1000,XFY,","},{900,FY,"\\+"},
	{700,XFX,"= \\= == \\== @< @> @=< @>= =.. is =:= =\\= < > =< >= >:< :< as =@= \\=@="},{600,XFY,":"},{500,YFX,"+ - /\\ \\/"},
	{400,YFX,"* / // mod rem << >> xor div rdiv"},{200,XFX,"**"},{200,XFY,"^"},{200,FY,"- + \\"},
	{1150,FX,"dynamic discontiguous initialization meta_predicate module_transparent multifile public table thread_initialization thread_local volatile"},{1200,XFX,"=>"},{800,XFX,":="},{1,FX,"$"} };
    for (size_t i = 0; i < sizeof d / sizeof *d; i++) {
	char b[256]; strcpy(b, d[i].n);
	for (char *s = strtok(b, " "); s; s = strtok(NULL, " ")) setop(d[i].p, d[i].t, atom_s(s));
    }
}
