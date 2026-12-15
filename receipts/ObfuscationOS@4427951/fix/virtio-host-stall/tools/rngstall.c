// LD_PRELOAD shim: every STALL_EVERY-th read() of QEMU's rng-random source file
// (/dev/urandom) sleeps STALL_MS first, a host entropy backend stall. The
// virtio-rng request it serves completes only once the read returns, while the
// guest monotonic clock (host time under TCG) keeps running.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
static atomic_int source_fd = -1;
static atomic_long reads;
static void note(const char *path, int fd)
{
    if (fd >= 0 && path && strcmp(path, "/dev/urandom") == 0) atomic_store(&source_fd, fd);
}
#define OPEN_WRAP(name, ...)                                                  \
    int name(__VA_ARGS__, int flags, ...)                                     \
    {                                                                         \
        static int (*real)();                                                 \
        if (!real) real = dlsym(RTLD_NEXT, #name);                            \
        mode_t mode = 0;                                                      \
        if (flags & (O_CREAT | O_TMPFILE)) { va_list ap; va_start(ap, flags); \
            mode = va_arg(ap, mode_t); va_end(ap); }                          \
        int fd = OPEN_CALL;                                                   \
        note(path, fd);                                                       \
        return fd;                                                            \
    }
#define OPEN_CALL real(path, flags, mode)
OPEN_WRAP(open, const char *path)
OPEN_WRAP(open64, const char *path)
#undef OPEN_CALL
#define OPEN_CALL real(dirfd, path, flags, mode)
OPEN_WRAP(openat, int dirfd, const char *path)
OPEN_WRAP(openat64, int dirfd, const char *path)
ssize_t read(int fd, void *buffer, size_t count)
{
    static ssize_t (*real)(int, void *, size_t);
    if (!real) real = dlsym(RTLD_NEXT, "read");
    if (fd >= 0 && fd == atomic_load(&source_fd))
    {
        static long every = -1, ms = 0;
        if (every < 0) { const char *e = getenv("STALL_EVERY"), *m = getenv("STALL_MS");
            every = e ? atol(e) : 0; ms = m ? atol(m) : 0; }
        const long n = atomic_fetch_add(&reads, 1) + 1;
        const char *log = getenv("STALL_LOG");
        FILE *f = log ? fopen(log, "a") : 0;
        const int stall = every > 0 && n % every == 0;
        if (f) { fprintf(f, "RNG_SHIM read=%ld count=%zu%s\n", n, count, stall ? " stalled" : ""); fclose(f); }
        if (stall) { struct timespec t = {ms / 1000, (ms % 1000) * 1000000L}; nanosleep(&t, 0); }
    }
    return real(fd, buffer, count);
}
