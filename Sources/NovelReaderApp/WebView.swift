import SwiftUI
import WebKit

/// Wrapper around WKWebView. Loads and renders the site's own page exactly
/// as served; only cosmetic CSS is injected (theme/vertical writing).
/// Back/forward cache behaves like a normal browser. Reports scroll
/// position and URL changes upward for auto-bookmark, nothing else.
struct WebView: UIViewRepresentable {
    let startURL: URL
    let initialScrollY: Double?
    @ObservedObject var settings: ReadingSettings
    var onPositionChange: (String, Double) -> Void = { _, _ in }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "scrollPosition")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        webView.navigationDelegate = context.coordinator
        context.coordinator.pendingInitialScrollY = initialScrollY
        webView.load(URLRequest(url: startURL))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.parent = self
        uiView.evaluateJavaScript(Self.cssInjectionScript(settings.injectedCSS))
    }

    /// CSS is JSON-encoded before embedding so it's always a safe JS string
    /// literal, even once more (user-editable) settings are added later.
    static func cssInjectionScript(_ css: String) -> String {
        let jsonData = (try? JSONEncoder().encode([css])) ?? Data()
        let jsonArray = String(data: jsonData, encoding: .utf8) ?? "[\"\"]"
        return """
        (function() {
            var css = (\(jsonArray))[0];
            var id = 'novelreader-style';
            var el = document.getElementById(id);
            if (!el) {
                el = document.createElement('style');
                el.id = id;
                document.head.appendChild(el);
            }
            el.textContent = css;
        })();
        """
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var parent: WebView
        var pendingInitialScrollY: Double?

        init(_ parent: WebView) {
            self.parent = parent
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            webView.evaluateJavaScript(WebView.cssInjectionScript(parent.settings.injectedCSS))
            installScrollObserver(webView)

            let restoredY = pendingInitialScrollY
            if let y = restoredY {
                webView.evaluateJavaScript("window.scrollTo(0, \(y));")
                pendingInitialScrollY = nil
            }

            // Report the position we just restored (not 0), so the store
            // isn't immediately overwritten before the user scrolls again.
            if let url = webView.url {
                parent.onPositionChange(url.absoluteString, restoredY ?? 0)
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            retryFromCacheIfOffline(webView, error: error)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            retryFromCacheIfOffline(webView, error: error)
        }

        /// Default cache policy revalidates with the server and simply fails
        /// with no network. If that's why we failed, retry once accepting
        /// whatever's already cached (from ordinary browsing or an offline-
        /// prep run) instead of a hard error screen.
        private func retryFromCacheIfOffline(_ webView: WKWebView, error: Error) {
            let nsError = error as NSError
            let offlineCodes: Set<Int> = [
                NSURLErrorNotConnectedToInternet,
                NSURLErrorNetworkConnectionLost,
                NSURLErrorTimedOut,
                NSURLErrorCannotConnectToHost,
                NSURLErrorDNSLookupFailed
            ]
            guard nsError.domain == NSURLErrorDomain, offlineCodes.contains(nsError.code) else { return }
            guard let url = webView.url ?? (nsError.userInfo[NSURLErrorFailingURLErrorKey] as? URL) else { return }

            var request = URLRequest(url: url)
            request.cachePolicy = .returnCacheDataElseLoad
            webView.load(request)
        }

        private func installScrollObserver(_ webView: WKWebView) {
            // Throttled scroll reporting so we can restore position later —
            // still just observing the officially rendered page, nothing extracted.
            let script = """
            (function() {
                if (window.__novelReaderScrollHooked) { return; }
                window.__novelReaderScrollHooked = true;
                var last = 0;
                window.addEventListener('scroll', function() {
                    var now = Date.now();
                    if (now - last < 800) { return; }
                    last = now;
                    window.webkit.messageHandlers.scrollPosition.postMessage(window.scrollY);
                }, { passive: true });
            })();
            """
            webView.evaluateJavaScript(script)
        }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "scrollPosition", let y = message.body as? Double,
                  let url = message.webView?.url?.absoluteString else { return }
            parent.onPositionChange(url, y)
        }
    }
}
