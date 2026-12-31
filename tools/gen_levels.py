#!/usr/bin/env python3
"""Deterministic generator for Compile Errors: The Star Chart.

Family: Star Battle (star placement) with a few already-charted pinned stars.
Each grid of size N is divided into N connected regions of N cells. Place one
star in every row, every column and every region; stars may not touch, even
diagonally. The `given` cells are fixed stars shown at the start.

Campaign:
  floors 1-15  : 5x5, one star per row/col/region
  floors 16-45 : 6x6, one star per row/col/region
  floors 46-90 : 7x7, one star per row/col/region
Daily:
  366 dates 2027-01-01..2028-01-01, cycling 5x5, 6x6, 7x7.

Every stored chart has exactly one completion.
"""
import datetime as dt
import itertools
import json
import random
import time
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "levels.json"
SEED_CAMPAIGN = 20270115
SEED_DAILY = 20270116
DAILY_START = dt.date(2027, 1, 1)
DAILY_DAYS = 366

CHAPTER_TITLES = [
    "First Watch",
    "The Lantern Hour",
    "The Long Meridian",
    "The Spent Moon",
    "The Polar Glass",
    "Before Dawn",
]

CHAPTER_ROMANS = ["I", "II", "III", "IV", "V", "VI"]
CHAPTER_TAGS = [
    "EVENING / 5 x 5",
    "MIDNIGHT / 6 x 6",
    "LATE WATCH / 6 x 6",
    "DEEP NIGHT / 7 x 7",
    "COLD HOUR / 7 x 7",
    "LAST LIGHT / 7 x 7",
]

NOTE_UNLOCK = {1: 0, 12: 1, 26: 2, 40: 3, 54: 4, 68: 5, 80: 6, 90: 7}

NOTES = [
    {
        "id": "n01",
        "kicker": "FIRST WATCH / 01",
        "title": "The Night Ledger",
        "unlock_page": 0,
        "body": "The climb to Marrow Ridge takes the whole afternoon, and by the time I reach the observatory the stairs have gone blue with shadow. The keeper leaves one lamp burning in the low dome and a note on the desk: the annual star ledger was caught by damp in the east room.\n\nEvery chart is a square of sky divided into small provinces. One star belongs to each row, each column and each province. Two stars may never touch, not even at a corner. Where the ink survived, a few stars are still legible. I am to restore the rest before dawn.\n\nI open the first page. The keeper has written a single line across the top: work quietly, the sky is not going anywhere.",
    },
    {
        "id": "n02",
        "kicker": "FIRST WATCH / 02",
        "title": "The Brass Meridian",
        "unlock_page": 1,
        "body": "Above the desk hangs a brass meridian ring with seven small holes drilled around it. The keeper says it was used to teach new clerks how to count without losing their place. Each hole is a row, each spoke a column.\n\nI try to rush the smaller charts and make the same mistake twice: I place a star because it looks lonely, not because the row needs it. The brass ring does not care about lonely. It only cares whether every line has been answered.\n\nBy the twelfth chart I have learned to read the provinces first. Their borders are the quietest clue in the room.",
    },
    {
        "id": "n03",
        "kicker": "MIDNIGHT / 03",
        "title": "A Missing Hour",
        "unlock_page": 2,
        "body": "The house clock stops at half past two. Nobody winds it. The keeper listens to the silence, nods once, and says the next shelf of charts is kept on the taller boards.\n\nSix rows instead of five sounds like a small change. It is not. A star that looks harmless near the middle of the page can forbid four corners at once. I learn to leave the pencil cross behind and come back with a fresh eye.\n\nWhen the clock starts again I have finished the Lantern Hour. The keeper has made tea in the low dome. It tastes faintly of smoke.",
    },
    {
        "id": "n04",
        "kicker": "LATE WATCH / 04",
        "title": "The Cartographer's Dish",
        "unlock_page": 3,
        "body": "On the shelf sits a shallow brass dish filled with dried ink rings. The old cartographer used it to count the provincials of the constellation charts before the observatory had a proper printer.\n\nThe larger seven-by-seven pages begin here. The provinces grow stranger and quieter, and the surviving stars are few. I stop trusting my first glance. I check every row, then every column, then the borders again.\n\nA chart is not finished when it looks balanced. It is finished when every line agrees and no two stars touch.",
    },
    {
        "id": "n05",
        "kicker": "LATE WATCH / 05",
        "title": "Cloud on the Glass",
        "unlock_page": 4,
        "body": "A cloud passes over the slit in the dome and the room goes soft and grey. For a while I work by the amber desk lamp alone. The crosses on the page are only my own marks; they do not change the truth of the chart.\n\nThe keeper says the old surveyors used to call a wrong guess a cloud on the glass. You do not argue with it. You wipe it away and look again. The undo button is a patient teacher.\n\nBy the time the moon comes back, the fifth shelf is nearly clear.",
    },
    {
        "id": "n06",
        "kicker": "LATE WATCH / 06",
        "title": "The Silent Printer",
        "unlock_page": 5,
        "body": "In the corner stands a small rotary printer with a brass star wheel. It has not run since the observatory closed its public nights. The keeper says it will print one clean copy of the ledger if every chart is restored before sunrise.\n\nI oil the wheel and set a sheet in the tray. The paper smells of old cedar. Each finished page makes the wheel turn a little farther, although no bell rings and no clock announces it.\n\nThe sixth shelf is harder than it looked from the ladder. I keep the crosses light and the stars deliberate.",
    },
    {
        "id": "n07",
        "kicker": "LATE WATCH / 07",
        "title": "The Polar Glass",
        "unlock_page": 6,
        "body": "The keeper brings out a small polarizing glass and holds it over the final charts. In the pale lens the province borders glow faintly green. She does not give me answers; she only shows me how to see the shape of the whole page at once.\n\nI stop counting one cell at a time. I look for the province that has only one possible home, then the row that has lost all its other choices. The chart opens like a door with a loose hinge.\n\nThere are only a few pages left on the shelf, and the east window has begun to turn silver.",
    },
    {
        "id": "n08",
        "kicker": "BEFORE DAWN / 08",
        "title": "Before Dawn",
        "unlock_page": 7,
        "body": "The last chart is finished as the first grey line of morning reaches the edge of the dome. I set the pencil down and listen. Somewhere below, the printer clicks once, then settles into its steady rhythm.\n\nThe keeper takes the first clean sheet from the tray and lays it beside the brass meridian. Every row holds its star. Every column holds its star. Every province is whole.\n\nShe leaves the observatory door unlocked when I go. A small card is tucked into my coat pocket: Return at dusk. The sky will need checking again.",
    },
]

_CACHE = {}


def tier_for_index(idx):
    if idx <= 15:
        return 5
    if idx <= 45:
        return 6
    return 7


def difficulty_target(idx):
    """Return (preferred given count, maximum acceptable minimal given count)."""
    if idx <= 5:
        return 4, 6
    if idx <= 10:
        return 3, 6
    if idx <= 15:
        return 2, 6
    if idx <= 25:
        return 4, 6
    if idx <= 35:
        return 3, 5
    if idx <= 45:
        return 2, 4
    if idx <= 55:
        return 5, 6
    if idx <= 65:
        return 4, 6
    if idx <= 75:
        return 3, 5
    return 2, 4


def row_masks(n):
    key = n
    if key not in _CACHE:
        masks = [1 << c for c in range(n)]
        compat = []
        for i in range(n):
            row = []
            for j in range(n):
                if i == j or abs(i - j) == 1:
                    continue
                row.append(j)
            compat.append(tuple(row))
        _CACHE[key] = (masks, compat)
    return _CACHE[key]


def generate_planted(n, rng):
    """Random permutation of columns with no stars touching between rows."""
    col = [False] * n
    rows = []

    def dfs(r, prev):
        if r == n:
            return True
        cand = list(range(n)) if prev is None else list(row_masks(n)[1][prev])
        rng.shuffle(cand)
        for c in cand:
            if col[c] or (prev is not None and abs(c - prev) <= 1):
                continue
            col[c] = True
            rows.append(c)
            if dfs(r + 1, c):
                return True
            rows.pop()
            col[c] = False
        return False

    if not dfs(0, None):
        raise RuntimeError("could not build planted star placement")
    return [(r, rows[r]) for r in range(n)]


def grow_partition(n, stars, rng, max_attempts=200):
    for _ in range(max_attempts):
        flat = list(stars)
        rng.shuffle(flat)
        regions = [[-1] * n for _ in range(n)]
        sizes = [1] * n
        for g, (r, c) in enumerate(flat):
            regions[r][c] = g
        failed = False
        while True:
            if all(sz == n for sz in sizes):
                break
            options = []
            for g in range(n):
                if sizes[g] >= n:
                    continue
                frontier = set()
                for r in range(n):
                    for c in range(n):
                        if regions[r][c] != g:
                            continue
                        for dr, dc in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                            rr, cc = r + dr, c + dc
                            if 0 <= rr < n and 0 <= cc < n and regions[rr][cc] == -1:
                                frontier.add((rr, cc))
                if frontier:
                    options.append((sizes[g], g, tuple(frontier)))
            if not options:
                failed = True
                break
            min_size = min(o[0] for o in options)
            balanced = [o for o in options if o[0] == min_size]
            _, g, frontier = rng.choice(balanced)
            r, c = rng.choice(frontier)
            regions[r][c] = g
            sizes[g] += 1
        if failed or not all(sz == n for sz in sizes):
            continue
        if any(regions[r][c] == -1 for r in range(n) for c in range(n)):
            continue
        if all_connected(n, regions):
            return regions
    return None


def all_connected(n, regions):
    for g in range(n):
        cells = [(r, c) for r in range(n) for c in range(n) if regions[r][c] == g]
        if len(cells) != n:
            return False
        seen = {cells[0]}
        stack = [cells[0]]
        cell_set = set(cells)
        while stack:
            r, c = stack.pop()
            for dr, dc in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                q = (r + dr, c + dc)
                if q in cell_set and q not in seen:
                    seen.add(q)
                    stack.append(q)
        if len(seen) != n:
            return False
    return True


def count_solutions(n, regions, fixed=(), cap=2, node_cap=400000):
    """Count completions with one star per row/col/region and no touching."""
    masks, compat = row_masks(n)
    fixed_by_row = [0] * n
    for r, c in fixed:
        fixed_by_row[r] |= 1 << c
    col_need = [1] * n
    reg_need = [1] * n
    count = 0
    nodes = 0

    class NodeLimit(Exception):
        pass

    def dfs(r, prev_col):
        nonlocal count, nodes
        nodes += 1
        if nodes > node_cap:
            raise NodeLimit()
        if r == n:
            if all(v == 0 for v in col_need) and all(v == 0 for v in reg_need):
                count += 1
            return
        remaining = n - r - 1
        candidates = range(n) if prev_col is None else compat[prev_col]
        for c in candidates:
            if fixed_by_row[r] and not (fixed_by_row[r] & (1 << c)):
                continue
            if col_need[c] <= 0:
                continue
            g = regions[r][c]
            if reg_need[g] <= 0:
                continue
            col_need[c] -= 1
            reg_need[g] -= 1
            feasible = all(v <= remaining for v in col_need) and all(v <= remaining for v in reg_need)
            if feasible:
                dfs(r + 1, c)
            col_need[c] += 1
            reg_need[g] += 1
            if count >= cap:
                return

    try:
        dfs(0, None)
        return count, nodes
    except NodeLimit:
        return -1, nodes


def choose_givens(n, regions, stars, rng, target, max_allowed):
    """Find a small pinned set making the puzzle unique, then top up to target."""
    best = None
    # Try several random orders; shorter pinned set means harder and more elegant.
    for _ in range(3):
        order = list(stars)
        rng.shuffle(order)
        fixed = []
        for cell in order:
            fixed.append(cell)
            sols, _ = count_solutions(n, regions, fixed, cap=2)
            if sols == 1:
                break
        if sols != 1:
            return None
        if best is None or len(fixed) < len(best):
            best = fixed
    if len(best) > max_allowed:
        return None
    given = list(best)
    if len(given) < target:
        extras = [s for s in stars if s not in given]
        rng.shuffle(extras)
        given.extend(extras[: target - len(given)])
    return sorted([list(p) for p in given])


def make_puzzle(n, seed, tag, target, max_allowed):
    rng = random.Random(seed)
    attempts = 0
    while True:
        attempts += 1
        stars = generate_planted(n, rng)
        regions = grow_partition(n, stars, rng, max_attempts=8)
        if regions is None:
            continue
        given = choose_givens(n, regions, stars, rng, target, max_allowed)
        if given is None:
            continue
        sols, _ = count_solutions(n, regions, given, cap=2)
        if sols != 1:
            continue
        missing = n - len(given)
        return {
            "id": tag,
            "n": n,
            "stars": 1,
            "par": missing,
            "budget": missing + 10,
            "regions": regions,
            "given": given,
            "solution": sorted([list(p) for p in stars]),
        }


def verify_entry(entry):
    n = entry["n"]
    regions = entry["regions"]
    solution = entry["solution"]
    given = entry["given"]
    assert len(regions) == n and all(len(row) == n for row in regions)
    assert len(solution) == n and len(given) >= 1
    assert all_connected(n, regions)
    assert len(set(map(tuple, solution))) == n
    assert all(0 <= r < n and 0 <= c < n for r, c in solution)
    assert all(0 <= r < n and 0 <= c < n for r, c in given)
    assert all(list(p) in solution for p in given)
    assert sorted({r for r, _ in solution}) == list(range(n))
    assert sorted({c for _, c in solution}) == list(range(n))
    assert sorted({regions[r][c] for r, c in solution}) == list(range(n))
    for i in range(n):
        r1, c1 = solution[i]
        for j in range(i + 1, n):
            r2, c2 = solution[j]
            assert max(abs(r1 - r2), abs(c1 - c2)) > 1
    sols, _ = count_solutions(n, regions, given, cap=2)
    assert sols == 1, (entry["id"], sols)


def main():
    start = time.time()
    floors = []
    for idx in range(1, 91):
        n = tier_for_index(idx)
        target, max_allowed = difficulty_target(idx)
        tag = f"floor_{idx:02d}"
        entry = make_puzzle(n, SEED_CAMPAIGN + idx * 1009, tag, target, max_allowed)
        entry["index"] = idx
        entry["chapter"] = (idx - 1) // 15
        entry["no"] = (idx - 1) % 15 + 1
        entry["name"] = "Chart %02d" % idx
        if idx in NOTE_UNLOCK:
            entry["note"] = "n%02d" % (NOTE_UNLOCK[idx] + 1)
        floors.append(entry)
        if idx % 10 == 0:
            print(f"floors {idx}/90 elapsed {time.time() - start:.1f}s", flush=True)

    daily = []
    for day_index in range(DAILY_DAYS):
        date = DAILY_START + dt.timedelta(days=day_index)
        n = (5, 6, 7)[day_index % 3]
        iso = date.isoformat()
        entry = make_puzzle(n, SEED_DAILY + (day_index + 1) * 7919, f"daily_{iso}", 3, 6)
        entry["date"] = iso
        entry["day"] = day_index + 1
        daily.append(entry)
        if (day_index + 1) % 60 == 0:
            print(f"daily {day_index + 1}/366 elapsed {time.time() - start:.1f}s", flush=True)

    for e in floors + daily:
        verify_entry(e)

    payload = {
        "meta": {
            "title": "Compile Errors: The Star Chart",
            "series": "Compile Errors: Volume II",
            "book": 15,
            "campaign_count": 90,
            "daily_count": DAILY_DAYS,
            "daily_start": DAILY_START.isoformat(),
            "daily_end": (DAILY_START + dt.timedelta(days=DAILY_DAYS - 1)).isoformat(),
            "chapter_titles": CHAPTER_TITLES,
            "tiers": [
                {"floors": "1-15", "n": 5},
                {"floors": "16-45", "n": 6},
                {"floors": "46-90", "n": 7},
            ],
        },
        "chapters": [
            {
                "id": i,
                "name": CHAPTER_TITLES[i],
                "roman": CHAPTER_ROMANS[i],
                "tag": CHAPTER_TAGS[i],
                "start": i * 15 + 1,
                "end": (i + 1) * 15,
            }
            for i in range(6)
        ],
        "notes": NOTES,
        "floors": floors,
        "daily": daily,
    }
    OUT.write_text(json.dumps(payload, separators=(",", ":")), encoding="utf-8")
    print(f"WROTE {OUT} floors={len(floors)} daily={len(daily)} bytes={OUT.stat().st_size} elapsed={time.time() - start:.1f}s")


if __name__ == "__main__":
    main()
