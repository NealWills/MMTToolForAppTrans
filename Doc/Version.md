# Version Record

This file tracks the documented release history of MMTToolForAppTrans.

Entries are append-only. Add a new version section at the top when the podspec version changes, and keep older sections unchanged.


## 0.6.12

- Fixed pure Swift Package Manager builds by adding the missing `import Foundation` to the database manager and localization table files; CocoaPods builds were unaffected because the WCDB Objective-C framework re-exported Foundation.
- Exposed the library version and description on the public facade.
- Added a latest-tag badge to the README and bumped the SPM installation example to `0.6.12`.
- SDK tests now pick an available iPhone simulator dynamically and also run on new tag pushes.


## 0.6.11

- Fixed multi-threaded crashes by serializing shared state, the localization cache, and the database lifecycle on dedicated serial queues.
- Made bundle swapping and cache clearing atomic, and protected concurrent inserts from reusing identifiers.
- Fixed the storage fast path so key lookups return directly instead of always scanning all records.
- Added Swift Package Manager support through `Package.swift` with WCDB resolved via SPM.
- Added a GitHub Actions SDK Tests workflow running multi-threaded stress tests on every push.
- Updated README badges and added Swift Package Manager installation instructions.
- Added multi-threaded stress tests to the Example test target and adopted the UIScene lifecycle in the Example host app.


## 0.6.10

- Added the public logging switch `setLoggingEnabled(_:)` to enable or disable diagnostic logs at runtime.
- Added `isLoggingEnabled()` to query the current logging switch state.
- Localization lookup logs stay enabled by default; when disabled, OSLog message content is no longer constructed or emitted.


## 0.6.9

- Added Korean (ko), Russian (ru), and Ukrainian (uk) language support across the entire library: Language enum, WCDB model columns, bundle synchronization, localization lookup, cache, database viewer, and Example bundle fixture.
- Added OSLog debugging to the localization lookup flow for easier runtime diagnostics.
- Added `xcede` integration for building, running, and debugging from Zed.
- Rewrote Example demo page with key-value mapping card, grouped sections, and scrollable layout.
- Updated Example bundle to include KoLocalizable, RuLocalizable, and UkLocalizable strings.
- Updated podspec description to reflect all 11 supported languages.


## 0.6.7

- Added Polish (pl) language support across the entire library: Language enum, WCDB model column, bundle synchronization, localization lookup, cache, database viewer, and Example bundle fixture.


## 0.6.6

- Added `resetLocalizationDatabase()` to delete the entire database file and reinitialize the storage layer from scratch.
- Added `clearLocalizationCache()` to clear the in-memory localization cache map directly.
- Both APIs are exposed as type-level methods on `MMTToolForAppTrans`.


## 0.6.5

- Normalized localization keys by stripping U+200B before bundle lookup, cache lookup, and storage fallback so hidden zero-width spaces no longer break matches.
- Added Example bundle fixtures with U+200B-containing keys to help debug and verify hidden-character handling.
- Updated the database record viewer to display empty localized values as empty text instead of `-1`.


## 0.6.4

- Added database synchronization from the active localization bundle into WCDB so the Example tool flow can inspect actual records.
- Added a library-provided Tools module and database viewer page that Example can present directly through the public facade.
- Added paged database browsing with key and multi-language value search in the database viewer.

## 0.6.3

- Changed localization lookup to return the English value when the selected language is outside the configured valid language list.
- Added an Example page workflow for toggling languages in the valid list while testing runtime fallback behavior.

## 0.6.2

- Updated localization fallback behavior to return the original key only after both bundle and storage lookup paths fail.
- Synced README, structure notes, podspec, and example lockfile with the 0.6.2 release.

## 0.6.1

- Synced the 0.6.1 podspec release record and example lock file.

## 0.6.0

- Introduced the facade-based public API while keeping WCDB behind the storage layer.
- Added bundle-first localization lookup with storage fallback.
- Added runtime language switching through `MMTToolForAppTrans.Language`.
- Added a 200-entry in-memory LRU cache for localized values.
- Exposed configurable valid language lists through the facade.
- Added an Example app page for bundle registration and runtime language switching.

## Notes

- The current `MMTToolForAppTrans.podspec` version is `0.6.12`.
- When `MMTToolForAppTrans.podspec` changes version, add a new section above `0.6.5` and summarize only that version's visible changes.
