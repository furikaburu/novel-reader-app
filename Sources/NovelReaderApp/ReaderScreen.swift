import SwiftUI

struct ReaderScreen: View {
    let bookmark: Bookmark
    @ObservedObject var store: BookmarkStore
    @StateObject private var settings = ReadingSettings()

    @State private var showingSettings = false
    @State private var showingOfflinePrep = false

    var body: some View {
        Group {
            if let url = bookmark.resumeURL {
                WebView(
                    startURL: url,
                    initialScrollY: bookmark.lastScrollY,
                    settings: settings,
                    onPositionChange: { urlString, scrollY in
                        store.updateLastPosition(id: bookmark.id, urlString: urlString, scrollY: scrollY)
                    }
                )
            } else {
                Text("URLが不正です")
            }
        }
        .navigationTitle(bookmark.title)
        .navigationBarTitleDisplayMode(.inline)
        .ignoresSafeArea(edges: .bottom)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        showingSettings = true
                    } label: {
                        Label("表示設定", systemImage: "textformat.size")
                    }
                    Button {
                        showingOfflinePrep = true
                    } label: {
                        Label("オフライン準備", systemImage: "arrow.down.circle")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingSettings) {
            ReaderSettingsSheet(settings: settings)
        }
        .sheet(isPresented: $showingOfflinePrep) {
            if let url = bookmark.resumeURL {
                OfflinePreloadSheet(startURL: url)
            }
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
