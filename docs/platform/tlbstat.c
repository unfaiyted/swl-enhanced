// Counts misses of the TLB of one thread from outside (user code only, so perf_event_paranoid 2 is enough). AMD Zen 5 raw events.
// clang -O2 -o tlbstat tlbstat.c;  ./tlbstat <tid> <seconds>;  ./tlbstat bench
#define _GNU_SOURCE
#include <linux/perf_event.h>
#include <sys/syscall.h>
#include <sys/mman.h>
#include <sys/ioctl.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <errno.h>
static struct { const char* n; uint32_t type; uint64_t c; } E[] = {
 {"cycles", PERF_TYPE_HARDWARE, PERF_COUNT_HW_CPU_CYCLES}, {"instructions", PERF_TYPE_HARDWARE, PERF_COUNT_HW_INSTRUCTIONS},
 {"L1 dTLB miss, L2 hit", PERF_TYPE_RAW, 0x0f45}, {"walks 4K", PERF_TYPE_RAW, 0x1045}, {"walks 16K coalesced", PERF_TYPE_RAW, 0x2045}, {"walks 2M", PERF_TYPE_RAW, 0x4045} };
#define N 6
static int fd[N];
static int start(int tid) { for (int i = 0; i < N; i++) { struct perf_event_attr a = {0}; a.size = sizeof a; a.type = E[i].type; a.config = E[i].c; a.exclude_kernel = 1; a.exclude_hv = 1; a.read_format = PERF_FORMAT_TOTAL_TIME_ENABLED | PERF_FORMAT_TOTAL_TIME_RUNNING; a.disabled = 1;
  fd[i] = syscall(SYS_perf_event_open, &a, tid, -1, -1, 0); if (fd[i] < 0) { printf("%s: %s\n", E[i].n, strerror(errno)); return 0; } } for (int i = 0; i < N; i++) { ioctl(fd[i], PERF_EVENT_IOC_RESET, 0); ioctl(fd[i], PERF_EVENT_IOC_ENABLE, 0); } return 1; }
static void stop(double* v) { for (int i = 0; i < N; i++) ioctl(fd[i], PERF_EVENT_IOC_DISABLE, 0); for (int i = 0; i < N; i++) { uint64_t r[3] = {0}; if (read(fd[i], r, sizeof r) < 0) perror("read"); v[i] = r[2] ? (double)r[0] * r[1] / r[2] : 0; close(fd[i]); } }
int main(int c, char** a) {
  double v[N];
  if (c == 3) { double s = atof(a[2]); if (!start(atoi(a[1]))) return 1; usleep(s * 1e6); stop(v); for (int i = 0; i < N; i++) printf("%-22s %15.0f  %8.3f per 1000 instructions\n", E[i].n, v[i], v[i] / v[1] * 1000); printf("cycles for each walk that would make 1%% of the time: %.0f\n", v[0] / 100 / (v[3] + v[4] + v[5] + 1)); return 0; }
  printf("%5s %6s %6s %5s | %8s %8s %8s %8s %8s\n", "MB", "blocks", "pages", "huge", "cyc/load", "L2tlbhit", "walk4K", "walk16K", "walk2M");
  int mbs[] = {8, 32, 128, 256}; uint64_t rnd = 88172645463325252ull;
  for (int m = 0; m < 4; m++) for (int per = 1; per <= 8; per *= 8) for (int huge = 0; huge < 2; huge++) {
    size_t sz = (size_t)mbs[m] << 20; char* raw = mmap(0, sz + (2 << 20), PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0); char* p = (char*)(((uintptr_t)raw + (2 << 20) - 1) & ~(uintptr_t)((2 << 20) - 1)); madvise(p, sz, huge ? MADV_HUGEPAGE : MADV_NOHUGEPAGE);
    // one or eight objects in each page of 4 KB, visited in random order, each load depends on the one before
    size_t n = sz / 4096 * per; uint32_t* o = malloc(n * 4); for (size_t i = 0; i < n; i++) o[i] = i; for (size_t i = n - 1; i; i--) { rnd ^= rnd << 13; rnd ^= rnd >> 7; rnd ^= rnd << 17; size_t j = rnd % (i + 1); uint32_t t = o[i]; o[i] = o[j]; o[j] = t; }
    #define AT(k) (p + (size_t)(k) / per * 4096 + (((size_t)(k) / per * 7 + (size_t)(k) % per * 8 + 1) % 64) * 64)
    for (size_t i = 0; i < n; i++) *(void**)AT(o[i]) = AT(o[(i + 1) % n]); void* q = AT(o[0]); free(o);
    size_t turns = 1500000; for (size_t i = 0; i < n && i < turns; i++) q = *(void**)q; if (!start(0)) return 1; for (size_t i = 0; i < turns; i++) q = *(void* volatile*)q; stop(v);
    printf("%5d %6zu %6zu %5d | %8.1f %8.2f %8.2f %8.2f %8.2f%s\n", mbs[m], n, sz / 4096, huge, v[0] / turns, v[2] / turns, v[3] / turns, v[4] / turns, v[5] / turns, q ? "" : "!"); munmap(raw, sz + (2 << 20)); }
}
