import SwiftUI

@main
struct DraftMyAppApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        Window("Draft My App", id: "main") {
            ContentView()
                .environmentObject(model)
                .frame(minWidth: 820, minHeight: 560)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1280, height: 860)
        .commands { AppCommands(model: model) }
    }
}

struct AppCommands: Commands {
    @ObservedObject var model: AppModel

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Neue Seite") { model.newPage() }.keyboardShortcut("n")
            Button("Neuer Ordner") { model.newFolder() }.keyboardShortcut("n", modifiers: [.command, .shift])
            Button("Neuer Abschnitt") { model.newSection() }
        }
        CommandGroup(replacing: .saveItem) {
            Button("Exportieren …") { model.showExport = true }.keyboardShortcut("e")
                .disabled(model.page?.screens.isEmpty ?? true)
            Divider()
            Button("Sicherung speichern …") { model.saveBackup() }
            Button("Sicherung öffnen …") { model.openBackup() }
            Divider()
            Button("Speicherordner wählen …") { model.chooseFolder() }
            Button("Speicherordner im Finder zeigen") { NSWorkspace.shared.open(model.store.folder) }
        }
        CommandGroup(replacing: .undoRedo) {
            Button("Rückgängig") { model.undoFromMenu() }.keyboardShortcut("z")
            Button("Wiederholen") { model.redoFromMenu() }.keyboardShortcut("z", modifiers: [.command, .shift])
        }
        CommandGroup(after: .pasteboard) {
            Button("Duplizieren") { model.duplicateSelection() }.keyboardShortcut("d")
        }
        CommandGroup(before: .toolbar) {
            Button("Vorschau") { model.startPreview() }.keyboardShortcut("p")
            Button("Alles zeigen") { model.zoomToFit() }.keyboardShortcut("1")
            Button("Originalgröße") { model.zoom(to: 1) }.keyboardShortcut("0")
            Button("Vergrößern") { model.zoom(to: model.scale * 1.25) }.keyboardShortcut("+")
            Button("Verkleinern") { model.zoom(to: model.scale / 1.25) }.keyboardShortcut("-")
            Button("Seitenleiste") { model.sidebarVisible.toggle() }.keyboardShortcut("s", modifiers: [.command, .control])
            Divider()
        }
    }
}
