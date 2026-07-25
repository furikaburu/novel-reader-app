import SwiftUI
import UniformTypeIdentifiers

/// JSON file wrapper for manual export/import via the system file picker.
/// The picker can target iCloud Drive, Files app, AirDrop, etc. — none of
/// which require our app to hold the iCloud entitlement.
struct BookmarkTransferDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var bookmarks: [Bookmark]

    init(bookmarks: [Bookmark]) {
        self.bookmarks = bookmarks
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let decoded = try? JSONDecoder().decode([Bookmark].self, from: data) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        bookmarks = decoded
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try JSONEncoder().encode(bookmarks)
        return FileWrapper(regularFileWithContents: data)
    }
}
