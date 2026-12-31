# Release Status - Compile Errors: The Star Chart

## Current state

- Book 15 of Compile Errors: Volume II.
- Version: 1.0.
- Bundle ID: com.lixing.compileerrorsstarchart.
- SKU: starchart-ios-001.
- App Apple ID: not yet created.
- Public App Store link: not yet assigned.
- App Store Connect version ID: not yet created.
- Submission ID: not yet created.
- State: not submitted; M2 complete locally, awaiting M3.
- Stage: M2 packaging and local validation complete. M3 has not started.
- Platform target: iPhone and iPad, iOS 16.0+, Godot 4.8, planned Xcode 27 / iOS 27 SDK signed archive.
- Price: USD 2.99 premium; supply all territories except mainland China.
- Repository: planned https://github.com/lm203688/starchart (not yet created).
- Pages: planned https://lm203688.github.io/starchart/ (not yet published).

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

## M3 release plan (not started)

- GitHub repository and Pages publication; verify root, privacy and support pages return HTTP 200.
- Review recording and Guideline 2.1 notes hardening.
- Xcode 27 / iOS 27 SDK archive and upload.
- App Store Connect record, bundle registration, metadata, price, age rating, privacy questionnaire, availability and screenshots.
- Pre-submit assertions, then submit version 1.0 for review.

## Gate log

1. PASS M1: playable Godot prototype, rule/UI/level verification and 42 captures.
2. IN PROGRESS M2: store frames, web gallery, three pages, web facts, metadata draft, export preset, CI workflow and local validators.
3. PENDING M3.
4. PENDING release: read-only monitoring until Apple returns a verdict. On READY_FOR_SALE share the assigned App Store link, perform the Windows local backup to the StarChart folder under the existing iOS game backup root on the user's Desktop, and calibrate the postmortem with real App Store data. On rejection read the reason read-only and prepare a corrected version.

## Constraints

- English only across UI, comments, metadata and pages.
- Zero cost, offline, no ads, no in-app purchases, no accounts, no third-party SDK.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.
- Never edit an in-review binary or metadata while waiting for review.
- Every new build is GAMES category only; do not touch utility or calculator apps.
- No passwords, tokens, cookies, verification codes or private keys in any file, log or report.
