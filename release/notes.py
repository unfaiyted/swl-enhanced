# Prints the text of a release: the section of CHANGELOG.md for that version, what is under "## 0.1.0" (a date or a title may follow) up to the next "## ", and then how to install it (how.md).
# A test version (0.1.0-pre.1) without a section of its own gets the one of what is not released yet. usage: notes.py <version>
import sys, re, os
v = sys.argv[1].lstrip('v'); at = os.path.dirname(os.path.abspath(__file__)); read = lambda n: open(os.path.join(at, n), encoding='utf-8').read(); log = read('../CHANGELOG.md'); test = '-' in v
def section(name): m = re.search(r'^## %s(?=[\s,:(]|$)[^\n]*\n(.*?)(?=^## |\Z)' % name, log, re.M | re.S); return m[1].strip() if m else ''
text = section('v?' + re.escape(v)) or (test and section('Not released'))
if not text: sys.exit('CHANGELOG.md has no section "## %s" with something in it' % v)
if len(text) > 90000: text = text[:90000].rsplit('\n', 1)[0] + '\n\n(More is in CHANGELOG.md.)' # GitHub takes 125,000 letters
raw = 'https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/'
print(text + '\n' + read('how.md').replace('@WINDOWS@', '& ([scriptblock]::Create((irm %sinstall.ps1))) -Pre' % raw if test else 'irm %sinstall.ps1 | iex' % raw).replace('@LINUX@', 'curl -fsSL %sget.sh | bash%s' % (raw, ' -s -- pre' if test else ''))
      .replace('@KIND@', 'This is a **test version**. The line takes the newest one of these, and remembers that you want them.' if test else 'The line takes the newest finished version, and the same line again updates.'))
