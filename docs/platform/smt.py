# where the drawing thread runs and what its core's other half does: python3 -I smt.py <seconds>
import os,re,subprocess,sys,time,collections
best=(0,0)
for q in subprocess.run(['pgrep','-f','SecretWorldLegendsDX11.exe'],capture_output=True,text=True).stdout.split():
    try: best=max(best,(int(re.search(r'VmRSS:\s+(\d+)',open(f'/proc/{q}/status').read())[1]),int(q)))
    except Exception: pass
p=best[1]; T={}
for t in os.listdir(f'/proc/{p}/task'):
    c=open(f'/proc/{p}/task/{t}/comm').read().strip()
    if c.startswith('Cheetah - Rend') or c in('Main Thread','dxvk-cs','dxvk-submit'): T[c]=t
def st(t):
    s=open(f'/proc/{p}/task/{t}/stat').read(); f=s[s.rindex(')')+2:].split(); return f[0],int(f[36])
def busy(): return {int(l.split()[0][3:]):(sum(map(int,l.split()[1:4]))+int(l.split()[6])+int(l.split()[7])) for l in open('/proc/stat') if re.match(r'cpu\d',l)}
sib={i:(i+12)%24 for i in range(24)}; n=0;fast=0;by=collections.Counter();moves=0;last=None;B=collections.Counter();e=time.time()+float(sys.argv[1]);r=[k for k in T if k.startswith('Cheetah')][0]; b0=busy(); sb=0
while time.time()<e:
    s={k:st(t) for k,t in T.items()}; c=s[r][1]; n+=1; fast+=c in(0,1,2,3,12,13,14,15); moves+= last is not None and c!=last; last=c
    for k,(z,q) in s.items():
        if k!=r and z=='R' and q==sib[c]: by[k]+=1
    time.sleep(.02)
    if n%10==0:
        b1=busy(); 
        sb+=b1[sib[c]]-b0[sib[c]]; b0=b1
print('looks',n,'on fast cores %.0f%%'%(100*fast/n),'moved between looks %.0f%%'%(100*moves/n),'other half held by:',{k:'%.0f%%'%(100*v/n) for k,v in by.items()},'other half busy at all (rough) %.0f%%'%(sb/float(sys.argv[1])))
