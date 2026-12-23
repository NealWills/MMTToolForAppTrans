
import Foundation
import WCDBSwift

/// Database manager for all WCDB operations.
/// Manages database initialization, table creation, and CRUD operations.
/// Provides centralized access to localization table through singleton pattern.
/// Lifecycle changes and record writes are serialized so concurrent lookups cannot race init/reset.
class MMTToolForAppTransDBManager {
    /// Shared singleton instance for database operations.
    static let shared = MMTToolForAppTransDBManager()

    /// All lifecycle changes and record writes run on this single serial queue.
    private let databaseQueue = DispatchQueue(label: "com.mmttool.apptrans.database")
    private let databaseQueueKey = DispatchSpecificKey<Void>()

    /// The WCDB Database instance for executing operations.
    private var db: Database?

    /// Table instance for managing localization records.
    private var localizableTable: MMTToolForAppTransLocalizableTable?

    /// The database file path, set during initTable().
    private var databaseFilePath: String?

    private init() {
        databaseQueue.setSpecific(key: databaseQueueKey, value: ())
    }

    /// Runs database work on the serial queue; executes directly when already on it so nested calls cannot deadlock.
    func syncOnDatabaseQueue<T>(_ work: () -> T) -> T {
        if DispatchQueue.getSpecific(key: databaseQueueKey) != nil {
            return work()
        }
        return databaseQueue.sync(execute: work)
    }

    /// Returns the database, initializing it first when needed so callers never see a nil instance.
    func ensureDatabase() -> Database {
        syncOnDatabaseQueue {
            ensureInitializedLocked()
            return db!
        }
    }

    /// Returns the localization table, initializing it first when needed.
    func ensureLocalizableTable() -> MMTToolForAppTransLocalizableTable? {
        syncOnDatabaseQueue {
            ensureInitializedLocked()
            return localizableTable
        }
    }

    private func ensureInitializedLocked() {
        if localizableTable == nil {
            initTableLocked()
        }
    }
}

extension MMTToolForAppTransDBManager {
    /// Initializes the database and creates required tables.
    /// Sets up the database file path in Documents directory.
    /// Creates localization table schema if not exists.
    func initTable() {
        syncOnDatabaseQueue {
            initTableLocked()
        }
    }

    private func initTableLocked() {

        let fileManager = FileManager.default
        let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        var strPath = documentsDirectory.absoluteString
        if strPath[0 ..< 7] == "file://" {
            strPath = strPath.replacingOccurrences(of: "file://", with: "")
        }

        let rootDir = strPath

        let fileDir = rootDir + ".MMTToolForAppTrans/db/"
        let filePath = fileDir + "db.sqlite3"
        databaseFilePath = filePath

        var isDirectory: ObjCBool = true
        let isFileExist = FileManager.default.fileExists(atPath: fileDir, isDirectory: &isDirectory)
        if isFileExist {
            if isDirectory.boolValue {
                //
            } else {
                try? FileManager.default.removeItem(atPath: fileDir)
                try? FileManager.default.createDirectory(at: URL(fileURLWithPath: fileDir), withIntermediateDirectories: true)
            }
        } else {
            try? FileManager.default.createDirectory(at: URL(fileURLWithPath: fileDir), withIntermediateDirectories: true)
        }

        db = Database(at: filePath)

        localizableTable = MMTToolForAppTransLocalizableTable()
        localizableTable?.createTable()

    }

    /// Closes the database, deletes the database file, and re-initializes a fresh database in one atomic step.
    func resetDatabase() {
        syncOnDatabaseQueue {
            db?.close()
            db = nil
            localizableTable = nil

            if let filePath = databaseFilePath {
                let fileDir = (filePath as NSString).deletingLastPathComponent
                try? FileManager.default.removeItem(atPath: fileDir)
                databaseFilePath = nil
            }

            initTableLocked()
        }
    }
    
    /// Inserts a new record into the database.
    /// - Parameter item: The database operation unit containing the model to insert.
    /// - Returns: Result containing the auto-incremented ID on success, or NSError on failure.
    @discardableResult class func insertNewItem(with item: MMTToolForAppTransDBOperateUnit) -> Result<Int, NSError>? {
        switch item {
        case .localizableTable(let model):
            return MMTToolForAppTransDBManager.shared.ensureLocalizableTable()?.insertNew(model)
        }
    }
    
    /// Deletes a record from the database (soft-delete via is_delete flag).
    /// - Parameter item: The database operation unit containing the model to delete.
    /// - Returns: Result containing the number of affected rows on success, or NSError on failure.
    @discardableResult class func deleteNewItem(with item: MMTToolForAppTransDBOperateUnit) -> Result<Int, NSError>? {
        switch item {
        case .localizableTable(let model):
            return MMTToolForAppTransDBManager.shared.ensureLocalizableTable()?.deleteItem(model)
        }
    }
    
    /// Updates an existing record in the database.
    /// - Parameter item: The database operation unit containing the model to update.
    /// - Returns: Result containing the number of affected rows on success, or NSError on failure.
    @discardableResult class func updateNewItem(with item: MMTToolForAppTransDBOperateUnit) -> Result<Int, NSError>? {
        switch item {
        case .localizableTable(let model):
            return MMTToolForAppTransDBManager.shared.ensureLocalizableTable()?.update(model)
        }
    }
}

/// String extension for substring operations using integer-based ranges.
/// Provides safe range-based string slicing compatible with UTF-16 offsets.
fileprivate extension String {
    /// Subscript for string slicing using Range<Int>.
    /// Safely handles out-of-bounds ranges and normalizes invalid ranges.
    subscript(_ range: Range<Int>) -> String {
        if range.lowerBound < 0 {
            return ""
        }
        if count <= range.lowerBound {
            return ""
        }
        if count <= range.upperBound {
            return subString(start: range.lowerBound, end: count)
        }
        return subString(start: range.lowerBound, end: range.upperBound)
    }
    
    /// Extracts a substring using start and end integer indices.
    /// Safely clamps indices to valid string bounds and handles edge cases.
    /// - Parameters:
    ///   - start: The starting index (0-based).
    ///   - end: The ending index (exclusive, 0-based).
    /// - Returns: Extracted substring, or empty string if indices are invalid.
    func subString(start: Int, end: Int) -> String {
        var start = start
        start = start < 0 ? 0 : start
        start = start >= count ? count : start
        var end = end
        end = end < 0 ? 0 : end
        end = end >= count ? count : end
        if start > end {
            let l = end
            start = end
            end = l
        }
        #if swift(>=5.0)
        let startIndex = String.Index(utf16Offset: start, in: self)
        let endIndex = String.Index(utf16Offset: end, in: self)
        #else
        let startIndex = String.Index(encodedOffset: start)
        let endIndex = String.Index(encodedOffset: end)
        #endif
        return String(self[startIndex ..< endIndex])
    }
}
