import Foundation

struct Bookmark: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var urlString: String
    var tags: [String] = []

    // Auto-bookmark: where the user last was, so reopening resumes there.
    var lastVisitedURLString: String?
    var lastScrollY: Double?

    var url: URL? { URL(string: urlString) }
    var resumeURL: URL? {
        guard let lastVisitedURLString else { return url }
        return URL(string: lastVisitedURLString) ?? url
    }
}

extension Bookmark {
    // Seeded defaults — edit, delete, or add more from within the app.
    static let defaults: [Bookmark] = [
        Bookmark(title: "本編", urlString: "https://ncode.syosetu.com/n4027dp/"),
        Bookmark(title: "悪魔の軍団", urlString: "https://kakuyomu.jp/works/1177354055374001021")
    ]
}
