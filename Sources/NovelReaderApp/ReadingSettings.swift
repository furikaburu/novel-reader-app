import Foundation
import Combine

/// Display-only preferences applied to the officially served page via
/// injected CSS (dark mode / font size / vertical writing). Never touches
/// or extracts the page's own text.
final class ReadingSettings: ObservableObject {
    @Published var fontScalePercent: Double {
        didSet { UserDefaults.standard.set(fontScalePercent, forKey: "reading.fontScalePercent") }
    }
    @Published var darkMode: Bool {
        didSet { UserDefaults.standard.set(darkMode, forKey: "reading.darkMode") }
    }
    @Published var verticalWriting: Bool {
        didSet { UserDefaults.standard.set(verticalWriting, forKey: "reading.verticalWriting") }
    }

    init() {
        let d = UserDefaults.standard
        fontScalePercent = d.object(forKey: "reading.fontScalePercent") as? Double ?? 100
        darkMode = d.bool(forKey: "reading.darkMode")
        verticalWriting = d.bool(forKey: "reading.verticalWriting")
    }

    /// CSS injected into the page itself — reformats the official markup,
    /// does not copy or store it anywhere.
    var injectedCSS: String {
        var rules = "html, body { font-size: \(Int(fontScalePercent))% !important; }"
        if darkMode {
            rules += """
            html { background: #111 !important; }
            body, p, div, span { background-color: transparent !important; color: #ddd !important; }
            a { color: #6cf !important; }
            """
        }
        if verticalWriting {
            rules += """
            body { writing-mode: vertical-rl !important; -webkit-writing-mode: vertical-rl !important; }
            """
        }
        return rules
    }
}
