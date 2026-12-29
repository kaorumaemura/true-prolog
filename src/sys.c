/* files, environment, random numbers, text input, and other things which SWI-Prolog has */
#include "tp.h"
#include <dirent.h>
#include <errno.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#define B(n) static bool n(Word *A)
#define ARG(i) deref(A[i])
#define RET(i, w) unify(A[i], w)
static char *str(Word w) { static Buf b[4]; static int k; Buf *t = &b[k++ & 3]; t->n = 0; DEREF(w); if (is_var(w)) inst_err(); if (!text_of(w, t)) type_err("text", w); if (!t->n) bput(t, "", 0); return t->s; }
static Int num(Word w) { DEREF(w); if (is_var(w)) inst_err(); if (TAG(w) != INT) type_err("integer", w); return IVAL(w); }
static bool io(int r, const char *act, const char *type, Word w) { if (!r) return true; if (errno == ENOENT) exist_err(type, w); perm_err(act, type, w); }
B(b_isdir) { struct stat s; return !stat(str(A[0]), &s) && S_ISDIR(s.st_mode); }
B(b_isreg) { struct stat s; return !stat(str(A[0]), &s) && !S_ISDIR(s.st_mode); }
B(b_unlink) { return io(unlink(str(A[0])), "delete", "file", ARG(0)); }
B(b_mkdir) { return io(mkdir(str(A[0]), 0777), "create", "directory", ARG(0)); }
B(b_rmdir) { return io(rmdir(str(A[0])), "delete", "directory", ARG(0)); }
B(b_rename) { char *a = str(A[0]); return io(rename(a, str(A[1])), "rename", "file", ARG(0)); }
B(b_size) { struct stat s; io(stat(str(A[0]), &s), "size", "file", ARG(0)); return RET(1, mkint(s.st_size)); }
B(b_mtime) { struct stat s; io(stat(str(A[0]), &s), "time", "file", ARG(0)); return RET(1, mkflt(s.st_mtim.tv_sec + s.st_mtim.tv_nsec / 1e9)); }
B(b_files) { DIR *d = opendir(str(A[0])); if (!d) io(-1, "open", "directory", ARG(0)); Word l = NIL; for (struct dirent *e; (e = readdir(d));) l = mkcons(atom_s(e->d_name), l); closedir(d); return RET(1, l); }
B(b_cwd) { char s[4097]; return getcwd(s, 4096) && RET(0, atom_s(strcat(s, s[1] ? "/" : ""))); }
B(b_chdir) { return io(chdir(str(A[0])), "chdir", "directory", ARG(0)); }
B(b_access) { return !access(str(A[0]), num(A[1])); }
B(b_pid) { return RET(0, MKINT(getpid())); }
B(b_sleep) { Word w = eval(A[0]); double d = num_d(w); if (d > 0) { struct timespec t = { (time_t)d, (long)((d - (time_t)d) * 1e9) }; fflush(NULL); nanosleep(&t, NULL); } return true; }
B(b_shell) { char *c = str(A[0]); fflush(NULL); int r = system(c); return RET(1, MKINT(WIFEXITED(r) ? WEXITSTATUS(r) : 128 + WTERMSIG(r))); }
B(b_setenv) { char *a = str(A[0]); setenv(a, str(A[1]), 1); return true; }
B(b_unsetenv) { unsetenv(str(A[0])); return true; }
B(b_seed) { Word w = ARG(0); struct timespec s; clock_gettime(CLOCK_REALTIME, &s); arith_seed(TAG(w) == INT ? (unsigned long)IVAL(w) : (unsigned long)(s.tv_nsec ^ s.tv_sec << 30 ^ getpid())); return true; }
/* hash of a ground term. same as long as the program runs, and in the next run */
static uint64_t hash(Word t)
{
    uint64_t h = 14695981039346656037UL;
#define MIX(x) (h = (h ^ (x)) * 0x100000001b3UL, h ^= h >> 31)
    for (;;) {
	DEREF(t); Word *p = PTR(t); int n;
	switch (TAG(t)) {
	case ATM: MIX(atoms[AIDX(t)].hash); return h;
	case BOX: for (unsigned i = 0; i <= HSIZE(*p); i++) MIX(p[i]); return h;
	case LST: MIX(2); n = 2; break;
	case STR: n = FARITY(*p); MIX(atoms[AIDX(FNAME(*p))].hash + n); p++; break;
	default: MIX(t); return h;
	}
	check_c(); for (; n > 1; n--) MIX(hash(*p++));
	t = *p;
    }
}
B(b_hash) { if (!ground(A[0])) return true; Word t = ARG(0); if (is_cyclic(t)) type_err("acyclic_term", t); return RET(1, MKINT((Int)(hash(t) & 0xffffff))); }
/* ---- text input ---- */
static Stream *ins(Word w) { DEREF(w); Stream *s = in_stream(w == NIL ? 0 : w); if (s->tty) fflush(stdout); return s; }
B(b_line)	/* '$read_line'(S, String, End): End = 10 or -1 */
{
    Stream *s = ins(A[0]); static Buf b; b.n = 0; bput(&b, "", 0); int c; while ((c = sgetc(s)) >= 0 && c != '\n') if (s->binary) { char x = c; bput(&b, &x, 1); } else bputc(&b, c);
    return RET(1, mkstg(b.s, b.n)) && RET(2, MKINT(c));
}
B(b_readn)	/* '$read_n'(S, N, String): N < 0: all */
{ Stream *s = ins(A[0]); static Buf b; b.n = 0; bput(&b, "", 0); int c; for (Int n = num(A[1]); n && (c = sgetc(s)) >= 0; n--) bputc(&b, c); return RET(2, mkstg(b.s, b.n)); }
B(b_openstr) { char *t = str(A[0]); int i = new_stream(); Stream *s = &streams[i]; s->mlen = strlen(t); s->mem = memcpy(malloc(s->mlen + 1), t, s->mlen + 1); s->mode = atom_s("read"); return RET(1, mkstream(i)); }
B(b_setalias) { Word a = ARG(1); Stream *s = NULL; Word w = ARG(0); if (is_atom(w)) { for (int i = 255; i >= 0; i--) if (streams[i].used && streams[i].alias == w) { s = &streams[i]; break; } } else if (TAG(w) == STR) { Int i = num(PTR(w)[1]); if (i >= 0 && i < 256 && streams[i].used) s = &streams[i]; } if (!s) exist_err("stream", w); if (is_atom(a)) s->alias = a; return true; }
B(b_key) { Stream *s = streams; int c = s->tty ? edit_key() : -2; return c != -2 && RET(0, MKINT(c)); }	/* fails: read a line */
B(b_trap) { set_trap(num(A[0])); return true; }
B(b_trace_on) { return M.trap; }
B(b_hist) { edit_hist(num(A[0])); return true; }
/* ---- terms ---- */
B(b_same) { Word a = ARG(0), b = ARG(1); return a == b || (TAG(a) == BOX && TAG(b) == BOX && !compare(a, b)); }
B(b_dup) { Word t = ARG(0); return RET(1, is_atomic(t) ? t : copy_term(t, true)); }
B(b_single)	/* term_singletons(T, Vars): variables which are found once */
{
    Word v = term_vars(A[0], NIL); if (is_cyclic(ARG(0))) return RET(1, NIL);
    Int n = list_len(v); Word *c = malloc((n + 1) * 8); int *k = calloc(n + 1, sizeof(int)); Int i = 0; for (Word l = v; TAG(l) == LST; l = deref(PTR(l)[1])) c[i++] = deref(PTR(l)[0]);
    Word *old = malloc((n + 1) * 8); for (i = 0; i < n; i++) { old[i] = *PTR(c[i]); *PTR(c[i]) = (Word)i << 3 | MRK; }
    size_t ns = 0, cs = 64; Word *s = malloc(cs * 8); s[ns++] = A[0];
    while (ns) { Word t = s[--ns]; while (TAG(t) == REF) t = *(Word *)t; int m; Word *p = PTR(t); if (TAG(t) == MRK) { k[t >> 3]++; continue; } if (TAG(t) == LST) m = 2; else if (TAG(t) == STR) m = FARITY(*p++); else continue; if (ns + m > cs) s = realloc(s, (cs = (ns + m) * 2) * 8); while (m-- > 0) s[ns++] = p[m]; }
    for (i = 0; i < n; i++) *PTR(c[i]) = old[i];
    Int m = 0; for (i = 0; i < n; i++) if (k[i] == 1) c[m++] = c[i]; Word r = mklist(c, m, NIL); free(c); free(k); free(old); free(s); return RET(1, r);
}
B(b_unknown)	/* '$unknown'(Module, Goal) */
{ Word m = ARG(0), g = ARG(1); Pred *p = mpred(m, is_atom(g) ? functor(g, 0) : TAG(g) == LST ? F_dot : *PTR(g)); if (fl_unknown) return false; M.cur = p; exist_err("procedure", pi_of(p->fun)); }
/* '$strftime'(Format, Year, Mon, Day, H, M, S, Offset, Zone, Atom) */
B(b_strftime)
{
    struct tm t = { .tm_year = num(A[1]) - 1900, .tm_mon = num(A[2]) - 1, .tm_mday = num(A[3]), .tm_hour = num(A[4]), .tm_min = num(A[5]), .tm_sec = num(A[6]) };
    time_t x = timegm(&t); gmtime_r(&x, &t); t.tm_gmtoff = -num(A[7]); t.tm_zone = str(A[8]); char b[4096]; size_t n = strftime(b, sizeof b, str(A[0]), &t); return RET(9, atom_n(b, n));
}
B(b_timegm) { struct tm t = { .tm_year = num(A[0]) - 1900, .tm_mon = num(A[1]) - 1, .tm_mday = num(A[2]), .tm_hour = num(A[3]), .tm_min = num(A[4]) }; return RET(5, mkint(timegm(&t))); }
B(b_gmtime)	/* '$gmtime'(Sec, date fields..., isdst, offset, zone) of UTC (Kind 0) or local (1) */
{
    time_t x = num(A[0]); struct tm t; bool loc = num(A[1]); if (loc) localtime_r(&x, &t); else gmtime_r(&x, &t);
    return RET(2, MKINT(t.tm_year + 1900L)) && RET(3, MKINT(t.tm_mon + 1)) && RET(4, MKINT(t.tm_mday)) && RET(5, MKINT(t.tm_hour)) && RET(6, MKINT(t.tm_min)) && RET(7, MKINT(t.tm_sec)) && RET(8, MKINT(-t.tm_gmtoff)) && RET(9, atom_s(loc ? t.tm_zone : "UTC")) && RET(10, t.tm_isdst > 0 ? ATOM(true) : ATOM(false));
}
void init_sys(void)
{
    static const struct { const char *n; int a; CFun f; } d[] = {
	{"exists_directory",1,b_isdir},{"$is_file",1,b_isreg},{"delete_file",1,b_unlink},{"make_directory",1,b_mkdir},{"delete_directory",1,b_rmdir},{"rename_file",2,b_rename},{"size_file",2,b_size},{"time_file",2,b_mtime},
	{"directory_files",2,b_files},{"$cwd",1,b_cwd},{"chdir",1,b_chdir},{"$access",2,b_access},{"$pid",1,b_pid},{"sleep",1,b_sleep},{"shell",2,b_shell},{"setenv",2,b_setenv},{"unsetenv",1,b_unsetenv},
	{"$seed",1,b_seed},{"term_hash",2,b_hash},{"$hist",1,b_hist},{"$key",1,b_key},{"$trap",1,b_trap},{"$trace_on",0,b_trace_on},{"$read_line",3,b_line},{"$read_n",3,b_readn},{"open_string",2,b_openstr},{"$set_alias",2,b_setalias},
	{"same_term",2,b_same},{"duplicate_term",2,b_dup},{"term_singletons",2,b_single},{"$unknown",2,b_unknown},{"$strftime",10,b_strftime},{"$timegm",6,b_timegm},{"$gmtime",11,b_gmtime} };
    for (size_t i = 0; i < sizeof d / sizeof *d; i++) defdet(d[i].n, d[i].a, d[i].f);
}
