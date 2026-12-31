# App Store Metadata Draft - Compile Errors: The Star Chart

## Identity

- Book 15 of Compile Errors: Volume II
- App name (30 chars): Compile Errors: The Star Chart
- Subtitle (27 chars): Star-Placement Logic Puzzle
- App Apple ID: not yet created (M3)
- Public App Store link: to be assigned at M3; share only after approval
- Bundle ID: com.lixing.compileerrorsstarchart
- SKU: starchart-ios-001
- Version: 1.0
- Primary category: Games / Puzzle
- Secondary category: Games / Board
- Age rating: 4+
- Planned price: USD 2.99
- Supply: all App Store territories except China mainland
- Copyright: 2026 Xing Li

## Promotional text (planned, 170 chars max)

Place one star in every row, column and region. No two stars may touch. 90 night charts plus a fresh daily star-placement puzzle, offline.

## Description

Place one star. Read every line. Keep them apart.

The Star Chart is a calm, premium star-placement logic puzzle (Star Battle) set in a pre-dawn mountain observatory ledger. Every row, every column and every shaded region must hold exactly one star. No two stars may touch, horizontally, vertically or diagonally, not even at a corner. A few pinned stars survive on each damaged chart; restore the missing stars. Tap a square to cycle empty, star and cross. The chart is restored as soon as every row, column and region holds one star, no two stars touch and all pinned stars remain.

No guessing and no timer. Each campaign chart was grown from a planted non-touching star plan, divided into N connected equal regions, and accepted only when a solver confirmed exactly one completion. An independent brute-force solver then re-checked all 90 campaign charts and all 366 daily charts, and all 456 have exactly one answer matching the stored solution. Crosses are your own marking notes, so careful marking and clean deduction beat trial and error.

- 90 campaign charts across six chapters of fifteen: First Watch (5x5), The Lantern Hour (6x6), The Long Meridian (6x6), The Spent Moon (7x7), The Polar Glass (7x7) and Before Dawn (7x7).
- 366 daily charts covering every calendar date from 1 January 2027 through 1 January 2028, cycling 5x5, 6x6 and 7x7 tiers. No streaks and no timer.
- Eight Ledger Notes filed by restoring charts 1, 12, 26, 40, 54, 68, 80 and 90.
- Restore a chart at par for STRAIGHT CHART, within six extra taps for STEADY CHART, or inside the budget for CLOUDED CHART. Par equals the number of missing stars; the budget is par plus ten.
- Unlimited UNDO and RESTART, plus a HINT that highlights the first missing star and names its row and column without placing it or charging a tap.
- One local save file. No account, no analytics, no network, no ads and no in-app purchases.

Pale-gold stars, deep midnight ink, muted region tints and synthesized observatory tones: a quiet puzzle for a coffee break or a long evening watch.

## Keywords (planned, 100 chars max)

puzzle,logic,star,battle,grid,brain,offline,daily,calm,premium,noir,deduction

## URLs (to publish on GitHub Pages in M3, all must return HTTP 200)

- Support URL: https://lm203688.github.io/starchart/support.html
- Privacy Policy URL: https://lm203688.github.io/starchart/privacy.html
- Marketing URL: https://lm203688.github.io/starchart/

## What's New in 1.0

Initial release.

## App Privacy

Data Not Collected. No tracking, no third-party SDKs, no account. Local save only.

## Review notes draft (Guideline 2.1 hardening; to be finalized with the built review record)

PURPOSE AND PLAY: The Star Chart is a solo, fully offline star-placement logic puzzle (Star Battle) for general audiences. Each chart is an N by N grid, N from 5 to 7, split into N connected shaded regions of N squares each. Every row, every column and every shaded region must hold exactly one star. No two stars may touch horizontally, vertically or diagonally, not even at a corner. A few cells start as pinned stars, drawn as gold stars with a thin teal frame; they cannot be moved. Tapping any non-pinned square cycles its state: empty to star, star to cross, cross to empty. Crosses are only marking notes and never affect legality. The chart is restored when every row, column and region holds exactly one star, no two stars touch and all pinned stars remain.

FIRST THREE ACTIONS: On first launch an automatic coach card shows a 5x5 example chart with five gold stars on a shaded region grid, plus a short rule line. One tap on OPEN THE FIRST CHART opens chart 1 (5x5, First Watch, five stars, four pinned, par 1, budget 11). Chart 1 starts with four pinned gold stars and one missing star. Tapping a pinned star costs no tap and replies CHARTED STARS ARE FIXED. READ THE LINES. Tap row 4 col 4 to place the missing star: the card reads CHART RESTORED with STRAIGHT CHART, TAPS 1 / PAR 1, and shows NEXT, AGAIN and INDEX. Tap HINT: the message reads ROW 4 COL 4: PLACE A STAR HERE. and the square is outlined without placing the star.

COMPLETION CONDITION: The chart is restored when every row, column and region has exactly one star, no two stars touch and all pinned stars remain. The overlay shows CHART RESTORED with STRAIGHT CHART (at par), STEADY CHART (within six extra taps) or CLOUDED CHART (inside the budget), plus taps and par, then NEXT, AGAIN and INDEX (DONE and AGAIN for the daily chart). Each non-pinned square tap costs one. UNDO restores the last square to its previous state and refunds one tap. RESTART restores only the pinned stars at zero taps. If taps reach the budget first, the card reads TAPS SPENT with UNDO and RESTART always available. CHART INDEX lists six chapters and 90 charts. LEDGER NOTES lists eight notes. HOW TO PLAY explains five rules. SETTINGS toggles sound and offers a two-tap erase. DAILY CHART opens today's seeded chart. All content is included.

NO ACCOUNT: No login, sign-up, email, purchase, subscription or age gate. Every chart, daily chart, note and tone is on the device.

OFFLINE AND PRIVATE: No network requests, no ads, no analytics, no third-party SDK, no data collection. Progress is one local JSON file; erasing it in SETTINGS needs a second confirming tap within three seconds.

SUPPLY: Available in all App Store territories except China mainland.

RESET: SETTINGS has ERASE PROGRESS. First tap arms confirmation, second clears the local save and returns to title. Deleting and reinstalling also resets progress.

ACCESSIBILITY: All controls and tappable squares are at least 44 logical pixels. Text contrast meets targets. State uses text, shape and position as well as colour: placed stars are five-point gold polygons with a halo; pinned stars carry a thin teal frame; crosses are pale diagonal strokes; regions carry thick dark borders as well as muted tints; conflicts get a warning outline and are written in the message line; the hinted square gets a pulsing gold outline. Layout reflows for standard and tall phones and tablets.

Review recording: to be attached and marked COMPLETE in App Store Connect during M3.

## Screenshots (planned, composed locally in M2)

- iPhone 6.9": store/iphone-01.png through store/iphone-08.png (1320x2868). Frame 1 is chart 8 midway with the live star count and tap count.
- iPad 13": store/ipad-01.png through store/ipad-06.png (2064x2752). Frame 1 is chart 16 midway on a six-by-six chart.
- Delivery: pending M3 upload to App Store Connect (8 iPhone 6.9-inch + 6 iPad 13-inch = 14 frames).

## Build and submission record

- Local project: Godot 4.8, iOS 16.0 minimum, portrait only.
- Export preset: export_presets.cfg with bundle com.lixing.compileerrorsstarchart and team 98KA35Y747.
- Repository and Pages: planned https://github.com/lm203688/starchart and https://lm203688.github.io/starchart/; remote CI workflow `starchart-ci` to run in M3.
- Archive, build, App Store Connect record, privacy publication, availability, review recording and submission: pending M3.
- No approval or launch is claimed yet.
