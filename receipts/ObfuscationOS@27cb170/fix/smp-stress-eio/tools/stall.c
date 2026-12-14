// LD_PRELOAD shim: every STALL_EVERY-th fdatasync/fsync sleeps STALL_MS first (a host flush stall).
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>
#include <stdio.h>
static atomic_long calls;
static void maybe_stall(const char *what)
{
    static long every = -1, ms = 0;
    if (every < 0) { const char *e = getenv("STALL_EVERY"), *m = getenv("STALL_MS");
        every = e ? atol(e) : 0; ms = m ? atol(m) : 0; }
    long n = atomic_fetch_add(&calls, 1) + 1;
    if (every > 0 && n % every == 0) {
        const char *log = getenv("STALL_LOG");
        FILE *f = log ? fopen(log, "a") : 0;
        if (f) { fprintf(f, "STALL_SHIM %s call=%ld sleeping %ldms\n", what, n, ms); fclose(f); }
        struct timespec t = {ms / 1000, (ms % 1000) * 1000000L}; nanosleep(&t, 0);
    }
}
int fdatasync(int fd) { static int (*real)(int); if (!real) real = dlsym(RTLD_NEXT, "fdatasync"); maybe_stall("fdatasync"); return real(fd); }
int fsync(int fd) { static int (*real)(int); if (!real) real = dlsym(RTLD_NEXT, "fsync"); maybe_stall("fsync"); return real(fd); }
