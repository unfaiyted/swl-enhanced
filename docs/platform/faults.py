# page faults and waiting of the busiest threads, read only: python3 -I faults.py <seconds>
import subprocess,re,sys,time,os
best=(0,0)
for q in subprocess.run(['pgrep','-f','SecretWorldLegendsDX11.exe'],capture_output=True,text=True).stdout.split():
    try: best=max(best,(int(re.search(r'VmRSS:\s+(\d+)',open(f'/proc/{q}/status').read())[1]),int(q)))
    except Exception: pass
p=best[1]
def snap():
    r={}
    for t in os.listdir(f'/proc/{p}/task'):
        try:
            s=open(f'/proc/{p}/task/{t}/stat').read(); n=s[s.index('(')+1:s.rindex(')')]; f=s[s.rindex(')')+2:].split(); q=open(f'/proc/{p}/task/{t}/schedstat').read().split()
            r[t]=(n,int(f[7]),int(f[9]),int(f[11]),int(f[12]),int(q[0]),int(q[1]),int(f[36]))
        except Exception: pass
    return r
T=float(sys.argv[1]); a=snap(); t0=time.time(); v0=open('/proc/vmstat').read(); time.sleep(T); b=snap(); dt=time.time()-t0; v1=open('/proc/vmstat').read()
print(f'{"thread":18}{"minor/s":>9}{"major/s":>9}{"major since start":>18}{"user%":>7}{"sys%":>7}{"ran%":>7}{"ready, no cpu %":>16} cpu')
for t,x in sorted(b.items(),key=lambda x:-(x[1][5]-a.get(x[0],x[1])[5]))[:9]:
    y=a.get(t,x); print(f'{x[0]:18}{(x[1]-y[1])/dt:9.1f}{(x[2]-y[2])/dt:9.1f}{x[2]:18}{(x[3]-y[3])/dt:7.1f}{(x[4]-y[4])/dt:7.1f}{(x[5]-y[5])/dt/1e7:7.1f}{(x[6]-y[6])/dt/1e7:16.2f} {x[7]}')
g=lambda v,k:int(re.search(rf'^{k} (\d+)',v,re.M)[1])
for k in ('pswpin','pswpout','thp_fault_alloc','thp_fault_fallback','thp_collapse_alloc','compact_stall'): print(k,g(v1,k)-g(v0,k),end='  ')
print()
