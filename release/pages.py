# Refuses pages that point to nothing: every picture and every local link in README.md, CHANGELOG.md and docs/*.md must be a file of the repository, and every #heading must be there.
# A picture that only lies on this disk does not count, nor one with other capitals: on GitHub it would be missing. usage: pages.py [folder of the repository]
import sys, os, re, glob, subprocess, urllib.parse
root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
files = set(subprocess.run(['git', '-C', root, 'ls-files', '-z'], capture_output=True, text=True, check=True).stdout.split('\0')) - {''}
files = {f for f in files if os.path.exists(os.path.join(root, f))}; folders = {'.'} | {'/'.join(f.split('/')[:i]) for f in files for i in range(1, f.count('/') + 1)}
def plain(t):
    """without code, where a bracket is no link"""
    t = re.sub(r'^([ >]*)(```+|~~~+).*?^[ >]*\2[ \t]*$', '', t, flags=re.S | re.M); t = re.sub(r'<!--.*?-->', '', t, flags=re.S); return re.sub(r'(?<!`)(`+)(?!`)(.+?)(?<!`)\1(?!`)', 'x', t)
def headings(t):
    """what GitHub calls them in a link"""
    t = re.sub(r'^([ >]*)(```+|~~~+).*?^[ >]*\2[ \t]*$', '', t, flags=re.S | re.M); seen, out = {}, set(re.findall(r'<a (?:id|name)="(.+?)"', t))
    for h in re.findall(r'^#{1,6}[ \t]+(.+?)[ \t#]*$', t, re.M):
        h = re.sub(r'!?\[(.*?)\]\(.*?\)', r'\1', h); h = re.sub(r'[^\w\- ]', '', h.lower()).replace(' ', '-'); n = seen.get(h, 0); seen[h] = n + 1; out.add(h if not n else '%s-%d' % (h, n))
    return out
read = lambda f: open(os.path.join(root, f), encoding='utf-8').read()
pages = sorted(f for f in files if f in ('README.md', 'CHANGELOG.md') or re.fullmatch(r'docs/[^/]+\.md', f)); bad, n = [], 0
for p in pages:
    t = plain(read(p)); links = re.findall(r'\]\(\s*<?([^()\s>]+(?:\([^()\s]*\))?)>?(?:\s+"[^"]*")?\s*\)', t) + re.findall(r'<(?:img|video|source|a)\b[^>]*?(?:src|href)="(.+?)"', t) + re.findall(r'^\[[^\]]+\]:\s*(\S+)', t, re.M)
    for l in links:
        if re.match(r'[a-z][a-z0-9+.-]*:|//', l, re.I): continue
        n += 1; path, _, head = urllib.parse.unquote(l).partition('#'); f = os.path.normpath(os.path.join(os.path.dirname(p), path)) if path else p
        if f not in files and f.rstrip('/') not in folders: bad.append('%s: %s is not in the repository' % (p, l))
        elif head and f.endswith('.md') and head.lower() not in headings(read(f)): bad.append('%s: %s has no such heading' % (p, l))
for b in bad: print('  ' + b)
if not pages: bad = ['no pages']
print('%d pages, %d local links and pictures: %s' % (len(pages), n, 'REFUSED, %d point to nothing' % len(bad) if bad else 'all there')); sys.exit(bool(bad))
