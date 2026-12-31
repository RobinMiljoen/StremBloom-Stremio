"""Uses the installed StremBloom on Windows like a person would:
python windows/test.py <options, glow or update> <StremBloom.exe> <StremBloom-Setup.exe> <folder for pictures>
The three parts don't need each other, so GitHub runs them at the same time. Needs the packages websocket-client and pillow. GitHub runs it before every release.
Only for such a throwaway computer: it changes the registry and closes StremBloom hard.
It looks into Stremio's page over WebView2's debugging port. The screen there has no HDR, so STREMBLOOM_GLOW forces the glow."""
import ctypes
import functools
import http.server
import json
import os
import shutil
import subprocess
import sys
import threading
import time
import urllib.parse
import urllib.request
import winreg
from pathlib import Path

import websocket
from PIL import Image, ImageGrab

PART = sys.argv[1]
EXE, SETUP, OUT = (Path(argument).resolve() for argument in sys.argv[2:5])
OPTIONS = Path(os.environ["APPDATA"], "StremBloom", "options.json")
PORT, PAGE_PORT = 9333, 18765
OUT.mkdir(parents=True, exist_ok=True)
bad = []
start = time.time()


def ok(what, right, note=""):
    print(f"{time.time() - start:6.1f} {'ok  ' if right else 'FAIL'} {what} {note}", flush=True)
    if not right:
        bad.append(what)
        ImageGrab.grab().save(OUT / f"fail-{len(bad)}.png")
    return right


def until(check, seconds=20):
    end = time.time() + seconds
    while True:
        problem = None
        try:
            result = check()
        except (OSError, websocket.WebSocketException, KeyError, RuntimeError) as error:
            result, problem = None, error  # Not there yet
        if result or time.time() > end:
            if problem:
                print(f"       last problem: {problem!r}", flush=True)
            return result
        time.sleep(0.3)


class Page:
    def __init__(self):
        with urllib.request.urlopen(f"http://127.0.0.1:{PORT}/json", timeout=5) as answer:
            pages = [page for page in json.load(answer) if page["type"] == "page" and "stremio.com" in page["url"]]
        self.socket = websocket.create_connection(pages[0]["webSocketDebuggerUrl"], timeout=20, suppress_origin=True) if pages else None
        self.count = 0

    def call(self, method, **params):
        self.count += 1
        self.socket.send(json.dumps({"id": self.count, "method": method, "params": params}))
        while True:
            answer = json.loads(self.socket.recv())
            if answer.get("id") == self.count:
                return answer["result"]

    def js(self, code):
        result = self.call("Runtime.evaluate", expression=code, returnByValue=True, awaitPromise=True, userGesture=True)
        if "exceptionDetails" in result:
            raise RuntimeError(f"{code}: {result['exceptionDetails']}")
        return result["result"].get("value")

    def key(self, letter, modifiers):
        for kind in ("rawKeyDown", "keyUp"):
            self.call("Input.dispatchKeyEvent", type=kind, modifiers=modifiers, key=letter, code="Key" + letter.upper(),
                      windowsVirtualKeyCode=ord(letter.upper()))


def options():
    return json.loads(OPTIONS.read_text())


def running(name):
    out = subprocess.run(["tasklist", "/FI", f"IMAGENAME eq {name}", "/FO", "CSV", "/NH"], capture_output=True, text=True, check=True).stdout
    return {int(line.split('","')[1]) for line in out.splitlines() if line.startswith('"')}


def open_app(**extra):
    env = {**os.environ, "STREMBLOOM_PAGE": f"http://127.0.0.1:{PAGE_PORT}", **extra}
    log = open(OUT / "app.log", "a", encoding="utf-8")
    process = subprocess.Popen([EXE], env=env, stdout=log, stderr=subprocess.STDOUT)
    page = until(lambda: (lambda found: found if found.socket else None)(Page()), 60)
    if not ok("the app opens Stremio's page", bool(page)):
        sys.exit(1)
    return process, page


def close(process):
    subprocess.run(["taskkill", "/T", "/F", "/PID", str(process.pid)], capture_output=True, check=False)
    until(lambda: not running("StremBloom.exe") and not running("stremio-runtime.exe"))


# A page with updates of our own, where the newest version is the one from this build
served = OUT / "page"
served.mkdir(exist_ok=True)
shutil.copy(SETUP, served / "StremBloom-Setup.exe")
(served / "version.txt").write_text("0.0.1")


class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path.endswith(".exe"):
            time.sleep(4)  # A real download takes a while too
        super().do_GET()


handler = functools.partial(Handler, directory=served)
threading.Thread(target=http.server.ThreadingHTTPServer(("127.0.0.1", PAGE_PORT), handler).serve_forever, daemon=True).start()

# GitHub runs this as administrator. WebView2 only listens to this place then, not to an environment variable
with winreg.CreateKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Policies\Microsoft\Edge\WebView2\AdditionalBrowserArguments") as key:
    winreg.SetValueEx(key, EXE.name, 0, winreg.REG_SZ, f"--remote-debugging-port={PORT} --remote-allow-origins=*")

PANEL = "document.querySelector('#strembloom-panel')?.shadowRoot"


def test_options():
    # SyncBloom is not here, so something else pretends to be it and writes down what it gets
    heard = OUT / "heard.txt"
    heard.unlink(missing_ok=True)
    listener = OUT / "listener.py"
    listener.write_text(f"import sys\nopen({str(heard)!r}, 'w').write(sys.argv[1])\n")
    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, r"Software\Classes\syncbloom") as key:
        winreg.SetValueEx(key, "URL Protocol", 0, winreg.REG_SZ, "")
    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, r"Software\Classes\syncbloom\shell\open\command") as key:
        winreg.SetValueEx(key, "", 0, winreg.REG_SZ, f'"{sys.executable}" "{listener}" "%1"')

    process, page = open_app()
    ok("Stremio's own streaming server runs", until(lambda: running("stremio-runtime.exe")))
    ok("Stremio says it is ready", until(lambda: page.js("!!document.querySelector('nav, [class*=nav]')"), 40))
    page.js("location.hash = '#/settings'")
    IN_LARGE_MENU = "document.querySelectorAll('#strembloom-settings').length === 1 && !!document.querySelector('#strembloom-settings').closest('nav')"
    ok("our item is in Stremio's settings, in a small window", until(lambda: page.js("document.querySelectorAll('#strembloom-settings').length === 1")))
    ImageGrab.grab().save(OUT / "small-menu.png")
    window = ctypes.windll.user32.FindWindowW(None, "StremBloom")
    ctypes.windll.user32.ShowWindow(window, 3)  # As large as the screen
    ok("and in a large one", until(lambda: page.js(IN_LARGE_MENU), 10), page.js("innerWidth + ' by ' + innerHeight"))
    ImageGrab.grab().save(OUT / "large-menu.png")
    page.js("document.querySelector('#strembloom-settings [role=button]').click()")
    ok("a click on it opens our options", until(lambda: page.js(f"{PANEL}?.getElementById('panel').hidden === false")))
    ok("the version is in it", until(lambda: "StremBloom 0." in (page.js(f"{PANEL}.getElementById('version').textContent") or "")))
    ok("it says that HDR is off here", until(lambda: page.js(f"{PANEL}.getElementById('hdr').hidden === false")))
    page.js(f"{PANEL}.getElementById('glow').click()")
    ok("switching the glow on is saved", until(lambda: options()["glow"] is True))
    page.js(f"(() => {{ const s = {PANEL}.getElementById('peak'); s.value = 700; s.dispatchEvent(new Event('input')); }})()")
    ok("the slider is saved", until(lambda: options()["peak"] == 700))
    time.sleep(1)
    ImageGrab.grab().save(OUT / "options.png")
    page.js(f"{PANEL}.getElementById('close').click()")
    page.key("g", 2)
    ok("Ctrl+G switches it off", until(lambda: options()["glow"] is False))
    page.key("g", 2)
    ok("and on again", until(lambda: options()["glow"] is True))
    page.key("g", 10)
    ok("Ctrl+Shift+G compares", until(lambda: options()["compare"] is True))
    page.js("window.chrome.webview.postMessage(JSON.stringify({id: 1, args: ['strembloom-options', {peak: 5000}]}))")
    ok("a wrong value is refused and shown", until(lambda: page.js(f"{PANEL}.getElementById('problem').hidden === false")))
    ok("and not saved", options()["peak"] == 700)

    LINK = "http://127.0.0.1:11470/0123456789abcdef0123456789abcdef01234567/0?a=%26b&c=d%20e"
    page.js("document.body.insertAdjacentHTML('beforeend', '<div><div id=\"copy\" data-link=\"streaming\"><svg></svg><div>Copy</div></div></div>');"
            f"document.querySelector('#copy').addEventListener('click', () => navigator.clipboard.writeText({json.dumps(LINK)}))")
    page.js("document.dispatchEvent(new MouseEvent('contextmenu', {bubbles: true}))")
    ok("Open in SyncBloom is in the menu of a source", until(lambda: page.js("!!document.querySelector('[data-open-in=syncbloom]')")))
    page.js("document.querySelector('[data-open-in=syncbloom]').click()")
    got = until(lambda: heard.exists() and heard.read_text()) or ""
    ok("SyncBloom gets the whole link", urllib.parse.parse_qs(urllib.parse.urlsplit(got).query).get("link") == [LINK], got)

    # The same place and the same words as SyncBloom uses (syncplay/watched.py there)
    ok("Stremio's core is ready", until(lambda: page.js("!!window.core")))

    def tell(**changed):
        report = {"id": "test", "type": "series", "meta": "tt0388629", "video": "tt0388629:1:2", "link": LINK,
                  "time": 600000, "duration": 1440000, "played": 120000, "finished": False, **changed}
        with open(rf"\\.\pipe\io.github.robinmiljoen.strembloom.{os.environ['USERNAME']}.watched", "r+b", buffering=0) as pipe:
            pipe.write(json.dumps(report).encode() + b"\n")
            return pipe.read(20).decode().strip()

    def in_stremio():
        return page.js("(() => { const { state } = JSON.parse(localStorage.getItem('library_recent')).items.tt0388629;"
                       "return [state.video_id, state.timeOffset, state.timesWatched]; })()")

    said = tell()
    ok("SyncBloom tells the time of an episode", said == "ok", said)
    ok("and Stremio has it", until(lambda: in_stremio() == ["tt0388629:1:2", 600000, 0]), str(in_stremio()))
    said = tell(id="test-end", time=1400000, finished=True)
    ok("SyncBloom tells that it is finished", said == "ok", said)
    ok("it is watched in Stremio, and the next episode comes up", until(lambda: in_stremio() == ["tt0388629:1:3", 1, 1]), str(in_stremio()))
    said = tell(id="test-end", time=1400000, finished=True)
    ok("telling it twice counts once", said == "ok" and in_stremio() == ["tt0388629:1:3", 1, 1], said)
    said = tell(id="test-wrong", video="tt0388629:1:9999")
    ok("an episode that is not there changes nothing", said == "no" and in_stremio() == ["tt0388629:1:3", 1, 1], said)
    close(process)


def test_glow():
    process, page = open_app(STREMBLOOM_GLOW="1000")
    ok("Stremio says it is ready", until(lambda: page.js("!!document.querySelector('nav, [class*=nav]')"), 40))
    page.js("window.ipc.postMessage(JSON.stringify({args: ['strembloom-settings']}))")
    ok("the glow is still on from last time", until(lambda: page.js(f"{PANEL}.getElementById('glow').checked")))
    ok("comparing is not", page.js(f"{PANEL}.getElementById('compare').checked") is False)
    clip = OUT / "clip.mkv"
    Image.linear_gradient("L").resize((1280, 720)).convert("RGB").save(OUT / "ramp.png")  # Black at the top, white at the bottom
    made = subprocess.run([EXE.with_name("ffmpeg.exe"), "-y", "-loglevel", "error", "-loop", "1", "-r", "10", "-i", OUT / "ramp.png", "-t", "60",
                           "-pix_fmt", "yuv420p", "-c:v", "mpeg4", "-q:v", "2", clip], capture_output=True, text=True, check=False)
    ok("there is a clip to play", clip.exists(), made.stderr)
    page.js("document.documentElement.style.display = 'none'")  # The video is behind the page
    play = json.dumps({"id": 1, "args": ["mpv-command", ["loadfile", str(clip)]]})
    page.js(f"window.chrome.webview.postMessage({json.dumps(play)})")
    page.key("g", 10)

    def rows():
        """How bright every row of the video is, left and right of the middle. None if this is not our clip."""
        screen = ImageGrab.grab().convert("RGB")
        width, height = screen.size
        side = lambda x: list(screen.crop((int(width * x), int(height * 0.2), int(width * x) + 40, int(height * 0.85)))
                              .resize((1, 100), Image.Resampling.BOX).getdata())
        left, right = side(0.40), side(0.56)
        gray = all(max(dot) - min(dot) < 8 for dot in left + right)
        rising = left[0][1] < 90 and left[-1][1] > 200 and all(a[1] <= b[1] + 2 for a, b in zip(left, left[1:]))
        return [(a[1], b[1]) for a, b in zip(left, right)] if gray and rising else None

    def still():
        """The rows, once the picture stands still. When the glow starts it is black or half old for a moment."""
        first = rows()
        time.sleep(1)
        second = rows()
        same = first and second and all(abs(a - b) <= 1 for one, two in zip(first, second) for a, b in zip(one, two))
        return second if same else None

    # This screen has no HDR and shows everything above 80 nits as white. The glow starts at 61 nits, so it shows just below white.
    seen = until(rows, 30)
    ok("the video plays", seen)
    seen = until(lambda: (lambda both: both if both and max(b - a for a, b in both) >= 5 else None)(still())) or rows() or []
    ImageGrab.grab().save(OUT / "glow.png")
    ok("bright parts glow on the right", seen and max(b - a for a, b in seen) >= 5, str(seen))
    ok("dark parts stay the same", seen and all(abs(b - a) <= 3 for a, b in seen if a < 200))
    text = (OUT / "app.log").read_text(encoding="utf-8", errors="replace")
    ok("the player had no trouble with the glow", "glow on" in text and "cannot set" not in text)
    close(process)


def test_update():
    (served / "version.txt").write_text("99.0.0")
    process, page = open_app()
    before = running("StremBloom.exe")
    ok("Stremio says it is ready", until(lambda: page.js("!!document.querySelector('nav, [class*=nav]')"), 40))
    ok("the app sees the new version", until(lambda: "There is a new version, 99.0.0" in (OUT / "app.log").read_text(encoding="utf-8", errors="replace")))
    page.js("window.chrome.webview.postMessage(JSON.stringify({id: 1, args: ['autoupdater-notif-clicked']}))")
    ok("the page says that it downloads", until(lambda: "Downloading StremBloom 99.0.0" in page.js(
        f"(() => {{ const note = {PANEL}?.getElementById('note'); return note && !note.hidden ? note.textContent : ''; }})()"), 4))
    ok("the update closes it and opens it again", until(lambda: running("StremBloom.exe") and not running("StremBloom.exe") & before, 120))
    ok("the options are still there", options()["peak"] == 700)
    time.sleep(5)
    ImageGrab.grab().save(OUT / "after-update.png")
    for pid in running("StremBloom.exe"):
        subprocess.run(["taskkill", "/T", "/F", "/PID", str(pid)], capture_output=True, check=False)


SAVED = {"glow": True, "peak": 700, "cleaning": 30, "compare": True}  # As from last time
OPTIONS.parent.mkdir(parents=True, exist_ok=True)
if PART == "options":
    OPTIONS.unlink(missing_ok=True)  # A first start
else:
    OPTIONS.write_text(json.dumps(SAVED))
{"options": test_options, "glow": test_glow, "update": test_update}[PART]()
print("ALL OK" if not bad else f"{len(bad)} FAILED: {bad}")
sys.exit(bool(bad))
