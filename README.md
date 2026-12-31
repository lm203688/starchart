# Compile Errors: The Star Chart

Book 15 of Compile Errors: Volume II. A calm star-placement logic puzzle (Star Battle with pinned chart stars) for iPhone and iPad, built with Godot 4.8.

Current stage: M3 complete. Version 1.0 (build 1) is WAITING_FOR_REVIEW on the App Store, submitted 2026-12-31T04:13:06Z. App Store ID 6854475370; product link https://apps.apple.com/app/id6854475370.

## Identity

- App Store name: Compile Errors: The Star Chart
- Subtitle draft: Star-Placement Logic Puzzle
- Bundle ID: com.lixing.compileerrorsstarchart
- SKU: starchart-ios-001
- Price: USD 2.99 premium
- Category: Games / Puzzle / Board
- Age rating: 4+
- Supply: 174 territories, excluding China mainland
- Status: version 1.0 submitted, WAITING_FOR_REVIEW (submission f98e5808-c14d-4239-b207-0ccc02de15f6)
- App Store ID: 6854475370
- Pages: https://lm203688.github.io/starchart/

## Verify locally

```powershell
cd C:\Users\xing\ho-review\starchart\app
python tools\gen_levels.py
python tools\verify_levels.py
& 'C:\Users\xing\ho-review\godot\win48\Godot_v4.8-stable_win64_console.exe' --headless --path . --import
& 'C:\Users\xing\ho-review\godot\win48\Godot_v4.8-stable_win64_console.exe' --headless --path . --quit-after 180000 --script tests/test_rules.gd
& 'C:\Users\xing\ho-review\godot\win48\Godot_v4.8-stable_win64_console.exe' --headless --path . --quit-after 300000 --script tests/smoke_ui.gd
```

Expected:
- `WROTE ... data\levels.json floors=90 daily=366`
- `VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique`
- `RULE CHECKS: 41800 assertions, 0 failures` and `RULE TEST PASS`
- `UI CHECKS: 21316 assertions, 0 failures` and `UI TEST PASS`

Captures (three tiers, 14 screens each):

```powershell
$env:XZ_SHOT_TAG='std'; $env:XZ_SHOT_DIR="$PWD\shots"; & 'C:\Users\xing\ho-review\godot\win48\Godot_v4.8-stable_win64_console.exe' --path . --resolution 360x640 --script scripts/capture_shots.gd
$env:XZ_SHOT_TAG='tall'; $env:XZ_SHOT_DIR="$PWD\shots_tall"; & 'C:\Users\xing\ho-review\godot\win48\Godot_v4.8-stable_win64_console.exe' --path . --resolution 360x780 --script scripts/capture_shots.gd
$env:XZ_SHOT_TAG='wide'; $env:XZ_SHOT_DIR="$PWD\shots_wide"; & 'C:\Users\xing\ho-review\godot\win48\Godot_v4.8-stable_win64_console.exe' --path . --resolution 480x640 --script scripts/capture_shots.gd
```

## Layout

- `data/levels.json` - 90 campaign charts + 366 daily charts, 2027-01-01..2028-01-01
- `tools/gen_levels.py` - deterministic generator
- `tools/verify_levels.py` - independent exhaustive uniqueness verifier
- `scripts/engine.gd` - pure rules, conflict flags, hints, ratings
- `scripts/main.gd` - full playable UI, save/load, input, synthesized audio and vector drawing
- `scenes/Main.tscn` - main scene
- `scripts/capture_shots.gd` - deterministic 14-screen capture driver
- `tests/test_rules.gd` - headless rule test
- `tests/smoke_ui.gd` - headless full-flow UI smoke, 90-chart pointer playthrough and responsive geometry checks
- `shots/`, `shots_tall/`, `shots_wide/` - 14 captures each at 360x640, 360x780 and 480x640
- `docs/GDD.md` - design, data, visual direction, milestones and release gates

## Milestones

- M0 complete: design, data, uniqueness verification, rules engine and rule test.
- M1 complete: full playable UI, save/load, 42 captures, UI smoke and 44 px geometry checks across three viewports.
- M2 complete: contact sheets, 14 store frames, three web pages, icon, metadata, export preset and CI.
- M3 complete: repository and Pages, review recording attachment, Xcode 27 signed archive and upload (build 1 VALID), App Store Connect setup and submission WAITING_FOR_REVIEW.
- Release: read-only monitoring; on READY_FOR_SALE share the App Store link and perform the Windows local backup. See RELEASE_STATUS.md and docs/GDD.md for the full gate record.
