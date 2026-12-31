# Stands in for GitHub's releases on this computer: each folder in <folder> named after a version is one, with the files in it. Finished versions are those without a dash, as in the workflow.
# usage: server.py <folder> <log>     The first line of the log is the port, then each question with its User-Agent. A file "sleep" in the folder: it answers that many seconds late; "busy": it refuses as GitHub does when it is asked too often; "cut": a download breaks off in the middle; "elsewhere": it sends downloads on to a stranger; "ill": it has the versions, but answers 503 to downloads
import http.server, json, os, sys, time, urllib.parse
at, log = sys.argv[1:]; note = lambda s: open(log, 'a').write(s + '\n'); num = lambda v: tuple(int(x) if x.isdigit() else -1 for x in v.replace('-', '.').split('.'))
class H(http.server.BaseHTTPRequestHandler):
    def log_message(s, *a): pass
    def do_GET(s):
        note('%s | %s | %s' % (s.path, s.headers.get('User-Agent'), ','.join(sorted(k for k in s.headers if k not in ('Host', 'User-Agent', 'Connection', 'Accept', 'Accept-Encoding')))))
        if os.path.exists(at + '/sleep'): time.sleep(float(open(at + '/sleep').read()))
        p = urllib.parse.unquote(urllib.parse.urlparse(s.path).path).replace('/repos/unfaiyted/swl-enhanced', ''); here = 'http://127.0.0.1:%d/' % s.server.server_port
        if p.startswith('/unfaiyted/swl-enhanced/releases/download/v'): # GitHub sends a download on to another address
            s.send_response(302); s.send_header('Location', 'https://%s/files/%s' % ('example.org' if os.path.exists(at + '/elsewhere') else 'release-assets.githubusercontent.com', p[43:])); s.send_header('Content-Length', '0'); s.end_headers(); return
        rel = lambda v: dict(tag_name='v' + v, draft=False, prerelease='-' in v, body='what is new, "tag_name":"v9.9.9"', assets=[dict(name=f, browser_download_url=here + 'files/%s/%s' % (v, f)) for f in sorted(os.listdir(at + '/' + v))])
        all_ = sorted((v for v in os.listdir(at) if os.path.isdir(at + '/' + v)), key=num); done = [v for v in all_ if '-' not in v]; code, body = 200, None
        if os.path.exists(at + '/busy') and not p.endswith(('.sh', '.ps1')): code = 403
        elif p.startswith('/files/') and os.path.exists(at + '/ill'): code = 503
        elif p == '/releases': body = json.dumps([rel(v) for v in all_])
        elif p == '/releases/latest' and done: body = json.dumps(rel(done[-1]))
        elif p.startswith('/releases/tags/v') and p[16:] in all_: body = json.dumps(rel(p[16:]))
        elif p.startswith('/files/') and '..' not in p and os.path.isfile(at + p[6:]): body = open(at + p[6:], 'rb').read()
        elif os.path.isfile(at + p) and '..' not in p and p.count('/') == 1 and p != '/': body = open(at + p, 'rb').read()
        else: code = 404
        body = body if body is not None else '{"message":"no"}'; body = body if isinstance(body, bytes) else body.encode()
        try: s.send_response(code); s.send_header('Content-Type', 'application/octet-stream' if p.endswith('.zip') or p.endswith('SUMS') else 'text/plain; charset=utf-8' if p.endswith(('.ps1', '.sh')) else 'application/json; charset=utf-8'); s.send_header('Content-Length', str(len(body))); s.end_headers(); s.wfile.write(body[:len(body) // 2] if p.endswith('.zip') and os.path.exists(at + '/cut') else body)
        except OSError: pass
S = http.server.ThreadingHTTPServer(('127.0.0.1', 0), H); note(str(S.server_port)); S.serve_forever()
