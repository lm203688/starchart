# Release Status - Compile Errors: The Star Chart

## Current state

- Book 15 of Compile Errors: Volume II.
- Version: 1.0.
- Bundle ID: com.lixing.compileerrorsstarchart.
- SKU: starchart-ios-001.
- App Apple ID: 6854475370.
- Public App Store link: https://apps.apple.com/app/id6854475370 (assigned when released).
- App Store Connect version ID: 900623ee-530c-4b39-8400-7725251ab439.
- Submission ID: f98e5808-c14d-4239-b207-0ccc02de15f6.
- State: WAITING_FOR_REVIEW; submitted 2026-12-31T04:13:06Z.
- Stage: M3 complete. Version 1.0 submitted for review; binary and metadata frozen while in review.
- Platform target: iPhone and iPad, iOS 16.0+, Godot 4.8, Xcode 27 / iOS 27 SDK signed archive.
- Price: USD 2.99 premium; supply all territories except mainland China.
- Repository: https://github.com/lm203688/starchart.
- Pages: https://lm203688.github.io/starchart/ (root, privacy.html and support.html all HTTP 200).

## M1 local verification completed

- Rules: `RULE CHECKS: 41800 assertions, 0 failures`.
- UI smoke: `UI CHECKS: 21316 assertions, 0 failures`, including all 90 campaign charts solved by pointer taps at par.
- Independent level verification: `VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique`.
- Captures: 14 standard (360x640), 14 tall (360x780) and 14 wide (480x640).
- App icon: 1024x1024 RGB at assets/icon.png, identical to web/icon.png.

## M2 local assets and checks

- Store frames: 8 iPhone 6.9-inch (1320x2868) and 6 iPad 13-inch (2064x2752) in store/; first frame uses live chart 8 gameplay with HUD.
- Contact sheets: docs/contact_sheet.png, contact_tall.png, contact_wide.png, contact_store_iphone.png, contact_store_ipad.png.
- Web bundle: index.html, privacy.html and support.html; 12 JPEG gallery shots at 360x640; 5 OFL fonts plus license text.
- Facts source: tools/make_web_facts.py derives chart 1, 8, 16, 61, 90 and daily 2027-01-01 and 2028-01-01 facts directly from data/levels.json into docs/web_facts.json.
- Metadata draft: docs/APP_STORE_METADATA_DRAFT.md.
- Export preset: export_presets.cfg with bundle com.lixing.compileerrorsstarchart, team 98KA35Y747, iOS 16.0, device family iPhone/iPad, export_project_only.
- CI: .github/workflows/ci.yml, planned workflow name `starchart-ci`, artifact `starchart-shots`.
- Pages checker: tools/check_pages.py.
- Validation: `PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures (std/tall/wide), export preset, docs`; shared quality gate `SUMMARY fails=0 warns=0` (all checks PASS); metadata lengths name 30, subtitle 27, promo 138, keywords 77, description 2050 chars, all ASCII.
- Gate log M2: PASS local packaging and validators. Contact sheets inspected by eye; store frames 14/14 hash-unique; iPhone-01 is chart 8 live gameplay with HUD; web/icon.png identical to assets/icon.png.

## M3 release execution (complete)

- GitHub repository and Pages published; root, privacy and support pages all return HTTP 200.
- Review recording: 95.85 s, 720x1280, H.264; uploaded as review attachment fadf8a38-930a-40f0-ad85-a4665fd71876 with assetDeliveryState COMPLETE. Final review notes 3,934 ASCII characters including the seven Guideline 2.1 answers; demoAccountRequired false.
- Signed archive: workflow run 52897561054 succeeded on xcode-27 (Xcode 27 / iOS 27 SDK). Build 1 ID 5469216f-469c-47a8-a9f8-6d41d1cb1600 is VALID, minOs 16.0, usesNonExemptEncryption false, and bound to version 1.0.
- App Store Connect: App ID 6854475370, version 1.0 record 900623ee-530c-4b39-8400-7725251ab439, price USD 2.99, categories GAMES / GAMES_PUZZLE / GAMES_BOARD, age rating 4+, 14/14 screenshots COMPLETE, Data Not Collected published, 174 territories available with only CHN off.
- Submitted through reviewSubmissions: submission f98e5808-c14d-4239-b207-0ccc02de15f6, submitted 2026-12-31T04:13:06Z; submission and version both read back WAITING_FOR_REVIEW.

## Gate log

1. PASS M1: playable Godot prototype, rule/UI/level verification and 42 captures.
2. PASS M2: store frames, web gallery, three pages, web facts, metadata draft, export preset, CI workflow and local validators.
3. PASS M3: repository, Pages, review recording attachment, Xcode 27 signed archive and upload, App Store Connect setup, pre-submit assertions and submission WAITING_FOR_REVIEW.
4. IN PROGRESS release: read-only monitoring until Apple returns a verdict. On READY_FOR_SALE share the assigned App Store link https://apps.apple.com/app/id6854475370, perform the Windows local backup to the StarChart folder under the existing iOS game backup root on the user's Desktop, and calibrate the postmortem with real App Store data. On rejection read the reason read-only and prepare a corrected version.

## Constraints

- English only across UI, comments, metadata and pages.
- Zero cost, offline, no ads, no in-app purchases, no accounts, no third-party SDK.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.
- Never edit an in-review binary or metadata while waiting for review.
- Every new build is GAMES category only; do not touch utility or calculator apps.
- No passwords, tokens, cookies, verification codes or private keys in any file, log or report.
