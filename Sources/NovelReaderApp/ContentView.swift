import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var store = BookmarkStore()
    @State private var showingAddSheet = false
    @State private var showingSearch = false
    @State private var tagFilter: String?
    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var importErrorMessage: String?
    @State private var showingImportError = false
    @State private var pendingImport: [Bookmark]?
    @State private var showingImportConfirm = false
    @State private var editingBookmark: Bookmark?

    private var visibleBookmarks: [Bookmark] {
        guard let tagFilter else { return store.bookmarks }
        return store.bookmarks.filter { $0.tags.contains(tagFilter) }
    }

    private var allTags: [String] {
        Array(Set(store.bookmarks.flatMap(\.tags))).sorted()
    }

    var body: some View {
        NavigationStack {
            List {
                if !allTags.isEmpty {
                    Section {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                tagChip(nil, label: "すべて")
                                ForEach(allTags, id: \.self) { tag in
                                    tagChip(tag, label: tag)
                                }
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                }

                ForEach(visibleBookmarks) { bookmark in
                    NavigationLink {
                        ReaderScreen(bookmark: bookmark, store: store)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(bookmark.title)
                            if !bookmark.tags.isEmpty {
                                Text(bookmark.tags.joined(separator: ", "))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            editingBookmark = bookmark
                        } label: {
                            Label("編集", systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
                }
                .onDelete(perform: store.remove)
            }
            .navigationTitle("リーダー")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    // One tap: copy a link in Safari, come back, tap this —
                    // no typing. Title defaults to the URL; rename later by
                    // swiping the row left and tapping "編集".
                    PasteButton(payloadType: String.self) { strings in
                        guard let first = strings.first, URL(string: first) != nil else { return }
                        store.add(title: "", urlString: first)
                    }
                    .labelStyle(.iconOnly)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingSearch = true
                    } label: {
                        Image(systemName: "magnifyingglass")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    EditButton()
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button {
                            showingExporter = true
                        } label: {
                            Label("書き出し（iCloud Drive等へ保存）", systemImage: "square.and.arrow.up")
                        }
                        Button {
                            showingImporter = true
                        } label: {
                            Label("読み込み", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddBookmarkView(store: store)
            }
            .sheet(isPresented: $showingSearch) {
                SearchView()
            }
            .sheet(item: $editingBookmark) { bookmark in
                EditBookmarkView(store: store, bookmark: bookmark)
            }
            .fileExporter(
                isPresented: $showingExporter,
                document: BookmarkTransferDocument(bookmarks: store.bookmarks),
                contentType: .json,
                defaultFilename: "novelreader_bookmarks"
            ) { _ in }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.json]
            ) { result in
                switch result {
                case .success(let url):
                    loadPendingImport(from: url)
                case .failure(let error):
                    importErrorMessage = error.localizedDescription
                    showingImportError = true
                }
            }
            .alert("読み込みエラー", isPresented: $showingImportError) {
                Button("OK") { importErrorMessage = nil }
            } message: {
                Text(importErrorMessage ?? "")
            }
            .confirmationDialog(
                pendingImport.map { "現在の\(store.bookmarks.count)件を、読み込んだ\($0.count)件で置き換えます。よろしいですか？" } ?? "",
                isPresented: $showingImportConfirm,
                titleVisibility: .visible
            ) {
                Button("置き換える", role: .destructive) {
                    if let pendingImport {
                        store.replaceAll(with: pendingImport)
                    }
                    pendingImport = nil
                }
                Button("キャンセル", role: .cancel) {
                    pendingImport = nil
                }
            }
        }
    }

    private func loadPendingImport(from url: URL) {
        guard url.startAccessingSecurityScopedResource() else {
            importErrorMessage = "ファイルにアクセスできませんでした"
            showingImportError = true
            return
        }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode([Bookmark].self, from: data)
            pendingImport = decoded
            showingImportConfirm = true
        } catch {
            importErrorMessage = error.localizedDescription
            showingImportError = true
        }
    }

    @ViewBuilder
    private func tagChip(_ tag: String?, label: String) -> some View {
        Button {
            tagFilter = tag
        } label: {
            Text(label)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(tagFilter == tag ? Color.accentColor : Color.gray.opacity(0.2))
                .foregroundStyle(tagFilter == tag ? Color.white : Color.primary)
                .clipShape(Capsule())
        }
        .padding(.horizontal, 2)
    }
}
