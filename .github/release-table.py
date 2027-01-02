#!/usr/bin/env python3
"""Puts a table in a release: every file, how often it was downloaded, and what VirusTotal's scanners say.

    .github/release-table.py            the newest release, only if it has no table yet
    .github/release-table.py v1.2.3     this release. Makes the table again, with the newest scan results
    .github/release-table.py all        every release that has no table yet. Stopped halfway? Run it again, it goes on

Needs curl, gh (logged in), GITHUB_REPOSITORY (owner/name) and VT_API_KEY, a free key of virustotal.com.
Goes something wrong? Then it stops and the release stays as it was. Test: .github/release-table-test.py
"""
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path
from urllib.parse import quote, urlsplit

API = "https://www.virustotal.com/api/v3"
START, END = "<!-- download table -->", "<!-- end of download table -->"
PAUSE = 16  # A free key may ask 4 times a minute
WAIT = 30 * 60  # A scan takes a few minutes, sometimes much longer


def gh(*arguments):
    return subprocess.run(["gh", *arguments], check=True, stdout=subprocess.PIPE, text=True, timeout=600).stdout


def virustotal(url, *arguments):
    """One question to VirusTotal. None if it does not know the file."""
    for attempt in range(5):
        time.sleep(PAUSE)
        # The key goes in through stdin, so it is not in the list of running programs
        answer = subprocess.run(
            ["curl", "-sS", "--max-time", "900", "-H", "@-", "-w", "\n%{http_code}", *arguments, url],
            input=f"x-apikey: {os.environ['VT_API_KEY']}\n", stdout=subprocess.PIPE, text=True, timeout=1000)
        body, _, status = answer.stdout.rpartition("\n")
        if answer.returncode == 0 and status == "200":
            return json.loads(body)["data"]
        if answer.returncode == 0 and status == "404":
            return None
        print(f"VirusTotal: curl {answer.returncode}, status {status}, try {attempt + 1}", flush=True)
        if status in ("400", "401", "403"):
            break  # A wrong key does not get better by waiting
        time.sleep(PAUSE * 2 ** attempt)
    sys.exit("VirusTotal gave no answer. The release is not changed.")


def upload(tag, name, sha256):
    with tempfile.TemporaryDirectory() as folder:
        gh("release", "download", tag, "-R", os.environ["GITHUB_REPOSITORY"], "-p", name, "-D", folder)
        file = Path(folder, name)
        with file.open("rb") as data:
            if hashlib.file_digest(data, "sha256").hexdigest() != sha256:
                sys.exit(f"{name} is not the file GitHub says it is")
        address = virustotal(f"{API}/files/upload_url")  # Also good for files above 32 MB
        address = urlsplit(address)._replace(scheme="https")  # It can come as http, and our key goes along
        if not (address.hostname or "").endswith(".virustotal.com"):
            sys.exit(f"VirusTotal wants the file at another site: {address.hostname}")
        return virustotal(address.geturl(), "-F", f"file=@{file}")["id"]


def scan(tag, name, sha256):
    """How many scanners found something, and how many looked."""
    known = virustotal(f"{API}/files/{sha256}")
    if not known or not count(known)[1]:
        print(f"{name}: uploading", flush=True)
        scan_id = upload(tag, name, sha256)
        end = time.monotonic() + WAIT
        while virustotal(f"{API}/analyses/{quote(scan_id, safe='')}")["attributes"]["status"] != "completed":
            if time.monotonic() > end:
                sys.exit(f"The scan of {name} is not ready. The release is not changed, run this again later.")
            time.sleep(PAUSE)
        known = virustotal(f"{API}/files/{sha256}")
    if not known or not count(known)[1]:
        sys.exit(f"VirusTotal has no result for {name}")
    found, looked = count(known)
    print(f"{name}: {found} of {looked} scanners found something", flush=True)
    return found, looked


def count(known):
    stats = known["attributes"]["last_analysis_stats"]
    found = int(stats["malicious"]) + int(stats["suspicious"])
    return found, found + int(stats["undetected"]) + int(stats["harmless"])


def table(repository, tag, files):
    """files: name, sha256, found, looked"""
    lines = [START, "### Downloads", "", "| Download | Downloaded | VirusTotal |", "|---|---|---|"]
    for name, sha256, found, looked in files:
        download = f"https://github.com/{repository}/releases/download/{tag}/{name}"
        times = f"https://img.shields.io/github/downloads/{repository}/{tag}/{name}?style=flat-square&label=&displayAssetName=false"
        colour = "orange" if found else "brightgreen"
        result = f"https://img.shields.io/badge/{found}%2F{looked}-{colour}?style=flat-square"
        what = " (the install command)" if name.endswith(".flatpakref") else ""
        lines.append(f"| [{name}]({download}){what} | ![Times downloaded]({times}) "
                     f"| [![{found} of {looked} scanners found something]({result})](https://www.virustotal.com/gui/file/{sha256}) |")
    total = f"https://img.shields.io/github/downloads/{repository}/total?style=flat-square&label="
    lines += ["", f"All versions together: ![Times downloaded, all versions]({total})", "", "VirusTotal: how many virus scanners found something, of how many that looked. Click it for the whole result.", END]
    return "\n".join(lines)


def with_table(text, new):
    """The release text with the new table: in the place of the old one, or at the end."""
    text = text.replace("\r\n", "\n")
    if START not in text and END not in text:
        return f"{text.rstrip()}\n\n{new}\n"
    if text.count(START) != 1 or text.count(END) != 1 or text.index(START) > text.index(END):
        sys.exit("The old table in the release text is damaged. Nothing is changed.")
    return text[:text.index(START)] + new + text[text.index(END) + len(END):]


def main():
    repository, tag = os.environ["GITHUB_REPOSITORY"], " ".join(sys.argv[1:]).strip()
    if tag == "all":
        for release in json.loads(gh("api", f"repos/{repository}/releases?per_page=100")):
            if START not in (release["body"] or ""):
                add_table(repository, release)
        return
    release = json.loads(gh("api", f"repos/{repository}/releases/" + (f"tags/{quote(tag, safe='')}" if tag else "latest")))
    if not tag and START in (release["body"] or ""):
        print(f"{release['tag_name']} has its table already")
        return
    add_table(repository, release)


def add_table(repository, release):
    if not os.environ.get("VT_API_KEY"):
        sys.exit("There is no key. Add the secret VT_API_KEY to this project on GitHub.")
    tag = release["tag_name"]
    files = []
    for asset in release["assets"]:
        name, digest = asset["name"], asset["digest"] or ""
        if name.startswith("Kinomate-") and any(other["digest"] == digest and not other["name"].startswith("Kinomate-") for other in release["assets"]):
            continue  # SyncBloom's copies under its old name
        if not re.fullmatch(r"[\w.+-]+", name, re.ASCII) or not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
            sys.exit(f"Odd file in the release: {name!r} {digest!r}")
        files.append((name, digest[7:], *scan(tag, name, digest[7:])))
    if not files:
        sys.exit(f"{tag} has no files")
    # Read the text again: scanning took a while, and someone may have changed it
    text = json.loads(gh("api", f"repos/{repository}/releases/{release['id']}"))["body"] or ""
    with tempfile.NamedTemporaryFile("w", suffix=".md", encoding="utf-8") as notes:
        notes.write(with_table(text, table(repository, tag, files)))
        notes.flush()
        gh("release", "edit", tag, "-R", repository, "--notes-file", notes.name)
    print(f"{tag} has its table")


if __name__ == "__main__":
    main()
