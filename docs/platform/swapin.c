// what it costs to get memory back from swap: own memory is sent out (MADV_PAGEOUT) and fetched again
#define _GNU_SOURCE
#include <sys/mman.h>
#include <sys/resource.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <time.h>
#include <unistd.h>
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e6+t.tv_nsec/1e3;}
static int cmp(const void*a,const void*b){double x=*(double*)a-*(double*)b;return x<0?-1:x>0;}
static long in(char*p,size_t n){static unsigned char v[1<<16];mincore(p,n,v);long k=0;for(size_t i=0;i<n/4096;i++)k+=v[i]&1;return k;}
int main(){size_t S=32<<20,n=S/4096;char*r=mmap(0,S+(2<<20),3,MAP_PRIVATE|MAP_ANONYMOUS,-1,0),*p=(char*)(((uintptr_t)r+(2<<20)-1)&~(uintptr_t)((2<<20)-1));madvise(p,S,MADV_NOHUGEPAGE);srand(1);
 for(size_t i=0;i<S/4;i++)((int*)p)[i]=i%4?(int)(i/64):rand();
 static double d[1<<16];for(int m=0;m<3;m++){if(m==2)madvise(p,S,MADV_HUGEPAGE);madvise(p,S,MADV_PAGEOUT);usleep(300000);long left=in(p,S);struct rusage a,b;getrusage(RUSAGE_SELF,&a);double t=now();
  if(m==1)madvise(p,S,MADV_WILLNEED);if(m==2){int bad=0;for(size_t o=0;o<S;o+=2<<20)bad+=madvise(p+o,2<<20,25)!=0;printf("  collapse refused %d\n",bad);}double g=now()-t;
  for(size_t i=0;i<n;i++){size_t k=i*7919%n;double u=now();*(volatile char*)(p+k*4096);d[i]=now()-u;}t=now()-t;getrusage(RUSAGE_SELF,&b);qsort(d,n,8,cmp);
  printf("%-36s still in %ld of %zu; the call %.1f ms, all %.1f ms; a page: middle %.2f, 99%% %.2f, longest %.0f us; major faults %ld\n",(char*[]){"touched one by one","MADV_WILLNEED, then touched","MADV_COLLAPSE, then touched"}[m],left,n,g/1e3,t/1e3,d[n/2],d[n*99/100],d[n-1],b.ru_majflt-a.ru_majflt);}
}
