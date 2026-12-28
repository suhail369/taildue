import Foundation

/// Files outside the app, in a place the owner picked. iCloud Drive and other apps may use them at the same time, so every access is announced.
enum PickedFile {
    /// The phone opens the picked place only between these two calls.
    static func withAccess<Result>(to picked: URL, _ work: () throws -> Result) rethrows -> Result {
        let isOpen = picked.startAccessingSecurityScopedResource()
        defer { if isOpen { picked.stopAccessingSecurityScopedResource() } }
        return try work()
    }

    /// Also reads one that iCloud Drive still has to download.
    static func read(_ file: URL) throws -> Data {
        var problem: NSError?, result = Result<Data, any Error>.failure(CocoaError(.fileReadUnknown))
        NSFileCoordinator().coordinate(readingItemAt: file, error: &problem) { file in result = Result { try Data(contentsOf: file) } }
        if let problem { throw problem }
        return try result.get()
    }

    /// Writes the file and reads it back. If it is not there in one piece, the file that was there before returns.
    static func write(_ data: Data, to file: URL) throws {
        let before = FileManager.default.fileExists(atPath: file.path) ? try? read(file) : nil
        do {
            try writeOnce(data, to: file)
            guard try read(file) == data else { throw CocoaError(.fileWriteUnknown) }
        } catch {
            if let before { try? writeOnce(before, to: file) } else { try? FileManager.default.removeItem(at: file) }
            throw error
        }
    }

    private static func writeOnce(_ data: Data, to file: URL) throws {
        var problem: NSError?, result = Result<Void, any Error>.failure(CocoaError(.fileWriteUnknown))
        NSFileCoordinator().coordinate(writingItemAt: file, options: .forReplacing, error: &problem) { file in result = Result { try data.write(to: file, options: .atomic) } }
        if let problem { throw problem }
        try result.get()
    }

    /// iCloud Drive can show a file that is not on the phone as `.name.icloud`.
    static func names(in folder: URL) throws -> Set<String> {
        Set(try FileManager.default.contentsOfDirectory(atPath: folder.path).map { $0.hasPrefix(".") && $0.hasSuffix(".icloud") ? String($0.dropFirst().dropLast(7)) : $0 })
    }

    static func isOnPhone(_ file: URL) -> Bool {
        (try? file.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]))?.ubiquitousItemDownloadingStatus != .notDownloaded && FileManager.default.fileExists(atPath: file.path)
    }
}
