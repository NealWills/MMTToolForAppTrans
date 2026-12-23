![image](Resources/MMTToolForAppTrans.png)

# MMTToolForAppTrans

[![SDK Tests](https://github.com/NealWills/MMTToolForAppTrans/actions/workflows/tests.yml/badge.svg?event=push)](https://github.com/NealWills/MMTToolForAppTrans/actions/workflows/tests.yml)
[![Tag](https://img.shields.io/github/v/tag/NealWills/MMTToolForAppTrans.svg?style=flat&sort=semver)](https://github.com/NealWills/MMTToolForAppTrans/tags)
[![Swift Package Manager](https://img.shields.io/badge/Swift_Package_Manager-compatible-orange.svg)](https://swift.org/package-manager/)
[![Swift](https://img.shields.io/badge/Swift-5.9-orange.svg?style=flat)](https://swift.org)
[![Platforms](https://img.shields.io/badge/platforms-iOS%2013-blue.svg?style=flat)](Package.swift)
[![License](https://img.shields.io/github/license/NealWills/MMTToolForAppTrans.svg)](LICENSE)

## Overview

MMTToolForAppTrans is a translation-oriented iOS library focused on storing and managing app localization records.

The current implementation is organized as a facade-driven module set. It stores localization records through a WCDB-backed storage layer and resolves keys into localized values with an in-memory LRU cache.

The current priority path is bundle-based localization loading. A localization bundle can be registered at runtime, and key lookup will read the bundle first before falling back to the storage layer.

The runtime path now also includes inline code comments around bundle registration, import validation, cache behavior, and storage fallback.

Current supported languages: English, Simplified Chinese, Traditional Chinese, French, German, Spanish, Italian, Polish, Korean, Russian, and Ukrainian.

At the repository level, the project is split into three main parts:

- `MMTToolForAppTrans/`: the Pod source code.
- `Example/`: the CocoaPods integration demo project.
- `Doc/`: the internal structure guide for quick onboarding.

## Core Structure

The library is now split into a public facade plus several focused runtime modules.

- `MMTToolForAppTrans/Classes/MMTToolForAppTrans.swift`
	- Public entry facade.
	- Exposes import, language, state, and localization APIs.
- `MMTToolForAppTrans/Classes/Import/`
	- Keeps import-file handling isolated from the public localization API.
	- Supports the current `.xlsx` import path without exposing Excel/XML as the main integration surface.
- `MMTToolForAppTrans/Classes/Storage/`
	- Wraps storage initialization and database queries.
	- Serves as the layer above the low-level WCDB implementation.
- `MMTToolForAppTrans/Classes/State/`
	- Stores runtime state such as the current language, current import file, and localization cache.
	- Maintains the access order for the in-memory LRU cache.
- `MMTToolForAppTrans/Classes/Localization/`
	- Resolves key -> value using the requested or current language.
	- Reads the current localization bundle first, then falls back to storage.
	- Uses a 200-entry in-memory LRU cache.
- `MMTToolForAppTrans/Classes/DB/`
	- Contains the low-level WCDB model, database manager, and table implementation.

If you only want to understand the codebase quickly, start from the public facade, then read State, Import, Storage, and Localization in that order before going into the DB layer.

## Documentation

For a quick overview of the repository structure, start here:

- [Doc/README.md](Doc/README.md)
- [Doc/Structure.md](Doc/Structure.md)

Recommended reading order:

1. `README.md`
2. `Doc/Structure.md`
3. `MMTToolForAppTrans/Classes/MMTToolForAppTrans.swift`
4. `MMTToolForAppTrans/Classes/State/MMTToolForAppTransState.swift`
5. `MMTToolForAppTrans/Classes/Import/MMTToolForAppTransImportModule.swift`
6. `MMTToolForAppTrans/Classes/Storage/MMTToolForAppTransStorageModule.swift`
7. `MMTToolForAppTrans/Classes/Localization/MMTToolForAppTransLocalizationModule.swift`
8. `MMTToolForAppTrans/Classes/DB/`

## Example

To run the example project:

```bash
cd Example
pod install
open MMTToolForAppTrans.xcworkspace
```

The example project shows how the Pod is integrated into an iOS app target.

The current demo page registers `localizeBundle.bundle`, displays several localized labels, and allows switching both the current language and the configured valid language list at runtime.

The demo also exposes a library-provided Tools entry. The current tool module includes a database viewer page backed by WCDB records synchronized from the active localization bundle.

When the selected language is outside the configured valid language list, the runtime falls back to English before trying the broader fallback chain.

When a localized value cannot be resolved from either the bundle or storage, the runtime returns the original key.

Example runtime usage:

```swift
if let bundleURL = Bundle.main.url(forResource: "localizeBundle", withExtension: "bundle"),
   let localizationBundle = Bundle(url: bundleURL) {
	MMTToolForAppTrans.setLocalizationBundle(localizationBundle)
	_ = MMTToolForAppTrans.synchronizeCurrentLocalizationBundleToDatabase()
}

MMTToolForAppTrans.setCurrentLanguage(.zhHans)
MMTToolForAppTrans.setLoggingEnabled(false)

let title = MMTToolForAppTrans.localizedString(forKey: "key_login_go_to_login")
let loginText = MMTToolForAppTrans.localizedString(forKey: "key_login_log_in", language: .enUS)
let toolViewController = MMTToolForAppTrans.makeToolsViewController()
```

Import `.xlsx` file example:

```swift
// Import from file URL
let result = MMTToolForAppTrans.acceptImportFile(at: fileURL)
if case .success(let importFile) = result {
    print("Imported: \(importFile.fileName), type: \(importFile.fileType.rawValue)")
}

// Import from bundle (defaults to .xlsx extension)
MMTToolForAppTrans.acceptImportFile(
    from: .main,
    resourceName: "LocalizationData"
)
```

## Requirements

- iOS project environment with CocoaPods
- Swift
- WCDB dependency resolved through the Pod configuration

## Installation

MMTToolForAppTrans is available through [CocoaPods](https://cocoapods.org). To install
it, simply add the following line to your Podfile:

```ruby
pod 'MMTToolForAppTrans'
```

Then run:

```bash
pod install
```

### Swift Package Manager

In Xcode: File → Add Package Dependencies…, then enter:

```
https://github.com/NealWills/MMTToolForAppTrans.git
```

Or add it to your own `Package.swift`:

```swift
dependencies: [
	.package(url: "https://github.com/NealWills/MMTToolForAppTrans.git", from: "0.6.12")
]
```

## What This Library Currently Provides

- Public APIs for registering a localization bundle at runtime.
- Import support for `.xlsx` files as the default import format, with backward compatibility for `.mmttrans` files.
- Key lookup from `.strings` files inside the current localization bundle.
- English fallback when the selected language is outside the configured valid language list.
- Internal fallback from bundle-based localization to the storage layer.
- Original-key fallback when neither the bundle nor storage can resolve a localized value.
- Inline code comments around bundle registration, import validation, and localization lookup flow.
- Runtime language switching and current-language access.
- Runtime controls for enabling, disabling, and querying diagnostic logging.
- Key -> value resolution with explicit-language and current-language variants.
- A 200-entry in-memory LRU cache for localization lookup.
- Thread-safe runtime: shared state, cache, and database lifecycle are serialized on dedicated queues, so lookups can be called from any thread.
- Swift Package Manager and CocoaPods integration.
- A WCDB-based storage layer for localization records.
- A public Tools module with a database viewer page for inspecting synchronized localization records.
- A demo project for integration reference, including runtime valid-language toggles.

## Author

NealWills, aoiiiiyuki@outlook.com

## License

MMTToolForAppTrans is available under the MIT license. See the LICENSE file for more info.
