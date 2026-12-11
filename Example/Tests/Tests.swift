@testable import MMTToolForAppTrans
import XCTest

/// Multi-threaded stress tests for the shared state, localization cache, and database lifecycle.
/// Each test hammers the library from many threads at once; before the serial-queue fixes these
/// scenarios crashed with corrupted-container exceptions such as "-[NSIndexPath count]".
final class MMTToolForAppTransThreadSafetyTests: XCTestCase {
	private let lookupIterations = 400
	private let demoKeys = ["key_login_log_in", "key_login_go_to_login", "key_ai_answer_recipe_cook_awaken_title"]

	override func setUpWithError() throws {
		try super.setUpWithError()
		MMTToolForAppTrans.setLoggingEnabled(false)
		MMTToolForAppTrans.initialize()
		MMTToolForAppTrans.setLocalizationBundle(demoBundle())
		MMTToolForAppTrans.setValidLanguageList([.enUS, .zhHans, .zhHant])
		MMTToolForAppTrans.setCurrentLanguage(.zhHans)
	}

	override func tearDownWithError() throws {
		MMTToolForAppTrans.setLoggingEnabled(true)
		try super.tearDownWithError()
	}

	private func demoBundle() -> Bundle? {
		Bundle.main.url(forResource: "localizeBundle", withExtension: "bundle").flatMap(Bundle.init(url:))
	}

	/// Baseline sanity check so the stress tests cannot pass silently on unresolved keys.
	func testCachedLookupReturnsBundleValue() {
		let value = MMTToolForAppTrans.localizedString(forKey: "key_login_log_in", language: .enUS)
		XCTAssertNotNil(value)
		XCTAssertNotEqual(value, "key_login_log_in", "Bundle lookup should resolve a real value")
	}

	/// The original crash scenario: concurrent lookups read and write the localization cache,
	/// including storage fallback for keys the bundle does not contain.
	func testConcurrentLocalizedStringLookups() {
		let languages = MMTToolForAppTrans.Language.allLanguageList()
		DispatchQueue.concurrentPerform(iterations: lookupIterations) { index in
			let key = index % 4 == 3 ? "stress.missing.\(index)" : demoKeys[index % demoKeys.count]
			let language = languages[index % languages.count]
			let value = MMTToolForAppTrans.localizedString(forKey: key, language: language)
			XCTAssertNotNil(value)
		}
	}

	/// Direct cache stress: concurrent store/read plus periodic clears, with enough distinct keys
	/// to push the map past its capacity so LRU trimming also runs concurrently.
	func testConcurrentCacheReadWriteAndClear() {
		let state = MMTToolForAppTransState.shared
		DispatchQueue.concurrentPerform(iterations: lookupIterations) { index in
			let key = "stress.cache.\(index % 300)"
			state.storeLocalizationCacheValue("value-\(index)", for: key)
			_ = state.localizationCacheValue(for: key)
			if index % 25 == 0 {
				state.clearLocalizationCache()
			}
		}
	}

	/// Races the configured-language static array and the current-language state against lookups.
	func testConcurrentLanguageAndValidListMutation() {
		let languages = MMTToolForAppTrans.Language.allLanguageList()
		DispatchQueue.concurrentPerform(iterations: lookupIterations) { index in
			MMTToolForAppTrans.setCurrentLanguage(languages[index % languages.count])
			MMTToolForAppTrans.setValidLanguageList(Array(languages.prefix(index % languages.count + 1)))
			MMTToolForAppTrans.setLoggingEnabled(index % 2 == 0)
			_ = MMTToolForAppTrans.getCurrentLanguage()
			_ = MMTToolForAppTrans.getValidLanguageList()
			_ = MMTToolForAppTrans.localizedString(forKey: demoKeys[index % demoKeys.count])
		}
		MMTToolForAppTrans.setLoggingEnabled(false)
	}

	/// Swaps the active bundle (which also clears the cache) while other threads keep looking up keys.
	func testConcurrentBundleSwapping() {
		let bundle = demoBundle()
		DispatchQueue.concurrentPerform(iterations: lookupIterations) { index in
			MMTToolForAppTrans.setLocalizationBundle(index % 2 == 0 ? bundle : nil)
			_ = MMTToolForAppTrans.getCurrentLocalizationBundle()
			_ = MMTToolForAppTrans.localizedString(forKey: demoKeys[index % demoKeys.count])
		}
		MMTToolForAppTrans.setLocalizationBundle(bundle)
	}

	/// Races full bundle syncs, database resets, record reads, and storage-fallback lookups.
	/// Sync count stays low because a full sync walks every bundle key.
	func testConcurrentDatabaseSyncResetAndReads() {
		DispatchQueue.concurrentPerform(iterations: 32) { index in
			switch index % 16 {
			case 0:
				_ = MMTToolForAppTrans.synchronizeCurrentLocalizationBundleToDatabase()
			case 1, 2, 3:
				MMTToolForAppTrans.resetLocalizationDatabase()
			case 4, 5, 6, 7:
				_ = MMTToolForAppTrans.getAllLocalizationRecords()
			default:
				_ = MMTToolForAppTrans.localizedString(forKey: "stress.missing.\(index)")
			}
		}
	}

	/// Functional check for the lastId fix: concurrent inserts must never reuse an identifier.
	func testConcurrentInsertsProduceUniqueIdentifiers() {
		MMTToolForAppTrans.resetLocalizationDatabase()
		let insertCount = 200
		DispatchQueue.concurrentPerform(iterations: insertCount) { index in
			let model = MMTToolForAppTransLocalizableModel(key: "stress.insert.\(index)")
			_ = MMTToolForAppTransDBManager.insertNewItem(with: .localizableTable(model))
		}

		let records = MMTToolForAppTrans.getAllLocalizationRecords()
		let identifiers = records.map(\.identifier)
		XCTAssertEqual(records.count, insertCount, "Every concurrent insert should be persisted")
		XCTAssertEqual(Set(identifiers).count, identifiers.count, "Concurrent inserts must not reuse identifiers")
	}

	/// Races import acceptance, which writes the shared currentImportFile reference.
	func testConcurrentImportFileAcceptance() {
		let payload = Data([0x50, 0x4B, 0x03, 0x04]) + Data(repeating: 0, count: 32)
		DispatchQueue.concurrentPerform(iterations: lookupIterations) { index in
			let result = MMTToolForAppTrans.acceptImportFile(data: payload, fileName: "stress_\(index).xlsx")
			if case let .failure(error) = result {
				XCTFail("Unexpected import failure: \(error)")
			}
			_ = MMTToolForAppTrans.getCurrentImportFile()
		}
	}
}
