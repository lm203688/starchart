#!/usr/bin/env python3
"""Validate the static GitHub Pages bundle, store assets, docs and shipping guards for The Star Chart."""
import hashlib
import os
import sys
from html.parser import HTMLParser
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAGES = ["index.html", "privacy.html", "support.html"]


class Collector(HTMLParser):
    def __init__(self):
        super().__init__()
        self.refs = []
        self.ids = set()
        self.imgs = []

    def handle_starttag(self, tag, attrs):
        d = dict(attrs)
        if "id" in d:
            self.ids.add(d["id"])
        for key in ("href", "src"):
            if key in d:
                self.refs.append((tag, key, d[key]))
        if tag == "img" and "src" in d:
            self.imgs.append(d["src"])


def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def main():
    errors = []
    all_ids = {}
    parsed = {}
    for page in PAGES:
        path = os.path.join(ROOT, page)
        if not os.path.isfile(path):
            errors.append("missing page: " + page)
            continue
        html = open(path, encoding="utf-8").read()
        c = Collector()
        c.feed(html)
        parsed[page] = c
        all_ids[page] = c.ids
        if "<script" in html.lower():
            errors.append(page + ": unexpected script tag")
        if "http://" in html or "https://" in html:
            errors.append(page + ": unexpected external URL")
        for tag, key, val in c.refs:
            if val.startswith("mailto:") or val.startswith("#"):
                continue
            target = val.split("#", 1)[0]
            if not os.path.isfile(os.path.join(ROOT, target)):
                errors.append("%s: broken %s=%s" % (page, key, val))
        for img in c.imgs:
            p = os.path.join(ROOT, img)
            if os.path.isfile(p) and os.path.getsize(p) < 2000:
                errors.append("%s: suspiciously small image %s" % (page, img))
    for page, c in parsed.items():
        for tag, key, val in c.refs:
            if key != "href":
                continue
            if val.startswith("#") and len(val) > 1:
                if val[1:] not in all_ids[page]:
                    errors.append("%s: missing anchor %s" % (page, val))
            elif "#" in val and not val.startswith(("mailto:", "http")):
                target, frag = val.split("#", 1)
                if target in all_ids and frag not in all_ids[target]:
                    errors.append("%s: missing anchor %s" % (page, val))
        if page == "index.html":
            low = open(os.path.join(ROOT, page), encoding="utf-8").read().lower()
            for needed in ["the star chart", "90 charts", "six chapters", "8 ledger notes",
                           "daily chart", "straight chart", "offline", "no in-app purchases"]:
                if needed not in low:
                    errors.append("index.html: missing copy '%s'" % needed)
            if len(c.imgs) < 14:
                errors.append("index.html: expected hero + gallery + icon images, found %d" % len(c.imgs))
    for name in PAGES:
        p = os.path.join(ROOT, name)
        if os.path.isfile(p):
            txt = open(p, encoding="utf-8").read().lower()
            if "lm203688@gmail.com" not in txt:
                errors.append(name + ": missing support contact")
    privacy_path = os.path.join(ROOT, "privacy.html")
    privacy = open(privacy_path, encoding="utf-8").read().lower() if os.path.isfile(privacy_path) else ""
    for needed in ["data not collected", "in-app purchases", "no account", "fictional"]:
        if needed not in privacy:
            errors.append("privacy.html: missing '%s'" % needed)

    guards = ["index.html", "privacy.html", "support.html", "project.godot",
              "scripts/main.gd", "scripts/engine.gd", "scripts/capture_shots.gd",
              "tests/test_rules.gd", "tests/smoke_ui.gd", "data/levels.json", "README.md", "RELEASE_STATUS.md",
              "docs/web_facts.json", "docs/GDD.md", "docs/APP_STORE_METADATA_DRAFT.md", "export_presets.cfg",
              ".github/workflows/ci.yml", ".gitignore"]
    guards += ["tools/" + f for f in os.listdir(os.path.join(ROOT, "tools")) if f.endswith(".py")]
    if os.path.isdir(os.path.join(ROOT, "store")):
        guards += ["store/" + f for f in os.listdir(os.path.join(ROOT, "store")) if f.endswith(".py")]
    for rel in guards:
        p = os.path.join(ROOT, rel)
        if not os.path.isfile(p):
            errors.append("missing guard file " + rel)
            continue
        raw = open(p, "rb").read()
        bad = [b for b in raw if b > 127]
        if bad:
            errors.append("%s: contains %d non-ASCII bytes" % (rel, len(bad)))

    icon = os.path.join(ROOT, "assets", "icon.png")
    if not os.path.isfile(icon):
        errors.append("missing assets/icon.png")
    else:
        im = Image.open(icon)
        if im.size != (1024, 1024) or im.mode != "RGB":
            errors.append("icon must be 1024x1024 RGB, got %s %s" % (im.size, im.mode))
    web_icon = os.path.join(ROOT, "web", "icon.png")
    if not os.path.isfile(web_icon):
        errors.append("missing web/icon.png")
    elif os.path.isfile(icon) and sha(icon) != sha(web_icon):
        errors.append("web/icon.png differs from assets/icon.png")

    store_hashes = {}
    for i in range(1, 9):
        p = os.path.join(ROOT, "store", "iphone-%02d.png" % i)
        if not os.path.isfile(p):
            errors.append("missing store frame " + p)
            continue
        im = Image.open(p)
        if im.size != (1320, 2868):
            errors.append("%s: wrong size %s, expected (1320, 2868)" % (p, im.size))
        store_hashes[sha(p)] = p
    for i in range(1, 7):
        p = os.path.join(ROOT, "store", "ipad-%02d.png" % i)
        if not os.path.isfile(p):
            errors.append("missing store frame " + p)
            continue
        im = Image.open(p)
        if im.size != (2064, 2752):
            errors.append("%s: wrong size %s, expected (2064, 2752)" % (p, im.size))
        store_hashes[sha(p)] = p
    if len(store_hashes) != 14:
        errors.append("store frames are not all hash-unique (unique=%d/14)" % len(store_hashes))
    first_frame = os.path.join(ROOT, "store", "iphone-01.png")
    if os.path.isfile(first_frame) and sha(first_frame) == sha(os.path.join(ROOT, "shots", "01_title.png")):
        errors.append("iphone-01 must not be the raw title capture")

    web_hashes = {}
    for i in range(1, 13):
        p = os.path.join(ROOT, "web", "shots", "shot-%02d.jpg" % i)
        if not os.path.isfile(p):
            errors.append("missing web shot " + p)
            continue
        im = Image.open(p)
        if im.size != (360, 640):
            errors.append("%s: wrong web shot size %s, expected (360, 640)" % (p, im.size))
        web_hashes[sha(p)] = p
    if len(web_hashes) != 12:
        errors.append("web shots are not all hash-unique (unique=%d/12)" % len(web_hashes))

    for sub, expected in (("shots", (360, 640)), ("shots_tall", (360, 780)), ("shots_wide", (480, 640))):
        d = os.path.join(ROOT, sub)
        files = sorted(f for f in os.listdir(d) if f.endswith(".png")) if os.path.isdir(d) else []
        if len(files) != 14:
            errors.append("%s/: expected 14 PNG captures, found %d" % (sub, len(files)))
        hashes = set()
        for f in files:
            p = os.path.join(d, f)
            if Image.open(p).size != expected:
                errors.append("%s/%s: wrong size, expected %s" % (sub, f, expected))
            hashes.add(sha(p))
        if files and len(hashes) != len(files):
            errors.append("%s/: captures are not hash-unique" % sub)

    preset = os.path.join(ROOT, "export_presets.cfg")
    if not os.path.isfile(preset):
        errors.append("missing export_presets.cfg")
    else:
        pr = open(preset, encoding="utf-8").read()
        for needed in ['platform="iOS"', "com.lixing.compileerrorsstarchart",
                       "application/export_project_only=true", 'application/min_ios_version="16.0"',
                       'application/app_store_team_id="98KA35Y747"', "targeted_device_family=0"]:
            if needed not in pr:
                errors.append("export_presets.cfg missing " + needed)

    ci = os.path.join(ROOT, ".github", "workflows", "ci.yml")
    if not os.path.isfile(ci):
        errors.append("missing ci.yml")
    else:
        ci_txt = open(ci, encoding="utf-8").read()
        for needed in ["starchart-ci", "XZ_SHOT_DIR", "com.lixing.compileerrorsstarchart", "starchart-shots"]:
            if needed not in ci_txt:
                errors.append("ci.yml missing " + needed)

    for rel in ["docs/GDD.md", "docs/APP_STORE_METADATA_DRAFT.md", "docs/web_facts.json", "README.md", "RELEASE_STATUS.md", ".gitignore",
                ".github/workflows/ci.yml", "tools/make_icon.py", "tools/make_store_shots.py", "tools/make_web_shots.py",
                "tools/make_contact_sheet.py", "tools/check_pages.py", "tools/make_web_facts.py"]:
        if not os.path.isfile(os.path.join(ROOT, rel)):
            errors.append("missing required file " + rel)

    if errors:
        print("PAGES FAIL")
        for e in errors:
            print(" -", e)
        sys.exit(1)
    print("PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures (std/tall/wide), export preset, docs")


if __name__ == "__main__":
    main()
