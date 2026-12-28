import Domain
import Foundation

/// The file stays until the next one or until the app opens again, because printing and sending can go on after the list of places has closed.
public struct TemporaryFiles: SharedFiles {
    private let folder: URL

    public init(temporary: URL) { folder = temporary.appending(path: "To share", directoryHint: .isDirectory) }

    public func write(_ file: Data, named name: String) async throws -> URL {
        await removeAll()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: name)
        try file.write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
        return url
    }

    public func removeAll() async { try? FileManager.default.removeItem(at: folder) }
}
