import SwiftUI

struct AddBookmarkView: View {
    @ObservedObject var store: BookmarkStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var urlString = ""
    @State private var tagsText = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("タイトル（空欄でURLがそのまま入ります）", text: $title)
                HStack {
                    TextField("URL", text: $urlString)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    PasteButton(payloadType: String.self) { strings in
                        if let first = strings.first { urlString = first }
                    }
                    .labelStyle(.iconOnly)
                }
                TextField("タグ（カンマ区切り、任意）", text: $tagsText)
                    .textInputAutocapitalization(.never)
            }
            .navigationTitle("追加")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") {
                        store.add(title: title, urlString: urlString)
                        if let last = store.bookmarks.last {
                            let tags = tagsText
                                .split(separator: ",")
                                .map { $0.trimmingCharacters(in: .whitespaces) }
                                .filter { !$0.isEmpty }
                            store.updateTags(id: last.id, tags: tags)
                        }
                        dismiss()
                    }
                    .disabled(URL(string: urlString) == nil)
                }
            }
        }
    }
}
