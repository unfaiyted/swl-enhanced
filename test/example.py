#!/usr/bin/env -S python3 -I
"""A made-up report in the form that the next step is to have (docs/logging.md): report.txt with a summary, timeline.txt, logs, crash, perf, settings, client.txt, boxes. To build tools on before a player sends one.
Everything in it is invented: a player whose game broke in the world after a long stop, and whose launcher had stood once. usage: test/example.py <out.zip>       The same file every time."""
import os, sys, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.realpath(__file__))), 'tools')); import swlbox as B
V, R0, R1, RL = '0.1.0-pre.12', '270101-194136-07', '270101-180210-41', '270101-194120-77'; T = 134117196960000000  # 2027-01-01 19:41:36 UTC
def head(run, part, clock): return '== run %s, %s, version %s, 2027-01-01 %s, UTC-06:00, Windows 10.0.22631, up 47.2 days' % (run, part, V, clock)
def files():
    b = B.BEGINS; f = B.FAILED; n = B.name
    start = [(0, 'LOADED', 0, 0), (900, 'CORE', b, 0), (1100, 'CORE', 0, 0), (1150, 'ADDON', b, n('perf')), (1160, 'SWITCH', b, n('cores')), (1170, 'SWITCH', 0, n('cores')), (1180, 'SWITCH', b, n('latesweep')), (1185, 'SWITCH', f, n('latesweep')), (1300, 'ADDON', 0, n('perf')), (2100, 'GRAPHICS', 0, 0), (2600, 'PICTURE', 0, 0), (9000, 'LOGIN', 0, 3), (21000, 'LOADING', b, 0), (30500, 'LOADING', 0, 0), (30600, 'WORLD', 0, 3030), (30900, 'UI', 0, 1)]
    play = [(60000 + 20000 * i, 'LOADING' if i % 2 else 'WORLD', 0, 3030 + i) for i in range(55)] + [(1300000, 'STOOD', 0, 9400), (1311000, 'SWITCH', b, n('shaders'))]
    box0 = B.make(R0, started=T, track=start + play, found=[202, 502], end=2, code=0xC0000005, alive=1311020, picture=1310990, zone=3030, cores=1, steps=0x3E, loop=1311000, stood=9400, stoodAt=1300000, stoodZone=3030, module=0x1234, offset=0x5F070)
    boxl = B.make(RL, 1, 'ClientPatcher.exe', started=T - 160000000, part=2, track=[(0, 'LOADED', 0, 0), (5, 'PANELDLL', b, 0), (40, 'PANELDLL', 0, 0), (45, 'KNOWN', b, 0), (60, 'KNOWN', 0, 0), (700, 'WINDOW', 0, 0), (720, 'PICTURE', 0, 0), (1900, 'FLASH', 0, 0), (1950, 'PANEL', 0, 0), (15800, 'START', 0, 0), (15900, 'LETGO', 0, 0)], end=1, alive=15900, picture=15700)
    old = B.make('', started=T - 60000000000, version='0.1.0-pre.11', end=1, alive=900000, picture=899990, steps=0x3E)[:144]; old = old[:8] + (144).to_bytes(4, 'little') + old[12:]
    log = lambda *l: '\n'.join(l) + '\n'; o = {}
    o['report.txt'] = log('SWL Enhanced, problem report, format 2', '', '== summary', 'run: %s' % R0, 'version: %s' % V, 'made: 2027-01-01 14:05:00, UTC-06:00', 'system: Windows 10.0.22631', 'ended: crashed, after 1311 s, last picture at 1310 s, zone 3030', *('SWL-%d: %s' % (c, B.CODES[c]) for c in (202, 502)),
        'longest stop: 9400 ms, after 1300 s, zone 3030', '', '== starts', '0: game %s, crashed' % R0, '1: game %s, closed normally' % R1, '2: game (has no number), closed normally', 'launcher 0: %s, closed normally' % RL, '', '== computer', 'processor: 8 cores', 'memory: 16384 MB', '', '== what the player says', 'It stood still for a while and then it was gone.')
    lines = lambda run, path, who: ['', '== %s %s' % (who, run)] + ['%10.3f s  %s' % (ms / 1000, t) for ms, t in B.timeline(B.read(path))]
    o['timeline.txt'] = log('Times are from the start of each program.', *lines(RL, boxl, 'launcher'), *lines(R0, box0, 'game'))
    o['logs/0.log'] = log(head(R0, 'game', '13:41:36'), '13:41:36.100 swlpad loaded in <folder>/SecretWorldLegendsDX11.exe', '13:41:36.101 Windows 10.0.22631', '13:41:38.700 Present hooked', '14:03:27.020 client reported a crash')
    o['logs/1.log'] = log(head(R1, 'game', '12:02:10'), '12:02:10.100 swlpad loaded in <folder>/SecretWorldLegendsDX11.exe', '12:02:12.300 Present hooked'); o['logs/2.log'] = log('10:01:00.100 swlpad loaded in <folder>/SecretWorldLegendsDX11.exe')  # of an older version: no first line of its own
    o['logs/launcher-0.log'] = log(head(RL, 'launcher', '13:41:20'), "13:41:20.800 the launcher's window is there", '13:41:22.000 the launcher is as expected', '13:41:36.900 the controller is let go, everything is as it was'); o['logs/update.log'] = log(head(RL, 'update', '13:41:25'))
    o['crash/0.txt'] = log('The game crashed', 'when 2027-01-01 14:03:27', 'after 1311 s, last picture at 1310 s, zone 3030', 'code c0000005 reading 10', 'at SecretWorldLegendsDX11.exe+5f070', 'that is all of it')
    o['perf/spikes.csv'] = log('time,ms,zone,mark', '1300.0,9400.0,3030,'); o['settings/settings.txt'] = log('Mode=0', 'AutoUpdate=0'); o['client.txt'] = log('started, potion icon 1')
    o = {k: v.replace('\n', '\r\n').encode('ascii') for k, v in o.items()}; o.update({'boxes/0.box': box0, 'boxes/1.box': B.make(R1, started=T - 60000000000, end=1, alive=3000000, picture=2999990, track=start), 'boxes/2.box': old, 'boxes/launcher-0.box': boxl}); return o
def write(path):
    with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED) as z:
        for k, v in files().items(): z.writestr(zipfile.ZipInfo('swl-report-2027-01-01-140500/' + k, (2027, 1, 1, 14, 5, 0)), v, zipfile.ZIP_DEFLATED)
if __name__ == '__main__': write(sys.argv[1]) if len(sys.argv) == 2 else sys.exit(__doc__)
