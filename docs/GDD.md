# Game Design Document - Compile Errors: The Star Chart (Book 15)

Status: M1 complete, full playable UI, save/load, responsive geometry and UI smoke verified. Dates: 2026-12-31. Engine target: Godot 4.8 / Xcode 27 iOS 27 SDK, iPhone and iPad portrait, iOS 16.0+.

## 1. Identity

- Series: Compile Errors: Volume II, Book 15.
- App name: `Compile Errors: The Star Chart` (30 characters, App Store limit 30).
- Subtitle draft: `Star-Placement Logic Puzzle` (27 characters).
- Bundle ID: `com.lixing.compileerrorsstarchart`.
- SKU: `starchart-ios-001`.
- Price: USD 2.99 premium buyout.
- Category: Games / Puzzle / Board (GAMES, GAMES_PUZZLE, GAMES_BOARD).
- Age rating: 4+.
- Languages: English only across UI, comments, metadata and pages.
- Privacy and connectivity: offline, no ads, no in-app purchases, no accounts, no analytics, no third-party SDK; Data Not Collected.
- Supply: 174 App Store territories, mainland China excluded.
- Installment theme: a pre-dawn mountain observatory star ledger. Deep midnight ink, slate panels, pale-gold stars, muted teal and brass; warm cream press notes. Deliberately unlike Book 14's blueprint floor and amber-lamp grid.
- Original fiction: all observatory names, charts, notes and characters are invented for this game and refer to no real institution, person, event or document.

## 2. Puzzle family choice

Books 01 through 14 used: seven-segment stroke toggles, date zero padding, odd-coin search, token repair, wheel ciphers, dish diffusion, mirror light paths, skyscrapers, tents and trees, Shikaku, missing-zero subset sums, row-rotation column sums, Futoshiki and Akari.

Book 15 needed a fresh family that is neither a Latin-square variation nor a grid-shading rule. Chosen family: **Star Battle (star placement)** with a small set of already-charted pinned stars. Every row, column and irregular region must hold exactly one star, and stars may not touch even diagonally. Tapping cycles empty to star to cross to empty; pinned stars are locked.

Rejected alternatives:
- Hitori: binary shading overlaps the visual language and toggle verb of Akari and Futoshiki; monochrome filled cells also risk reading as a shading variant.
- Suguru/Tectonic: irregular regions with 1..N fills are too close to Futoshiki's Latin-square mental model.
- Kakuro: arithmetic sums push the calm visual deduction toward calculator work and longer boards.
- Nurikabe: wall/island shading is a grid-shading family and its connectivity checks are harder to explain in one glance.

Why pinned stars: on 5x5 to 7x7 boards, a bare random region partition usually admits several star placements; one to six surviving chart marks make every stored chart unique while preserving a clean deduction rule. The pinned stars also fit the fiction: damaged charts retain a few verifiable stars and the player restores the missing ones.

## 3. Rules and formal model

Let a chart be `(N, R, G)` where `N in {5, 6, 7}`, `R: [0..N-1]^2 -> [0..N-1]` is a region map dividing all `N*N` cells into `N` orthogonally connected regions of exactly `N` cells, and `G` is a set of pinned star cells.

1. Each cell holds state empty (0), star (1) or cross (2).
2. A valid completion has exactly one star in every row, exactly one star in every column, and exactly one star in every region.
3. No two stars may be adjacent horizontally, vertically or diagonally: for stars at `(r1,c1)` and `(r2,c2)`, `max(|r1-r2|, |c1-c2|) > 1`.
4. Every pinned cell in `G` starts as a star and cannot be cycled or overwritten.
5. Tapping a non-pinned cell cycles `empty -> star -> cross -> empty`. A cross is a player aid and never affects validity.
6. A chart is solved when all row, column, region and non-touching constraints hold and all pinned stars remain.
7. There is no timer, life or fail state. Undo reverts the last cell to its previous state and refunds one tap; Restart restores only the pinned stars. Hint names the first solution star that is not yet placed and highlights its cell; it does not place the star or change the tap count.
8. A clean solve uses one tap per missing star: `par = N - |G|`. `budget = par + 10`; at `taps >= budget` new taps are blocked until Undo or Restart. Ratings: `STRAIGHT CHART` at `taps <= par`, `STEADY CHART` at `par < taps <= par + 6`, `CLOUDED CHART` at `par + 6 < taps <= budget`, `OFF THE CHART` above budget. Cross marks and wrong stars count as taps; a careful marker who marks crosses first trades a clean rating for a steadier one.

## 4. Content structure

- Campaign: 90 charts across 6 chapters of 15 charts. Chapter titles: First Watch, The Lantern Hour, The Long Meridian, The Spent Moon, The Polar Glass, Before Dawn.
- Tier ladder: charts 1-15 are 5x5; charts 16-45 are 6x6; charts 46-90 are 7x7. Every chart has one star per row, column and region.
- Difficulty schedule: preferred pinned-star counts descend from 4 to 2 within each chapter group, with a maximum acceptable minimal clue count so harder charts stay sparse. Stored pin counts range from 2 to 6.
- Daily chart: 366 seeded charts covering 2027-01-01 through 2028-01-01 inclusive, cycling 5x5, 6x6 and 7x7 tiers. Each date maps to one deterministic puzzle and one clean-solve seal.
- Press notes: 8 unlockable ledger notes at floors 1, 12, 26, 40, 54, 68, 80 and 90, telling the night clerk's shift at Marrow Ridge Observatory before the dawn press run.
- Save file: local only, `user://star_chart_save.json`; stores completed floors, best taps and ratings, daily dates completed, notes unlocked, sound preference, tutorial-seen flag. No network and no account.

## 5. Data schema

`data/levels.json` top-level keys:
- `meta`: title, series, book, campaign_count 90, daily_count 366, daily_start `2027-01-01`, daily_end `2028-01-01`, chapter_titles 6, tiers 3.
- `floors`: 90 objects with `id` (`floor_01`...), `index` 1..90, `chapter` 0..5, `no` 1..15, `name`, `note` when this chart unlocks a ledger note, `n` 5/6/7, `stars` 1, `par` p, `budget` p+10, `regions` n x n integers 0..n-1, `given` list of `[row,col]` pinned stars, `solution` list of n `[row,col]` star cells.
- `daily`: 366 objects with `id` (`daily_YYYY-MM-DD`), `date` ISO date, `day` 1..366, plus the same puzzle fields.

## 6. UI, readability and audio direction

- Portrait layout 360x640 reference, expanding on taller phones and iPad; board is centered and sized so the smallest cell on a 7x7 chart at 360 wide is at least 44 logical pixels. Keep all tappable cells and buttons at least 44x44 with no overlap.
- Palette: background `#0a1024`, panel `#141f3a`, panel-high `#1d2b4d`, line `#3c527c`, starlight `#ffd166`, star-highlight `#fff0bf`, cross `#8ea2c4`, paper `#efe6cf`, ink `#172033`, teal `#6ee7d8`, success `#8be0c8`, warning `#ffb4a2`.
- Regions: seven muted tint fills from a blue/teal/plum/ochre family plus thick dark boundary strokes, so region identity is never carried by color alone. Stars are five-point polygons and crosses are drawn X strokes, distinct by shape as well as color.
- HUD: chapter numeral and `CHART 01 / 90` or `DAILY CHART / 01 JAN 2027`; inside the chart card `STARS 3/5`, `TAPS 02/12`, `PAR 02`; a message line below the card for `ROW r COL c: PLACE A STAR HERE.`, conflict warnings, undo feedback and `TAPS SPENT. UNDO A TAP OR RESTART.`; solved overlay shows the rating name (`STRAIGHT CHART`, `STEADY CHART`, `CLOUDED CHART` or `OFF THE CHART`), taps and par.
- Screens captured in M1: title, coach card, chart 1 fresh, chart 8 mid-game with stars and crosses, chart 8 solved overlay, chart 16 6x6, chart 61 7x7, chart 90 final 7x7, chart index with six chapter tabs, ledger notes page 1, note detail, manual, daily chart and settings (14 screens at each of standard 360x640, tall 360x780 and wide 480x640).
- Audio: synthesized runtime tones only; soft click for navigation/undo, reed turn for cell cycling, bell arpeggio for chart restored, low warning for blocked taps or pinned stars; mute toggle in Settings.

## 7. M0 verification record

- Generator: `tools/gen_levels.py` deterministic seeds 20270115 (campaign) and 20270116 (daily). Constructs a planted non-touching star placement, grows N connected equal regions around the planted stars, finds a sparse pinned set that forces uniqueness (or tops up to the preferred count), and keeps only charts with exactly one completion.
- Data output: `data/levels.json`, 90 campaign charts + 366 daily charts. Tier distribution across both pools: 5x5 137, 6x6 152, 7x7 167.
- Pin-count distribution: 5x5 2 pins: 5, 3 pins: 127, 4 pins: 5; 6x6 2 pins: 4, 3 pins: 117, 4 pins: 30, 5 pins: 1; 7x7 3 pins: 47, 4 pins: 82, 5 pins: 35, 6 pins: 3.
- Independent verifier: `tools/verify_levels.py` does not reuse the generator solver. It exhaustively enumerates the Cartesian product of allowed columns for rows without a pinned star, filters by touching, column and region uniqueness, and confirms every one of 456 charts has exactly one solution matching the stored solution. Output: `VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique`.
- Godot engine: `scripts/engine.gd` implements pure cell cycling, pinned locks, row/column/region counts, touching conflicts, conflict flags, hint progression, ratings, tap budget and progress strings.
- Godot rule test: `tests/test_rules.gd` passed `RULE CHECKS: 41800 assertions, 0 failures` and `RULE TEST PASS`. It covers all 456 charts, start states, stored solutions, locked givens, cycle order, rule-failure branches, hint progression on sample charts and all rating thresholds.
- Not yet done at M0: full screen UI, UI smoke test, 14-screen captures, web pages, store frames, icon, export preset, CI, remote repo, archive, App Store Connect and submission. No approval or launch is claimed.

## 7.1 M1 verification record

- Data regenerated with `par = N - |G|` and `budget = par + 10`; independent verifier re-run: `VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique`.
- Rules: `RULE CHECKS: 41800 assertions, 0 failures`, `RULE TEST PASS`.
- UI smoke: `UI CHECKS: 21316 assertions, 0 failures`, `UI TEST PASS`. Covers first-run coach, all 90 campaign charts solved by pointer at par with clean rating, daily solve and date fallback/end-date, pinned star lock, empty/star/cross cycle, undo restoring cross/star/empty previous states, budget lock, failed overlay rescue through undo and restart, hint highlight with no tap charge, notes seal/unlock/detail, manual, settings sound toggle, two-tap erase guard, and layout geometry at 360x640, 360x780 and 480x640 (controls and cells >=44 px, inside viewport, pairwise non-overlap, solved/failed overlay buttons included).
- Captures: `shots`, `shots_tall`, `shots_wide` each contain 14 PNGs produced by `scripts/capture_shots.gd`; key screens checked by eye for clipping and overlap. Fonts are bundled OFL Lato and Share Tech Mono; audio is synthesized at runtime, no external assets beyond fonts.

## 8. Milestones and acceptance gates

### M0 - design and data (complete)

- Read Book 14 retrospective first; choose a family not used by Books 01-14; document rejected alternatives and original setting.
- Generate 90 campaign + 366 daily charts with independent exhaustive uniqueness verification; all stored charts have exactly one completion.
- Pure Godot engine plus rule tests >=30,000 assertions with 0 failures (actual 41,800).

### M1 - playable UI and UI smoke (complete)

- Implemented portrait Godot UI on `engine.gd`: `scenes/Main.tscn`, `scripts/main.gd`, `user://star_chart_save.json`, title, coach, campaign, six-chapter chart index, daily, notes (8), note detail, manual, settings, solved overlay, failed overlay, hint/undo/restart and synthesized audio.
- Every button and every cell at least 44x44 logical pixels, inside viewport, pairwise non-overlapping on standard 360x640, tall 360x780 and wide 480x640.
- UI smoke test solves every campaign chart at par by real pointer taps with 0 failures, and covers the daily today date, end date and out-of-range fallback; verify locked givens, three-state cycle, undo previous-state refunds, budget lock, failed rescue, hint highlight without placing, save progress and note unlocking.
- Save progress across floors and daily completion; notes unlock at the eight defined floors.

### M2 - release visuals, pages and metadata (complete)

- Produce 14 deterministic captures at each of three tiers (42 total), inspect contact sheets by eye, no clipping or overlap.
- Compose 8 iPhone 6.9-inch (1320x2868) and 6 iPad 13-inch (2064x2752) store frames from real captures; hash-unique, first frame live gameplay with HUD.
- Create 3 web pages (index, privacy, support), 12 gallery JPEG shots, web icon identical to app icon, machine-generated website facts and local metadata draft.
- Shared quality gate fails=0 warns=0; `check_pages.py` PASS including ASCII guard across pages, docs and scripts; export preset with bundle `com.lixing.compileerrorsstarchart` and iOS 16.0 minimum.

### M3 - repository, archive, App Store Connect and submission (complete)

- Repository `lm203688/starchart`, Pages `https://lm203688.github.io/starchart/`, CI artifact verified, all pages HTTP 200.
- Review recording via review-lab x11-demo covering coach, star placement, cross marks, hint, undo, restart, a par clean solve, a 7x7 chart, floor index, notes, manual, daily and settings; blackdetect trim, visual contact sheet, attachment COMPLETE.
- Final review notes 3,500-3,999 ASCII characters with all seven Guideline 2.1 answers, no pending text, demoAccountRequired false.
- Archive workflow pinned xcode-27 with Xcode>=27 / iOS 27 SDK guard, Godot 4.8, archive-export-verify-upload; Build VALID, minOs 16.0, usesNonExemptEncryption false; build bound to version 1.0.
- App Store Connect record: price $2.99, GAMES/GAMES_PUZZLE/GAMES_BOARD, 4+, rights `DOES_NOT_USE_THIRD_PARTY_CONTENT`, copyright `2026 Xing Li`, 14/14 screenshots COMPLETE, Data Not Collected published, 174/174 available excluding CHN only.
- Submit via reviewSubmissions with readback verifying both version and submission WAITING_FOR_REVIEW; freeze the in-review binary and metadata.

### Release aftermath

- On READY_FOR_SALE: tell the user, share `https://apps.apple.com/app/id6854475370`, and perform Windows local backup to the StarChart folder under the existing iOS game backup root (zip plus extracted tree, excluding .git, .godot, build caches and all secrets/tokens), updating backup manifest and checksum JSON.
- Calibrate the retrospective only with real App Store Connect data; distinguish verified facts from hypotheses.

## 9. Release record

- PASS M0: 90 campaign + 366 daily charts generated deterministically.
- PASS M0: independent brute-force verification 456/456 unique and matching stored solutions.
- PASS M0: Godot rules test 41,800 assertions, 0 failures.
- PASS M1: `tests/test_rules.gd` 41,800 assertions, 0 failures and `tests/smoke_ui.gd` 21,316 assertions, 0 failures on standard, tall and wide viewports; all 90 campaign charts plus daily solve, range fallback and end-date paths solved by pointer taps at par; all controls and cells >=44 px, inside viewport, non-overlapping; bundled OFL fonts active.
- PASS M1: 42 deterministic captures produced (14 screens x 3 tiers: 360x640, 360x780, 480x640) and spot-checked for clipping.
- PASS M2: 42 deterministic captures (14 screens x 3 tiers: 360x640, 360x780, 480x640) all hash-unique; 5 contact sheets produced (standard, tall, wide, iPhone store, iPad store) and inspected for clipping, overlap and legibility.
- PASS M2: 14 store frames composed from real captures (8 iPhone 6.9-inch 1320x2868, 6 iPad 13-inch 2064x2752), all hash-unique; iPhone-01 is chart 8 live gameplay with HUD and differs from the raw title capture.
- PASS M2: icon 1024x1024 RGB generated by tools/make_icon.py; web/icon.png identical; web gallery 12 hash-unique 360x640 JPEG shots; 5 OFL fonts plus license text in web/fonts.
- PASS M2: index.html, privacy.html and support.html written; facts derived from data/levels.json through tools/make_web_facts.py; metadata draft docs/APP_STORE_METADATA_DRAFT.md (name 30, subtitle 27, promo 138, keywords 77 chars); export_presets.cfg bundle com.lixing.compileerrorsstarchart, team 98KA35Y747, iOS 16.0, device family iPhone/iPad, export_project_only; CI workflow starchart-ci with artifact starchart-shots; check_pages.py and RELEASE_STATUS.md and .gitignore added.
- PASS M2: shared quality gate `SUMMARY fails=0 warns=0` (Q2 23 buttons 0 below 44 px, Q3 contrast no failure, Q1 title luma 43.7 / wide 38.5 and near-black 0.000, Q4 all asset sets unique, Q5/Q6/Q8/Q9/Q10 PASS); `PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures (std/tall/wide), export preset, docs`.
- PASS M3: remote repository lm203688/starchart main HEAD 5eb6b94f49c615dcf0cac1660dcd95ff36aec79b; Pages built; root, privacy.html and support.html all HTTP 200.
- PASS M3: review-lab x11-demo run 52894624460 produced the 95.85 s 720x1280 recording; review notes 3,934 ASCII characters with the seven Guideline 2.1 answers and no pending text; demoAccountRequired false; attachment fadf8a38-930a-40f0-ad85-a4665fd71876 state COMPLETE.
- PASS M3: xcode-27 archive run 52897561054 success; signed IPA exported, verified and uploaded to App Store Connect; build 1 ID 5469216f-469c-47a8-a9f8-6d41d1cb1600 VALID, minOs 16.0, usesNonExemptEncryption false; bound to version 1.0.
- PASS M3: App ID 6854475370; price USD 2.99; GAMES / GAMES_PUZZLE / GAMES_BOARD; 4+; 14/14 screenshots COMPLETE; Data Not Collected published; 174 territories available with only CHN off.
- PASS M3: submitted via reviewSubmissions; submission f98e5808-c14d-4239-b207-0ccc02de15f6 submitted 2026-12-31T04:13:06Z; submission and version both read back WAITING_FOR_REVIEW.

## 10. Retrospective and Book 16 acceptance gates

Status: pre-launch retrospective based only on verified production facts. All market, conversion and retention statements remain hypotheses until App Store Connect reports real launch data.

### 10.1 Verified facts

- Data: 90 campaign charts plus 366 daily charts; independent exhaustive verifier reported `VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique`.
- Rules: 41,800 assertions, 0 failures. UI smoke: 21,316 assertions, 0 failures, including pointer solves of all 90 campaign charts at par plus daily date paths.
- M2: 42 deterministic captures (14 screens x 3 tiers), 14 hash-unique store frames (8 iPhone 6.9-inch, 6 iPad 13-inch), 12 gallery shots; `PAGES PASS`; shared quality gate `SUMMARY fails=0 warns=0`.
- M3: repository lm203688/starchart main d276a636 after docs sync; CI run 52899818034 success; Pages built; root, privacy.html and support.html all HTTP 200.
- Recording: review-lab run 52894624460 success; original artifact trimmed to 95.85 s, 720x1280, 20 fps, 1,158,964 bytes, md5 c532638944812f93791608e272af487a; ASC attachment fadf8a38-930a-40f0-ad85-a4665fd71876 COMPLETE; notes 3,934 ASCII chars, demoAccountRequired false.
- Archive: first dispatch run 52894548305 was cancelled after about 15 minutes with no runner assigned while another repo job occupied an xcode-27 runner; direct re-dispatch run 52897561054 succeeded in about 3.5 minutes on runner GitHub Actions 1000105226 while another job used runner 1000105225.
- Build: 5469216f-469c-47a8-a9f8-6d41d1cb1600, version 1, VALID, minOs 16.0, usesNonExemptEncryption false, bound to version 1.0.
- ASC: App ID 6854475370; price USD 2.99; categories GAMES / GAMES_PUZZLE / GAMES_BOARD; age rating 4+; 14/14 screenshots COMPLETE; Data Not Collected published; 174 territories available with only CHN off.
- Submission: f98e5808-c14d-4239-b207-0ccc02de15f6, submitted 2026-12-31T04:13:06.646Z; submission and version both read back WAITING_FOR_REVIEW.

### 10.2 What worked

- Pinned-star star-placement logic gave a fresh family outside the Latin-square and shading groups, with one-glance rules and natural visual stars/crosses.
- Independent exhaustive enumerator stayed separate from the generator solver and checked all 456 charts before any UI work.
- Data-driven captures produced 42 unique images and 14 exact-size store frames in one pass; first iPhone frame used live chart 8 gameplay with HUD.
- Review recording driver covered coach, conflict, undo, budget lock, hint, par clean solve, larger charts, notes, manual, daily and settings in one take; trimming with blackdetect and spot-checking five frames caught the long black tail.
- Pre-submit script re-read server state (notes, attachment state, screenshots, 174/175 availability, build binding) and caught nothing false; the submission flow reached WAITING_FOR_REVIEW on the first PATCH.

### 10.3 Friction and fixes to carry forward

- `xcode-27` runner contention: the first archive run queued while another repo job ran and was cancelled at about 15 minutes; a second dispatch was needed after the runner freed. Next book: before dispatch, check other repository runs and prefer a quiet window; never edit YAML or dispatch duplicates in the first minutes; expect either quick pickup or a long queue. If queued past 10 minutes, verify runner activity elsewhere rather than cancelling blindly.
- Re-uploading the workflow file on every deploy creates a new commit in followdeck-ios and triggers its heavy CI, competing for the same runner. Next book: write the workflow once, then dispatch the existing workflow directly; avoid repeated PUT.
- `setup.py` readback displayed subtitle and privacy as None because it read `ids["info"]` instead of `ids["iloc"]`; ASC data was correct. Next book: unify IDs in one readback helper and assert against the same localizations written.
- Review notes are near the 4,000 cap (3,934); keep a programmed budget and append the recording paragraph before attachment upload.
- Build-bound first-version 1.0 cannot accept `whatsNew`; omit it and verify by readback.
- Transient GitHub DNS failures during polling resolved on retry; every poller should retry once and report observed state only.
- ASC web-only steps remain App record, privacy publish, availability and build-upload-triggered record creation; keep them in one browser session.

### 10.4 Hypotheses to calibrate only with real launch data

- USD 2.99 premium Star Battle positioning will convert without a free trial; verify via product page views, downloads and proceeds.
- Six-chapter 90-chart ladder plus daily chart and eight press notes will support retention; verify via sessions, daily play and crashes.
- Deep midnight / pale-gold observatory visual system and first-frame live gameplay will lift conversion; verify from product page conversion data only.
- None of the above is claimed as proven before launch.

### 10.5 Book 16 M0-M3 acceptance gates

1. M0: read this retrospective first; pick a puzzle family not used in Books 01-15 (no Latin-square, shading, light-path, rotor, or star-placement repeat); document rejected alternatives and a fresh original fictional setting; write GDD with this checklist readback before coding.
2. M0: generate 90 campaign puzzles and 366 daily puzzles; independent verifier must prove every stored puzzle has exactly one solution and matches it; if an in-house solver metric is used, cross-check it against brute force on small boards.
3. M1: at least 30,000 rule assertions with 0 failures; pointer playthrough solves every campaign puzzle at par with 0 failures and covers daily date paths, undo, restart, hint, budget lock and save/load.
4. M1 UI: every cell and button at least 44 logical px on 360-width base inside viewport and pairwise non-overlapping at 360x640, 360x780, 480x640; first move reachable within two taps; first-run coach <=120 chars.
5. M2 visuals: 14 unique captures at each of three tiers, inspected by eye; 14 hash-unique store frames (8 iPhone 6.9-inch, 6 iPad 13-inch), first frame real gameplay with HUD; 3 web pages plus 12 gallery shots; web facts generated from source data; shared quality gate fails=0 warns=0; check_pages PASS with ASCII guard on pages, docs and scripts.
6. M3 delivery: repository contains every tool CI invokes from commit 1; remote CI success and artifact verified; root/privacy/support 200; review-lab recording trimmed and visual-checked, attachment COMPLETE; notes 3,500-3,999 ASCII chars with seven Guideline 2.1 answers and no pending text, demoAccountRequired false.
7. M3 archive/ASC: workflow pins xcode-27 with Xcode>=27 / iOS 27 SDK guard, Godot 4.8; IPA archive-export-verify-upload; Build VALID (minOs 16.0, usesNonExemptEncryption false) and bound; 14/14 screenshots COMPLETE; price schedule, published Data Not Collected, 174/175 territories with only CHN off; submit and read back both version and submission WAITING_FOR_REVIEW; freeze while in review.
8. Release aftermath: on READY_FOR_SALE share link and perform Windows local backup (source, captures, store frames, metadata, pages, release artifacts, zip plus extracted, excluding .git/.godot/build caches and all secrets) to the existing backup root; update manifest and checksum JSON; calibrate the retrospective with real ASC data only.

