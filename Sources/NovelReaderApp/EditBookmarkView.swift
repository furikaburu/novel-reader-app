import SwiftUI

struct EditBookmarkView: View {
    @ObservedObject var store: BookmarkStore
    let bookmarkID: UUID
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var tagsText: String

    init(store: BookmarkStore, bookmark: Bookmark) {
        self.store = store
        self.bookmarkID = bookmark.id
        _title = State(initialValue: bookmark.title)
        _tagsText = State(initialValue: bookmark.tags.joined(separator: ", "))
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("タイトル", text: $title)
                TextField("タグ（カンマ区切り）", text: $tagsText)
                    .textInputAutocapitalization(.never)
            }
            .navigationTitle("編集")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let tags = tagsText
                            .split(separator: ",")
                            .map { $0.trimmingCharacters(in: .whitespaces) }
                            .filter { !$0.isEmpty }
                        store.updateTitleAndTags(id: bookmarkID, title: title, tags: tags)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
