import SwiftUI

struct PlaylistImportTrailingToolbar: ToolbarContent {
    let showBatchConfirm: Bool
    let showFilePicker: Bool
    let showDone: Bool
    let showConfirm: Bool
    let batchConfirmTitle: String
    let canConfirmBatch: Bool
    let canConfirmImport: Bool
    let confirmTitleKey: LocalizedStringKey
    let onConfirmBatch: () -> Void
    let onPickFile: () -> Void
    let onDone: () -> Void
    let onConfirm: () -> Void

    @ToolbarContentBuilder
    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            trailingControl
        }
    }

    private var trailingControl: AnyView {
        if showBatchConfirm {
            return AnyView(
                Button(action: onConfirmBatch) { Text(verbatim: batchConfirmTitle) }
                    .fontWeight(.semibold)
                    .disabled(!canConfirmBatch)
            )
        }
        if showFilePicker {
            return AnyView(
                Button(action: onPickFile) {
                    Label("playlist_import_pick_file", systemImage: "folder")
                }
            )
        }
        if showDone {
            return AnyView(Button("done", action: onDone).fontWeight(.semibold))
        }
        if showConfirm {
            return AnyView(
                Button(action: onConfirm) { Text(confirmTitleKey) }
                    .fontWeight(.semibold)
                    .disabled(!canConfirmImport)
            )
        }
        return AnyView(EmptyView())
    }
}
