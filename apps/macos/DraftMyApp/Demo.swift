#if DEBUG
import AppKit
import DraftKit

/// Nur für automatische Tests: stellt einen Zustand her, damit ein Bildschirmfoto davon entstehen kann.
/// Aufruf: DraftMyApp --shot canvas
@MainActor
enum Demo {
    static var requested: String? {
        let args = CommandLine.arguments
        return args.firstIndex(of: "--shot").flatMap { args[safe: $0 + 1] }
    }

    static func run(_ shot: String, model: AppModel) async {
        try? await Task.sleep(for: .seconds(1))
        NSApp.activate(ignoringOtherApps: true)
        model.newFolder(); model.setTitle("Reise-App", of: model.renaming!); let folder = model.renaming; model.renaming = nil
        model.newSection(); model.setTitle("Ideen", of: model.renaming!); let section = model.renaming; model.renaming = nil
        let main = model.pageID!
        model.newPage(in: folder); model.setTitle("Buchung", of: model.pageID!)
        model.newPage(section: section)
        model.open(main)
        model.togglePin(main)
        switch shot {
        case "empty": model.newPage()
        case "slash": model.openSlash()
        case "preview": model.startPreview()
        case "preview-edit":
            model.startPreview()
            model.editInPreview(model.selectedScreen!.elements.first { $0.name == "Titel" }!.id)
        case "export": model.insert(Device.all[4]); model.showExport = true
        default:
            model.insert(Device.all[4])
            model.setFilled(model.selection.screen!, true)
            model.insert(Device.all[0])
            let s = model.page!.screens[0]
            model.selection = Selection(screen: s.id, element: s.elements.first { $0.name == "Card" }!.id)
            if shot == "text" { model.selection.element = s.elements.first { $0.name == "Titel" }!.id; model.editingText = model.selection.element }
        }
    }
}
#endif
