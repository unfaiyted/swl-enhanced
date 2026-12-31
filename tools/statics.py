# In the game a class does not have the static functions of the class it extends. The compiler knows better and puts the right one in, but not where we go through _global at run time: such a call answers undefined, silently.
import re,glob,os,collections,sys
H=os.path.dirname(os.path.abspath(__file__)); R=os.path.join(H,'..','ui',''); A=os.path.join(H,'..','ui','api','secretworldlegends','src','com','')
KNOWN={('Inventory','CreateACGItemFromTemplate'),('Inventory','GetItemXPForLevel')} # both callers have a way of their own when it is missing
own={}; par={}
for f in glob.glob(A+'**/*.as',recursive=True):
    s=open(f,errors='replace').read(); m=re.search(r'class\s+([\w.]+)(?:\s+extends\s+([\w.]+))?',s)
    if not m: continue
    n=m[1].split('.')[-1]; own.setdefault(n,set()).update(re.findall(r'\bstatic\s+(?:public\s+|private\s+)?(?:function|var)\s+(\w+)',s)); par[n]=(m[2] or '').split('.')[-1]
def up(c,x):
    c=par.get(c)
    while c in own:
        if x in own[c]: return c
        c=par.get(c)
bad=collections.defaultdict(set)
for f in glob.glob(R+'SwlPad*.as'):
    s=re.sub(r'(?m)//[^\n]*$','',open(f,errors='replace').read()); al={}
    for n,c in re.findall(r'function\s+(\w+)\(\)[^{]{0,20}\{\s*return\s+_global\.com\.(?:\w+\.)*(\w+)\s*;',s): al[n+'()']=c
    for n,c in re.findall(r'var\s+(\w+)(?::\w+)?\s*=\s*_global\.com\.(?:\w+\.)*([A-Z]\w+)\s*;',s): al[n]=c
    calls=re.findall(r'_global\.com\.(?:\w+\.)+?([A-Z]\w+)\.(\w+)',s)
    for k,c in al.items(): calls+=[(c,x) for x in re.findall(r'(?<![\w.])'+re.escape(k)+r'\.(\w+)',s)]
    for c,x in calls:
        if c in own and x not in own[c] and up(c,x): bad[(c,x,up(c,x))].add(os.path.basename(f))
if not own: print('statics: the interface of the game is not here, nothing checked'); sys.exit(0)
new=[(k,f) for k,f in sorted(bad.items()) if k[:2] not in KNOWN]
for k,f in new: print('%s.%s is not there at run time, only %s has it: %s'%(k[0],k[1],k[2],', '.join(sorted(f))))
sys.exit(1 if new else 0)
