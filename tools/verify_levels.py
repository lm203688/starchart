#!/usr/bin/env python3
"""Independent exhaustive verifier for Compile Errors: The Star Chart.

This script does not reuse the generator solver. For each chart it brute-forces
the Cartesian product of allowed columns for rows without a pinned star, then
filters by non-touching, column and region uniqueness. It reports the number of
valid completions and confirms every stored chart has exactly one.
"""
import datetime as dt
import itertools
import json
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data" / "levels.json"


def check_connected(n, regions):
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


def brute_force(n, regions, given):
    given_by_row = {}
    for r, c in given:
        if r in given_by_row and given_by_row[r] != c:
            return []
        given_by_row[r] = c
    choices = []
    for r in range(n):
        if r in given_by_row:
            choices.append((given_by_row[r],))
        else:
            choices.append(tuple(range(n)))
    valid = []
    for pick in itertools.product(*choices):
        ok = True
        for r in range(n - 1):
            if abs(pick[r] - pick[r + 1]) <= 1:
                ok = False
                break
        if not ok:
            continue
        if len(set(pick)) != n:
            continue
        regs = {regions[r][pick[r]] for r in range(n)}
        if len(regs) != n:
            continue
        if all(regions[r][pick[r]] in range(n) for r in range(n)):
            valid.append([list((r, pick[r])) for r in range(n)])
    return valid


def main():
    payload = json.loads(DATA.read_text(encoding="utf-8"))
    floors = payload["floors"]
    daily = payload["daily"]
    meta = payload["meta"]
    assert len(floors) == 90, len(floors)
    assert len(daily) == 366, len(daily)
    assert len({e["id"] for e in floors}) == 90
    assert len({e["id"] for e in daily}) == 366
    assert [e["index"] for e in floors] == list(range(1, 91))
    assert all(e["chapter"] == (e["index"] - 1) // 15 for e in floors)
    start = dt.date.fromisoformat(meta["daily_start"])
    assert meta["daily_start"] == "2027-01-01"
    assert meta["daily_end"] == "2028-01-01"
    assert [e["date"] for e in daily] == [
        (start + dt.timedelta(days=i)).isoformat() for i in range(366)
    ]

    tier_counts = Counter()
    given_hist = Counter()
    total_checks = 0
    for entry in floors + daily:
        n = entry["n"]
        regions = entry["regions"]
        given = entry["given"]
        solution = entry["solution"]
        assert entry["stars"] == 1
        assert entry["par"] == n - len(given), (entry["id"], "par")
        assert entry["budget"] == entry["par"] + 10, (entry["id"], "budget")
        assert len(regions) == n and all(len(row) == n for row in regions)
        assert sorted(x for row in regions for x in row) == [g for g in range(n) for _ in range(n)]
        assert check_connected(n, regions), (entry["id"], "region not connected")
        assert len(solution) == n and len({tuple(p) for p in solution}) == n
        assert sorted(r for r, _ in solution) == list(range(n))
        assert sorted(c for _, c in solution) == list(range(n))
        assert sorted(regions[r][c] for r, c in solution) == list(range(n))
        assert all(list(p) in solution for p in given), (entry["id"], "given not in solution")
        for i in range(n):
            r1, c1 = solution[i]
            for j in range(i + 1, n):
                r2, c2 = solution[j]
                assert max(abs(r1 - r2), abs(c1 - c2)) > 1, (entry["id"], "touching stars")
        valid = brute_force(n, regions, given)
        assert len(valid) == 1, (entry["id"], "solution count", len(valid))
        assert sorted(valid[0]) == sorted(solution), (entry["id"], "stored solution mismatch")
        tier_counts[n] += 1
        given_hist[(n, len(given))] += 1
        total_checks += 1
        if total_checks % 100 == 0:
            print(f"verified {total_checks}/456", flush=True)

    print(f"VERIFY OK: campaign {len(floors)}/90, daily {len(daily)}/366, total {total_checks}, all unique")
    print("tiers:", dict(sorted(tier_counts.items())))
    print("given_hist:", {f"{k[0]}x{k[0]}/{k[1]}given": v for k, v in sorted(given_hist.items())})


if __name__ == "__main__":
    main()
