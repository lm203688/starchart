#!/usr/bin/env python3
"""Build docs/web_facts.json from data/levels.json using the exact rules wording."""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data", "levels.json")
OUT = os.path.join(ROOT, "docs", "web_facts.json")


def hint_at_open(lv):
    n = lv["n"]
    given = {r * n + c for r, c in lv["given"]}
    for r, c in lv["solution"]:
        i = r * n + c
        if i not in given:
            return "ROW %d COL %d: PLACE A STAR HERE." % (r + 1, c + 1)
    return ""


def form_fact(lv):
    return {
        "n": lv["n"],
        "name": lv.get("name", "Daily Chart"),
        "given_count": len(lv["given"]),
        "given": [[r + 1, c + 1] for r, c in lv["given"]],
        "par": lv["par"],
        "budget": lv["budget"],
        "hint_message": hint_at_open(lv),
        "star_count": len(lv["solution"]),
    }


def main():
    d = json.load(open(DATA, encoding="utf-8"))
    levels = d["floors"]
    daily = {x["date"]: x for x in d["daily"]}
    unlocked = {}
    for lv in levels:
        if lv.get("note"):
            unlocked[lv["note"]] = lv["index"]
    facts = {
        "title": d["meta"]["title"],
        "series": d["meta"]["series"],
        "book": d["meta"]["book"],
        "campaign_count": len(levels),
        "chapter_count": len(d["chapters"]),
        "daily_count": len(d["daily"]),
        "daily_start": d["meta"]["daily_start"],
        "daily_end": d["meta"]["daily_end"],
        "note_count": len(d["notes"]),
        "chapters": d["chapters"],
        "notes": [{"id": n["id"], "kicker": n["kicker"], "title": n["title"], "unlock_floor": unlocked.get(n["id"], 0)} for n in d["notes"]],
        "form1": form_fact(levels[0]),
        "form8": form_fact(levels[7]),
        "form16": form_fact(levels[15]),
        "form61": form_fact(levels[60]),
        "form90": form_fact(levels[89]),
        "daily20270101": form_fact(daily["2027-01-01"]),
        "daily20280101": form_fact(daily["2028-01-01"]),
    }
    facts["daily20270101"]["date"] = "2027-01-01"
    facts["daily20280101"]["date"] = "2028-01-01"
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="ascii") as fh:
        json.dump(facts, fh, indent=2, sort_keys=True)
        fh.write("\n")
    print("wrote", OUT)
    print(json.dumps({k: facts[k] for k in ("form1", "form8", "form16", "form61", "form90", "daily20270101", "daily20280101")}, indent=2))


if __name__ == "__main__":
    main()
