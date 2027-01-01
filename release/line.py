# Puts the three WINDOWS-*.cmd into the package, with the line to paste that they show where Windows runs no scripts. usage: line.py <package> <version>
import sys, os
to, v = sys.argv[1:]; at = os.path.dirname(os.path.abspath(__file__)); url = 'https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1'
more = lambda word: '& ([scriptblock]::Create((irm %s))) -%s' % (url, word)
for n, line in ('install', more('Pre') if '-' in v else 'irm %s | iex' % url), ('remove', more('Remove')), ('report', more('Report')):
    s = open('%s/WINDOWS-%s.cmd' % (at, n), newline='').read(); assert s.count('@LINE@') == 1
    open('%s/WINDOWS-%s.cmd' % (to, n), 'w', newline='').write(s.replace('@LINE@', line.replace('&', '^&').replace('|', '^|'))) # cmd.exe wants ^ before these
