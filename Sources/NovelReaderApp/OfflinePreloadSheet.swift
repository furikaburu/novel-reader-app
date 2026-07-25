import SwiftUI

/// Explicit, occasion-bound trigger for OfflinePreloadService.
/// No default count, no background scheduling — the user states what
/// they need for the specific offline period ahead of them.
struct OfflinePreloadSheet: View {
    let startURL: URL
    @Environment(\.dismiss) private var dismiss

    // @StateObject: must survive this view's body being re-evaluated while
    // preloading runs, or the in-flight WKWebView gets silently dropped.
    @StateObject private var service = OfflinePreloadService()
    @State private var count = 10

    var body: some View {
        NavigationStack {
            Form {
                Section("これからオフラインになる間に読みたい話数") {
                    Stepper("次の\(count)話", value: $count, in: 1...200)
                        .disabled(isRunning)
                }
                Section {
                    Text(statusText)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("オフライン準備")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isRunning ? "実行中…" : "開始") {
                        service.run(from: startURL, count: count)
                    }
                    .disabled(isRunning)
                }
            }
        }
    }

    private var isRunning: Bool {
        guard let progress = service.progress else { return false }
        return !progress.finished
    }

    private var statusText: String {
        guard let progress = service.progress else {
            return "これから読む分だけ、話数を指定して読み込みます。"
        }
        if progress.finished {
            return progress.stoppedEarly
                ? "\(progress.completed)話まで読み込みました（これ以上「次へ」リンクが見つからないか、通信エラーで停止しました）。"
                : "\(progress.completed)話の読み込みが完了しました。"
        }
        return "\(progress.completed)/\(progress.requested) 話 読み込み中…"
    }
}
