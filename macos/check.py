"""Smoke-test a packaged engine on this Mac using an isolated data directory."""
import http.cookiejar, json, os, pathlib, re, secrets, subprocess, sys, tempfile, urllib.request, urllib.error, select

from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread

class Console(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/api/jb/saves":
            return self.send_error(404)
        body = json.dumps({"ok": True, "saves": [
            {"titleId": "PPSA38500", "saveName": "sdimg_SAVEDATASARC0001", "isStory": True}
        ]}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

app = pathlib.Path(sys.argv[1]).resolve()
with tempfile.TemporaryDirectory() as d:
    token = secrets.token_urlsafe(32)
    env = dict(os.environ, SAVEGARAGE_NO_BROWSER='1', SAVEGARAGE_DATA=d, SAVEGARAGE_TOKEN=token,
               SAVEGARAGE_PORT='0', SAVEGARAGE_HOST='127.0.0.1', SAVEGARAGE_LIFELINE='stdin')
    p = subprocess.Popen([app/'Contents/MacOS/SlotwaveEngine'], env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, cwd=d)
    try:
        assert select.select([p.stdout],[],[],25)[0], 'Startup timeout'
        line = p.stdout.readline().decode().strip()
        print(line, flush=True)
        url = re.fullmatch(r'Save Garage running: (http://127\.0\.0\.1:\d+)', line)[1]
        client = urllib.request.build_opener(urllib.request.ProxyHandler({}),urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))
        def get(path):
            return client.open(url + path,timeout=10).read()
        try:
            get('/api/state')
            raise AssertionError("Unauthenticated access")
        except urllib.error.HTTPError as e:
            assert e.code == 403
        html = get('/?sg_token='+token).decode()
        assert '<title>Slotwave' in html
        for asset in re.findall(r'(?:src|href)="([^":?#]+\.(?:js|css|svg|woff2))"',html):
            assert get('/'+asset)
        assert b'Slotwave workspace' in get('/styles.css')
        assert b'Open a save' in get('/app.js') and b'<svg' in get('/coast.svg')
        state = json.loads(get('/api/state'))
        print('version',state['version'], 'missing UI files',state.get('uiMissing'), 'JB status',state.get('jbPs5Status'))
        assert not state.get('uiMissing') and state['jbPs5Status']['elfReady']
        assert state['jbPs5Status']['backupsDir'].startswith(d)
        assert get('/api/jb-ps5/elf') == (app/'Contents/Resources/assets/ps5/savegarage-jb-ps5.elf').read_bytes()
        # Exercise the bundled Python HTTP client as well as the UI server.
        with ThreadingHTTPServer(("127.0.0.1", 0), Console) as mock:
            thread = Thread(target=mock.serve_forever, daemon=True)
            thread.start()
            try:
                result = json.loads(get(f"/api/jb-ps5/saves?host=127.0.0.1&port={mock.server_port}"))
                assert result["ok"] and len(result["saves"]) == 1
                assert result["saves"][0]["isGta"] and result["saves"][0]["isStory"]
            finally:
                mock.shutdown()
                thread.join()
        print("Packaged editor and console scan checks passed.")
    finally:
        p.stdin.close()
        try:
            p.wait(5)
        except subprocess.TimeoutExpired:
            p.terminate()
            p.wait(5)
            raise
