# Prints the section of CHANGELOG.md for one version: what is under "## 0.1.0" (a date or a title may follow) up to the next "## ". usage: notes.py <version>
import sys, re, os
v = sys.argv[1].lstrip('v'); text = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../CHANGELOG.md'), encoding='utf-8').read()
m = re.search(r'^## v?%s(?=[\s,:(]|$)[^\n]*\n(.*?)(?=^## |\Z)' % re.escape(v), text, re.M | re.S)
if not m or not m[1].strip(): sys.exit('CHANGELOG.md has no section "## %s" with something in it' % v)
print(m[1].strip())
