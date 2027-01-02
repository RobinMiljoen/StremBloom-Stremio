#!/usr/bin/env python3
"""Tests .github/release-table.py with a pretend GitHub and VirusTotal: python3 .github/release-table-test.py
Nothing goes to the internet. Good is: every line starts with ok."""
import hashlib
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent / "release-table.py"
DATA = b"a file"
SHA = hashlib.sha256(DATA).hexdigest()
OLD = "What is new.\n\n**Windows:** open it.\n"
PRETEND = r'''#!/usr/bin/env python3
import json, os, sys
from pathlib import Path
home = Path(os.environ["PRETEND"]); state = json.loads((home / "state.json").read_text()); a = sys.argv[1:]
def save(): (home / "state.json").write_text(json.dumps(state))
if Path(sys.argv[0]).name == "gh":
    if a[0] == "api":
        every = [state["release"], *state["older"]]
        if "?" in a[1]: print(json.dumps(every)); sys.exit()
        state["reads"] += 1
        if state["reads"] == 2: state["release"]["body"] += state["typed"]
        save(); print(json.dumps(next((one for one in every if a[1].endswith("/" + str(one["id"]))), state["release"])))
    elif a[1] == "download": Path(a[a.index("-D") + 1], a[a.index("-p") + 1]).write_bytes(state["data"].encode())
    elif a[1] == "edit": next(one for one in [state["release"], *state["older"]] if one["tag_name"] == a[2])["body"] = Path(a[a.index("--notes-file") + 1]).read_text(); state["edits"] += 1; state["edited"].append(a[2]); save()
    sys.exit()
assert sys.stdin.read() == "x-apikey: pretend-key\n" and "pretend-key" not in " ".join(a)
url = a[-1]; state["asked"].append(url); status = 200; data = {}
if state["broken"]: status = state["broken"]
elif url.endswith("/upload_url"): data = state["address"]
elif "/_ah/" in url: assert url.startswith("https://"); a[-2].startswith("file=@"); data = {"id": "abc=="}; state["uploaded"] = True
elif "/analyses/" in url: state["polls"] += 1; data = {"attributes": {"status": "completed" if state["polls"] > 2 else "queued"}}
elif state["known"] or state["uploaded"]: data = {"attributes": {"last_analysis_stats": dict(state["stats"])}}
else: status = 404
save(); print(json.dumps({"data": data})); print(status, end="")
'''


def run(*arguments, body=OLD, names=("App-Setup.exe",), key="pretend-key", **change):
    with tempfile.TemporaryDirectory() as folder:
        home = Path(folder)
        for name in ("gh", "curl"):
            (home / name).write_text(PRETEND, encoding="utf-8")
            (home / name).chmod(0o755)
        state = {"release": {"id": 1, "tag_name": "v1.0", "body": body, "assets": [{"name": n, "digest": "sha256:" + SHA} for n in names]},
                 "data": DATA.decode(), "older": [], "edited": [], "reads": 0, "edits": 0, "asked": [], "polls": 0, "typed": "", "uploaded": False, "known": True, "broken": 0,
                 "address": "http://www.virustotal.com/_ah/upload/x",
                 "stats": {"malicious": 0, "suspicious": 0, "undetected": 62, "harmless": 0, "timeout": 3, "failure": 1, "type-unsupported": 9}}
        state.update(change)
        (home / "state.json").write_text(json.dumps(state), encoding="utf-8")
        # No waiting in the test
        code = f"import sys, time, runpy; time.sleep = lambda s: None; sys.argv = {['x', *arguments]!r}; runpy.run_path({str(SCRIPT)!r}, run_name='__main__')"
        result = subprocess.run([sys.executable, "-c", code], capture_output=True, text=True, timeout=60, env={
            **os.environ, "PATH": f"{folder}:{os.environ['PATH']}", "PRETEND": folder, "GITHUB_REPOSITORY": "me/app", "VT_API_KEY": key})
        return result, json.loads((home / "state.json").read_text(encoding="utf-8"))


failed = False


def check(what, good, result):
    global failed
    print("ok  " if good else "FAIL", what)
    if not good:
        failed = True
        print(result.stdout, result.stderr)


r, s = run()
first = s["release"]["body"]
check("a known file: the old text stays, the table comes after it", r.returncode == 0 and first.startswith(OLD) and "badge/0%2F62-brightgreen" in first
      and f"https://www.virustotal.com/gui/file/{SHA}" in first and "releases/download/v1.0/App-Setup.exe)" in first and not s["uploaded"], r)
r, s = run(known=False)
check("a new file is uploaded, and it waits for the scan", r.returncode == 0 and s["uploaded"] and s["polls"] == 3 and "0%2F62" in s["release"]["body"], r)
r, s = run(known=False, address="https://bigfiles.virustotal.com/_ah/upload/x")
check("another address of VirusTotal is fine too", r.returncode == 0 and s["uploaded"], r)
r, s = run(stats={"malicious": 2, "suspicious": 1, "undetected": 60, "harmless": 0})
check("3 scanners found something: 3/63 in orange", "badge/3%2F63-orange" in s["release"]["body"], r)
r, s = run(body=first)
check("by itself it leaves a table alone", r.returncode == 0 and s["edits"] == 0 and not s["asked"], r)
r, s = run("v1.0", body=first + "Typed below.\n")
check("by hand it makes the table again, once, and keeps the text below it", s["release"]["body"] == first + "Typed below.\n" and s["edits"] == 1, r)
r, s = run(typed="Typed during the scan.\n")
check("text that was typed during the scan stays", "Typed during the scan." in s["release"]["body"] and s["edits"] == 1, r)
r, s = run(names=("App-Setup.exe", "App.flatpakref"))
body = s["release"]["body"]
check("the file of the install command says what it is, and there is one total of all versions", "App.flatpakref) (the install command) |" in body
      and body.count("(the install command)") == 1 and "github/downloads/me/app/total?" in body, r)
r, s = run(names=("App-Setup.exe", "Kinomate-Setup.exe"))
check("a Kinomate file that is a copy is left out", "Kinomate" not in s["release"]["body"] and s["edits"] == 1, r)
r, s = run("v1.0", names=("Kinomate-Setup.exe", "Kinomate-Linux.AppImage"))
check("an old release with only Kinomate files gets them all", s["release"]["body"].count("| [Kinomate-") == 2, r)
r, s = run("all", older=[{"id": 2, "tag_name": "v0.9", "body": first, "assets": [{"name": "Old.exe", "digest": "sha256:" + SHA}]},
                         {"id": 3, "tag_name": "v0.8", "body": None, "assets": [{"name": "Older.exe", "digest": "sha256:" + SHA}]}])
check("all: every release without a table gets one, the others are left alone", r.returncode == 0 and s["edited"] == ["v1.0", "v0.8"]
      and "v0.8/Older.exe" in s["older"][1]["body"] and s["older"][0]["body"] == first and "v1.0/App-Setup.exe" in s["release"]["body"], r)
for what, change in {
        "VirusTotal is too busy": {"broken": 429}, "VirusTotal is down": {"broken": 503}, "a wrong key": {"broken": 401}, "no key": {"key": ""},
        "nobody scanned it": {"stats": {"malicious": 0, "suspicious": 0, "undetected": 0, "harmless": 0}},
        "the download is a different file": {"known": False, "data": "other"}, "an upload address of someone else": {"known": False, "address": "https://virustotal.com.example.org/_ah/upload/x"},
        "an odd file name": {"names": ("a|b](x).exe",)},
        "no files": {"names": ()}, "half a table": {"body": OLD + "<!-- download table -->"}}.items():
    r, s = run("v1.0", **change)
    check(f"{what}: it fails and the release is not changed", r.returncode == 1 and s["edits"] == 0 and "pretend-key" not in r.stdout + r.stderr, r)
sys.exit(failed)
