import Foundation
import SQLite3

struct StorageIssue: LocalizedError {
    let errorDescription: String?
    init(_ message:String) { errorDescription = message }
}
private final class Database {
    var db: OpaquePointer?
    init(_ url:URL) throws {
        try FileManager.default.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true)
        guard sqlite3_open(url.path,&db) == SQLITE_OK else {
            sqlite3_close(db)
            throw StorageIssue("Cannot open the local database.")
        }
        try run("PRAGMA secure_delete=ON")
        try run("CREATE TABLE IF NOT EXISTS library(id INTEGER PRIMARY KEY CHECK(id=1),payload BLOB NOT NULL)")
    }
    deinit { sqlite3_close(db) }
    var issue:StorageIssue { StorageIssue(String(cString:sqlite3_errmsg(db))) }
    @discardableResult func run(_ sql:String,_ bytes:Data? = nil) throws -> Data? {
        var stmt:OpaquePointer?
        guard sqlite3_prepare_v2(db,sql,-1,&stmt,nil) == SQLITE_OK else { throw issue }
        defer { sqlite3_finalize(stmt) }
        if let bytes {
            let rc = bytes.withUnsafeBytes { sqlite3_bind_blob64(stmt,1,$0.baseAddress,UInt64($0.count),unsafeBitCast(-1,to:sqlite3_destructor_type.self)) }
            guard rc == SQLITE_OK else { throw issue }
        }
        switch sqlite3_step(stmt) {
        case SQLITE_DONE: return nil
        case SQLITE_ROW:
            guard let ptr = sqlite3_column_blob(stmt,0) else { throw StorageIssue("Invalid snapshot") }
            return Data(bytes:ptr,count:Int(sqlite3_column_bytes(stmt,0)))
        default: throw issue
        }
    }
}
extension Library {
    static let file = URL.applicationSupportDirectory.appending(path:"Noesis/library.sqlite")
    static let legacy = file.deletingLastPathComponent().appending(path:"library.json")
    func save(to url:URL = file) throws {
        let bytes = try JSONEncoder().encode(self)
        let payload = try protected == true ? Vault.protect(bytes,key:Vault.key(create:false)) : bytes
        try Database(url).run("INSERT OR REPLACE INTO library VALUES(1,?)",payload)
    }
    static func load(from url:URL = file) throws -> Library {
        if let data = try Database(url).run("SELECT payload FROM library WHERE id=1") {
            let bytes = try data.starts(with:Vault.header) ? Vault.open(data,key:Vault.key(create:false)) : data
            return try JSONDecoder().decode(Self.self,from:bytes)
        }
        if url == file && FileManager.default.fileExists(atPath:legacy.path) {
            let old = try JSONDecoder().decode(Self.self,from:Data(contentsOf:legacy))
            try old.save()
            return old
        }
        return Library()
    }
}
