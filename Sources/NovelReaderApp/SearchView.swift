import SwiftUI

/// "Cross-site search" scaled down to what stays inside the earlier agreed
/// boundary: build each site's own official search URL and open it in a
/// WebView. No result scraping, no merged result list — the site's own
/// search page renders its own results.
struct SearchView: View {
    @State private var query = ""

    private struct Site: Identifiable {
        let id = UUID()
        let name: String
        func searchURL(for query: String) -> URL? {
            let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            switch name {
            case "なろう":
                return URL(string: "https://yomou.syosetu.com/search.php?word=\(encoded)")
            case "カクヨム":
                return URL(string: "https://kakuyomu.jp/search?q=\(encoded)")
            default:
                return nil
            }
        }
    }

    private let sites = [Site(name: "なろう"), Site(name: "カクヨム")]

    var body: some View {
        NavigationStack {
            Form {
                TextField("キーワード", text: $query)
                    .textInputAutocapitalization(.never)

                ForEach(sites) { site in
                    if let url = site.searchURL(for: query), !query.isEmpty {
                        NavigationLink(site.name + "で検索") {
                            WebView(
                                startURL: url,
                                initialScrollY: nil,
                                settings: ReadingSettings()
                            )
                            .navigationTitle(site.name)
                            .navigationBarTitleDisplayMode(.inline)
                        }
                    }
                }
            }
            .navigationTitle("検索")
        }
    }
}
