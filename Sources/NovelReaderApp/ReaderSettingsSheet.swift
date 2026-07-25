import SwiftUI

struct ReaderSettingsSheet: View {
    @ObservedObject var settings: ReadingSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("文字サイズ") {
                    Slider(value: $settings.fontScalePercent, in: 60...200, step: 10) {
                        Text("文字サイズ")
                    }
                    Text("\(Int(settings.fontScalePercent))%")
                        .foregroundStyle(.secondary)
                }
                Section {
                    Toggle("ダークモード", isOn: $settings.darkMode)
                    Toggle("縦書き", isOn: $settings.verticalWriting)
                }
                Section {
                    Text("画面の読み上げ機能は設定アプリ ▸ アクセシビリティ ▸ 読み上げコンテンツ から有効化できます。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("表示設定")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }
}
