/* line editor of the terminal: arrow keys and history of queries. only for user_input on a terminal */
#include "tp.h"
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <unistd.h>
#define HMAX 1000
typedef struct { int *c; int n, cap; } Line;
static Line ln;			/* line which is being edited, or read by sgetc */
static int rd, have;		/* next character of ln for sgetc. have: ln is a finished line */
static char *hist[HMAX]; static int nhist;
static bool keep; static Buf pend; static bool apart;	/* query which is being read. apart: its lines can not be joined */
static int c0, row;		/* column where the line starts, row of cursor from there */
static int term_col, cols;
static char prm[256]; static int nprm;	/* what is written before the line */
static struct termios t_old;

static int width(int c)
{
    static const int w[][2] = { {0x1100,0x115f},{0x2e80,0x303e},{0x3041,0xa4cf},{0xa960,0xa97f},{0xac00,0xd7a3},{0xf900,0xfaff},{0xfe30,0xfe6f},{0xff00,0xff60},{0xffe0,0xffe6},{0x1f300,0x1f64f},{0x1f680,0x1f6ff},{0x1f900,0x1f9ff},{0x20000,0x3fffd} };
    if ((c >= 0x300 && c <= 0x36f) || (c >= 0x200b && c <= 0x200f) || (c >= 0x20d0 && c <= 0x20ff) || c == 0x3099 || c == 0x309a || (c >= 0xfe00 && c <= 0xfe0f)) return 0;
    for (size_t i = 0; i < sizeof w / sizeof *w; i++) if (c >= w[i][0] && c <= w[i][1]) return 2;
    return 1;
}
/* is c a part of an escape sequence (color) */
static bool in_esc(int *st, int c)
{
    if (c == 27) { *st = 1; return true; }
    if (*st == 1) { *st = c == '[' ? 2 : 0; return true; }
    if (*st == 2) { if (c >= 0x40 && c <= 0x7e) *st = 0; return true; }
    return false;
}
/* output to the terminal: where is the cursor */
void edit_out(const char *p, size_t n)
{
    static int st;
    for (size_t i = 0; i < n;) {
	int c; if ((p[i] & 0xc0) == 0x80) { i++; continue; }
	char t[5] = { 0 }; for (int k = 0; k < 4 && i + k < n; k++) t[k] = p[i + k];
	if (!*t) { i++; continue; }
	int k = u8_get(t, &c); i += k > 0 ? k : 1;
	for (int j = 0; j < (k > 0 ? k : 1) && nprm < 255; j++) prm[nprm++] = t[j];
	if (in_esc(&st, c)) continue;
	if (c == '\n' || c == '\r') term_col = nprm = 0; else if (c == '\t') term_col = (term_col | 7) + 1; else if (c >= 32) term_col += width(c);
    }
}
static void put(const char *s, size_t n) { while (n) { ssize_t k = write(1, s, n); if (k < 0 && errno != EINTR) return; if (k > 0) { s += k; n -= k; } } }
static void step(int c, int *r, int *k) { int w = width(c); if (*k + w > cols) { ++*r; *k = 0; } *k += w; }
static int start_col(void)
{
    int r = 0, k = 0, st = 0; if (nprm >= 255) return term_col % cols;
    for (int i = 0; i < nprm;) { int c, n = u8_get(prm + i, &c); i += n > 0 ? n : 1; if (in_esc(&st, c)) continue; if (c == '\t') { k = (k | 7) + 1; if (k >= cols) k = cols - 1; } else if (c >= 32) step(c, &r, &k); }
    return k % cols;
}
static void where(int n, int *r, int *k) { *r = 0; *k = c0; for (int i = 0; i < n; i++) step(ln.c[i], r, k); }
static void esc(Buf *b, int n, char c) { char t[24]; if (n > 0) { sprintf(t, "\033[%d%c", n, c); bputs(b, t); } }
static void show(int c, Buf *b) { bputc(b, c == '\t' ? ' ' : c); }
static void getcols(void) { struct winsize w; cols = !ioctl(1, TIOCGWINSZ, &w) && w.ws_col > 1 ? w.ws_col : 80; }
static void redraw(int cur)
{
    static Buf b; b.n = 0; int r, k, r1, k1;
    esc(&b, row, 'A'); bputs(&b, "\r"); esc(&b, c0, 'C'); bputs(&b, "\033[J");
    for (int i = 0; i < ln.n; i++) show(ln.c[i], &b);
    where(ln.n, &r, &k); if (k >= cols) { bputs(&b, " \r"); r++; k = 0; }	/* leave the last column */
    where(cur, &r1, &k1); if (cur < ln.n && k1 + width(ln.c[cur]) > cols) { r1++; k1 = 0; } else if (k1 >= cols) { r1++; k1 = 0; }
    esc(&b, r - r1, 'A'); bputs(&b, "\r"); esc(&b, k1, 'C'); row = r1; put(b.s, b.n);
}
static void room(int n) { if (n > ln.cap) ln.c = realloc(ln.c, (ln.cap = n * 2 + 64) * sizeof(int)); }
static void set_line(const char *s) { ln.n = 0; while (*s) { int c; s += u8_get(s, &c); room(ln.n + 1); ln.c[ln.n++] = c; } }
static char *text(void) { Buf b = { 0 }; bput(&b, "", 0); for (int i = 0; i < ln.n; i++) bputc(&b, ln.c[i]); return b.s; }
static void cut(int a, int b) { memmove(ln.c + a, ln.c + b, (ln.n - b) * sizeof(int)); ln.n -= b - a; }

static void add_hist(const char *s)
{
    if (!s[strspn(s, " \t")] || (nhist && !strcmp(hist[nhist - 1], s))) return;
    if (nhist == HMAX) { free(hist[0]); memmove(hist, hist + 1, --nhist * sizeof *hist); }
    hist[nhist++] = strdup(s);
}
/* lines of one query become one line, if it is surely the same query */
static void add_line(void)
{
    char *s = text(); bool open = false;
    for (const char *q = "'\"`"; *q; q++) { int n = 0; for (char *p = s; *p; p++) n += *p == *q; if (n & 1) open = true; }
    if (apart) add_hist(s);
    else { if (pend.n) bputs(&pend, " "); bputs(&pend, s); if (open || strchr(s, '%')) { add_hist(pend.s); pend.n = 0; apart = true; } }
    free(s);
}
void edit_hist(bool on) { if (pend.n) add_hist(pend.s); pend.n = 0; apart = false; keep = on; }

enum { K_UP = -20, K_DOWN, K_LEFT, K_RIGHT, K_HOME, K_END, K_DEL, K_WLEFT, K_WRIGHT, K_NONE, K_EOF };
static int byte(void) { unsigned char c; ssize_t k; while ((k = read(0, &c, 1)) < 0 && errno == EINTR) ; return k == 1 ? c : K_EOF; }
static bool more(void) { struct pollfd p = { .fd = 0, .events = POLLIN }; return poll(&p, 1, 100) > 0; }
static int key(void)
{
    int c = byte();
    if (c >= 0xc2) { char t[5] = { c }; int n = c < 0xe0 ? 2 : c < 0xf0 ? 3 : 4; for (int i = 1; i < n; i++) { int d = byte(); if (d < 0) return d; if ((d & 0xc0) != 0x80) return K_NONE; t[i] = d; } u8_get(t, &c); return c; }
    if (c >= 0x80) return K_NONE;
    if (c != 27) return c;
    if (!more()) return K_NONE;
    c = byte(); if (c == 'b') return K_WLEFT; if (c == 'f') return K_WRIGHT; if (c != '[' && c != 'O') return K_NONE;
    int a[2] = { 0 }, n = 0; while (more()) {
	c = byte(); if (c < 0) return c;
	if (c >= '0' && c <= '9') { if (a[n] < 1000) a[n] = a[n] * 10 + c - '0'; }
	else if (c == ';') n = 1;
	else if (c >= 0x40 && c <= 0x7e) switch (c) {
	    case 'A': return K_UP; case 'B': return K_DOWN; case 'H': return K_HOME; case 'F': return K_END;
	    case 'C': return a[1] > 1 ? K_WRIGHT : K_RIGHT; case 'D': return a[1] > 1 ? K_WLEFT : K_LEFT;
	    case '~': return a[0] == 1 || a[0] == 7 ? K_HOME : a[0] == 4 || a[0] == 8 ? K_END : a[0] == 3 ? K_DEL : K_NONE;
	    default: return K_NONE; }
    }
    return K_NONE;
}
static bool word(int c) { return c == '_' || c >= 0x80 || (c >= '0' && c <= '9') || ((c | 32) >= 'a' && (c | 32) <= 'z'); }
static int wleft(int p) { while (p && !word(ln.c[p - 1])) p--; while (p && word(ln.c[p - 1])) p--; return p; }
static int wright(int p) { while (p < ln.n && !word(ln.c[p])) p++; while (p < ln.n && word(ln.c[p])) p++; return p; }
static void raw(void) { struct termios t = t_old; t.c_lflag &= ~(ICANON | ECHO | ISIG | IEXTEN); t.c_iflag |= ICRNL; t.c_cc[VMIN] = 1; t.c_cc[VTIME] = 0; tcsetattr(0, TCSADRAIN, &t); }
static void cooked(void) { tcsetattr(0, TCSADRAIN, &t_old); }

/* false: end of file */
static bool edit(void)
{
    int cur = 0, h = nhist; char *draft = NULL; bool ok = true;
    fflush(stdout); fflush(stderr); getcols(); prm[nprm] = 0; c0 = start_col(); row = 0; ln.n = 0; raw();
    for (;;) {
	int c = key(), old = cur, len = ln.n; bool all = false;
	if (c == '\n' || c == '\r') break;
	if (c == K_EOF || (c == 4 && !ln.n)) { ok = false; break; }
	getcols();
	switch (c) {
	case 3: redraw(ln.n); put("^C\n", 3); cooked(); ln.n = have = 0; term_col = nprm = 0; streams[1].col = 0; streams[0].npb = 0; free(draft); throw_term(atom_s("$interrupt"));
	case 26: redraw(ln.n); put("\n", 1); cooked(); kill(0, SIGTSTP); raw(); row = 0; put(prm, nprm); all = true; break;
	case K_LEFT: case 2: if (cur) cur--; while (cur && !width(ln.c[cur])) cur--; break;
	case K_RIGHT: case 6: if (cur < ln.n) cur++; while (cur < ln.n && !width(ln.c[cur])) cur++; break;
	case K_HOME: case 1: cur = 0; break;
	case K_END: case 5: cur = ln.n; break;
	case K_WLEFT: cur = wleft(cur); break;
	case K_WRIGHT: cur = wright(cur); break;
	case 8: case 127: if (cur) { int e = cur--; while (cur && !width(ln.c[cur])) cur--; cut(cur, e); } break;
	case K_DEL: case 4: if (cur < ln.n) { int e = cur + 1; while (e < ln.n && !width(ln.c[e])) e++; cut(cur, e); } break;
	case 11: ln.n = cur; break;
	case 21: cut(0, cur); cur = 0; break;
	case 23: { int e = cur; while (cur && ln.c[cur - 1] == ' ') cur--; while (cur && ln.c[cur - 1] != ' ') cur--; cut(cur, e); break; }
	case 12: put("\033[H\033[2J", 7); put(prm, nprm); row = 0; all = true; break;
	case K_UP: case 16: case K_DOWN: case 14: {
	    int d = c == K_UP || c == 16 ? -1 : 1; if (!keep || h + d < 0 || h + d > nhist) break;
	    if (h == nhist) { free(draft); draft = text(); }
	    h += d; set_line(h == nhist ? draft : hist[h]); cur = ln.n; all = true; break; }
	default:
	    if (c < 32 && c != '\t') break;
	    room(ln.n + 1); memmove(ln.c + cur + 1, ln.c + cur, (ln.n - cur) * sizeof(int)); ln.c[cur++] = c; ln.n++;
	    int r, k; where(ln.n, &r, &k);
	    if (cur == ln.n && r == row && k < cols && width(c)) { static Buf b; b.n = 0; show(c, &b); put(b.s, b.n); continue; }	/* usual typing */
	}
	if (all || cur != old || ln.n != len) redraw(cur);
    }
    if (ok) { if (cur < ln.n) redraw(ln.n); put("\n", 1); term_col = nprm = 0; }
    cooked(); free(draft); return ok;
}
static bool usable(void)
{
    static int can = -1; if (can < 0) { char *t = getenv("TERM"); can = isatty(0) && isatty(1) && t && *t && strcmp(t, "dumb"); }
    return can && !tcgetattr(0, &t_old);
}
/* one key for the tracer, without Enter. the rest of a line that the program is reading is left as it is. -1 end of file, -2 read a line instead */
int edit_key(void)
{
    if (!usable()) return -2;
    fflush(stdout); fflush(stderr); raw(); int c;
    for (;;) {
	c = key();
	if (c == 26) { put("\n", 1); cooked(); kill(0, SIGTSTP); raw(); put(prm, nprm); }
	else if (c == '\r') c = '\n';
	if (c == K_EOF || c == 4) { c = -1; break; }
	if (c == 3 || c == '\n' || c >= 32) break;
    }
    if (c == 3) put("^C", 2); else if (c > 32 && c != 127) { Buf b = { 0 }; bputc(&b, c); put(b.s, b.n); free(b.s); }
    put("\n", 1); cooked(); term_col = nprm = 0; streams[1].col = streams[2].col = 0;
    if (c == 3) throw_term(atom_s("$interrupt"));
    return c;
}
/* next character of user_input. -1 end of file, -2 not a terminal which can be edited */
int edit_getc(void)
{
    if (!have) {
	if (!usable()) return -2;
	if (!edit()) return -1;
	if (keep) add_line();
	have = 1; rd = 0;
    }
    if (rd < ln.n) return ln.c[rd++];
    have = 0; return '\n';
}
