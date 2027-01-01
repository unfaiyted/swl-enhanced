# Nobody calculates with the clock by hand where the sign or the 0 matters: src/due.h does (it says why). Looks through src/ and addons/ for the forms that were wrong between day 25 and day 50 after Windows was started.
import os, re, sys
clock = r'(?:GetTickCount\(\)|timeGetTime\(\)|(?:\w+\.)?(?:now|tick|g_tick))'
bad = [(re.compile(r'\((?:LONG|int32_t|int|long)\) ?\(' + clock + r' - [\w.\->*]+\)'), 'a difference of times with a sign'),
       (re.compile(r'\((?:LONG|int32_t|int|long)\) ?\(t - [\w.\->*]+\) ?(?:<|>|<=|>=) ?'), 'a difference of times with a sign'),
       (re.compile(r'\((?:LONG|int32_t|int|long)\) ?' + clock + r' - '), 'a difference of times with a sign'),
       (re.compile(clock + r' \| 1\b'), 'a time moved ahead: due::stamp'), (re.compile(r'\bDWORD t = [^;]*\| 1;'), 'a time moved ahead: due::stamp'),
       (re.compile(r'(?:GetTickCount\(\)|\btick) (?:<|>|<=|>=) \w*(?:next\w*|[uU]ntil|At)\b'), 'two times compared'), (re.compile(r'GetTickCount64'), 'another clock')]
def look(text): return [(what, m.group(0)) for form, what in bad for m in form.finditer(text)]
wrong = ['if ((LONG)(now - next) < 0) return;', '(LONG)(GetTickCount() - g_at) >= 400', '(int32_t)(in.now - again) < 0', '(int)(t - next) >= 0', '(LONG)now - g_drawn', 'at = GetTickCount() | 1;', 'if (tick < nextLook)']
right = ['if (!due::at(now, next)) return;', 'int n = (int)(t - e); if (n)', 'now - since > 100', '(LONG)(n - TAIL)', 'if (t <= end)']
fail = [w for w in wrong if not look(w)] + [r for r in right if look(r)]
for w in fail: print('FAIL this check does not work:', w)
for root in ('src', 'addons'):
    for d, _, files in os.walk(root):
        for f in sorted(files):
            p = os.path.join(d, f)
            if not f.endswith(('.h', '.cpp')) or p == 'src/due.h': continue
            for i, l in enumerate(open(p, encoding='utf-8', errors='replace'), 1):
                for what, found in look(l.split(' // ')[0]):
                    if p in ('src/session.h', 'src/run.h') and 'GetTickCount64' in found: continue  # when Windows was started
                    fail.append(p); print(f'FAIL {p}:{i}: {what}: {found}')
if not fail: print('ok   the clock is only calculated with in src/due.h')
sys.exit(bool(fail))
