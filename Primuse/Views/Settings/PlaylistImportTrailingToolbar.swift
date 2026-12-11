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
        if showBatchConfirm {
            batchConfirmItem
        } else if showFilePicker {
            filePickerItem
        } else if showDone {
            doneItem
        } else if showConfirm {
            confirmItem
        }
    }

    @ToolbarContentBuilder
    private var batchConfirmItem: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: onConfirmBatch) { Text(verbatim: batchConfirmTitle) }
                .fontWeight(.semibold)
                .disabled(!canConfirmBatch)
        }
    }

    @ToolbarContentBuilder
    private var filePickerItem: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: onPickFile) {
                Label("playlist_import_pick_file", systemImage: "folder")
            }
        }
    }

    @ToolbarContentBuilder
    private var doneItem: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button("done", action: onDone)
                .fontWeight(.semibold)
        }
    }

    @ToolbarContentBuilder
    private var confirmItem: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: onConfirm) { Text(confirmTitleKey) }
                .fontWeight(.semibold)
                .disabled(!canConfirmImport)
        }
    }
}

