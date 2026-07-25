import Foundation

/// Bookmark list only — titles, URLs, tags, last-read position.
/// No automatic iCloud sync: NSUbiquitousKeyValueStore / CloudKit both need
/// an entitlement that free (Personal Team) signing cannot grant. Cross-
/// device sync is manual instead — see BookmarkExport (Export/Import via
/// the system file picker, which can target iCloud Drive without the app
/// itself needing the iCloud capability).
final class BookmarkStore: ObservableObject {
    @Published var bookmarks: [Bookmark] {
        didSet { save() }
    }

    private let key = "bookmarks"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([Bookmark].self, from: data) {
            bookmarks = decoded
        } else {
            bookmarks = Bookmark.defaults
        }
    }

    func add(title: String, urlString: String) {
        let name = title.isEmpty ? urlString : title
        bookmarks.append(Bookmark(title: name, urlString: urlString))
    }

    func remove(at offsets: IndexSet) {
        bookmarks.remove(atOffsets: offsets)
    }

    func updateTags(id: UUID, tags: [String]) {
        guard let index = bookmarks.firstIndex(where: { $0.id == id }) else { return }
        bookmarks[index].tags = tags
    }

    func updateTitleAndTags(id: UUID, title: String, tags: [String]) {
        guard let index = bookmarks.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        bookmarks[index].title = trimmed.isEmpty ? bookmarks[index].title : trimmed
        bookmarks[index].tags = tags
    }

    func updateLastPosition(id: UUID, urlString: String, scrollY: Double) {
        guard let index = bookmarks.firstIndex(where: { $0.id == id }) else { return }
        bookmarks[index].lastVisitedURLString = urlString
        bookmarks[index].lastScrollY = scrollY
    }

    func replaceAll(with imported: [Bookmark]) {
        bookmarks = imported
    }

    private func save() {
        if let data = try? JSONEncoder().encode(bookmarks) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
