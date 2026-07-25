import Foundation
import WebKit

/// One-shot, user-triggered prefetch for a specific upcoming offline period —
/// not a background archiver. Walks forward from the current page by
/// following "next episode" links, loading each into the shared WKWebView
/// cache so they render offline later. Never extracts, stores, or merges
/// page text anywhere; it only warms the normal browser cache.
///
/// Best-effort: the "next link" heuristic looks for common Japanese "next
/// episode" link text/patterns. It may not find a next link on every site's
/// layout — if it can't, it stops early rather than guessing.
///
/// ObservableObject (not a bare class) so a SwiftUI view can hold it in
/// @StateObject — a plain `let` in a View struct gets silently recreated
/// on redraw, which orphans the in-flight WKWebView and its delegate.
final class OfflinePreloadService: NSObject, ObservableObject, WKNavigationDelegate {
    struct Progress {
        var completed: Int
        var requested: Int
        var finished: Bool
        var stoppedEarly: Bool
    }

    @Published private(set) var progress: Progress?

    private var webView: WKWebView?
    private var requested = 0
    private var completed = 0
    private var isStartingPage = true
    private let delayBetweenLoads: TimeInterval = 1.0

    /// - Parameters:
    ///   - startURL: the page currently being read. This page itself
    ///     doesn't count toward `count` — it's presumably already cached
    ///     from ordinary browsing.
    ///   - count: how many upcoming episodes to warm the cache for, as
    ///     stated by the user for their specific upcoming offline period.
    func run(from startURL: URL, count: Int) {
        requested = count
        completed = 0
        isStartingPage = true
        progress = Progress(completed: 0, requested: count, finished: false, stoppedEarly: false)

        let hidden = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        hidden.navigationDelegate = self
        webView = hidden
        hidden.load(URLRequest(url: startURL))
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if isStartingPage {
            isStartingPage = false
            advance(webView)
            return
        }

        completed += 1
        progress = Progress(completed: completed, requested: requested, finished: false, stoppedEarly: false)

        guard completed < requested else {
            finish(stoppedEarly: false)
            return
        }
        advance(webView)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finish(stoppedEarly: true)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        finish(stoppedEarly: true)
    }

    private func advance(_ webView: WKWebView) {
        findNextLink(in: webView) { [weak self] nextURL in
            guard let self else { return }
            guard let nextURL else {
                self.finish(stoppedEarly: true)
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + self.delayBetweenLoads) { [weak self, weak webView] in
                guard let webView, self?.webView === webView else { return }
                webView.load(URLRequest(url: nextURL))
            }
        }
    }

    private func findNextLink(in webView: WKWebView, completion: @escaping (URL?) -> Void) {
        let script = """
        (function() {
            var links = Array.from(document.querySelectorAll('a[href]'));
            var candidate = links.find(function(a) {
                var t = (a.textContent || '').trim();
                return t.indexOf('次へ') !== -1 || t.indexOf('次の話') !== -1 ||
                       t.indexOf('次話') !== -1 || t === '次';
            });
            return JSON.stringify({ href: candidate ? candidate.href : null });
        })();
        """
        webView.evaluateJavaScript(script) { result, _ in
            guard let json = result as? String, let data = json.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                completion(nil)
                return
            }
            let href = obj["href"] as? String
            completion(href.flatMap(URL.init(string:)))
        }
    }

    private func finish(stoppedEarly: Bool) {
        progress = Progress(completed: completed, requested: requested, finished: true, stoppedEarly: stoppedEarly)
        webView?.navigationDelegate = nil
        webView = nil
    }
}
