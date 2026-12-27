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
        case "eingaben": await Inputs(model: model).run()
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

/// Spielt echte Maus- und Tastatureingaben ab und prüft das Ergebnis.
@MainActor
private struct Inputs {
    let model: AppModel
    private var window: NSWindow { NSApp.windows.first { $0.isVisible && $0.contentView != nil }! }

    private func find<V: NSView>(_ type: V.Type, in view: NSView? = nil) -> V? {
        let root = view ?? window.contentView!
        if let hit = root as? V { return hit }
        for child in root.subviews { if let hit = find(type, in: child) { return hit } }
        return nil
    }

    private func pause(_ seconds: Double = 0.25) async { try? await Task.sleep(for: .seconds(seconds)) }

    private func check(_ name: String, _ ok: Bool) { print(ok ? "OK      \(name)" : "FEHLER  \(name)"); fflush(stdout) }

    private func key(_ characters: String, code: UInt16 = 0) async {
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            window.sendEvent(NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                              windowNumber: window.windowNumber, context: nil, characters: characters,
                                              charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)!)
        }
        await pause(0.08)
    }

    private func mouse(_ type: NSEvent.EventType, _ p: CGPoint, in view: NSView, clicks: Int = 1) {
        window.sendEvent(NSEvent.mouseEvent(with: type, location: view.convert(p, to: nil), modifierFlags: [],
                                            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
                                            eventNumber: 0, clickCount: clicks, pressure: 1)!)
    }

    private func element(_ name: String) -> Element? { model.page!.screens[0].elements.first { $0.name == name } }

    func run() async {
        await pause(1)
        model.selection = Selection()
        guard let canvas = find(CanvasNSView.self) else { check("Zeichenfläche gefunden", false); return }
        window.makeFirstResponder(canvas)

        await key("/")
        await pause(0.5)
        check("/ öffnet die Vorschläge", model.slashAt != nil)
        for c in "pixel" { await key(String(c)) }
        await key("\r", code: 36)
        await pause(0.5)
        check("Suchen und Enter fügt den Rahmen ein", model.page!.screens.last?.deviceID == Device.all[4].id)

        func center(_ e: Element) -> CGPoint {
            let s = model.page!.screens[0], r = canvas.viewRect(e.rect.offsetBy(dx: s.x, dy: s.y))
            return CGPoint(x: r.midX, y: r.maxY - 12 * model.scale)
        }
        let card = model.page!.screens[0].elements.first { $0.name == "Card" && $0.kind == .rect }!
        let label = model.page!.screens[0].elements.first { $0.name == "Card" && $0.kind == .text }!
        let from = center(card)
        mouse(.leftMouseDown, from, in: canvas)
        for i in 1...6 { mouse(.leftMouseDragged, CGPoint(x: from.x, y: from.y + CGFloat(i) * 10), in: canvas); await pause(0.03) }
        mouse(.leftMouseUp, CGPoint(x: from.x, y: from.y + 60), in: canvas)
        await pause()
        let moved = model.page!.screens[0].elements
        check("Karte mit der Maus ziehen", moved.first { $0.id == card.id }!.y > card.y + 30)
        check("Text auf der Karte wandert mit",
              moved.first { $0.id == label.id }!.y - label.y == moved.first { $0.id == card.id }!.y - card.y)
        model.undoFromMenu()
        await pause()
        check("Rückgängig", element("Card")?.y == card.y)

        let title = element("Titel")!, spot = center(title)
        for n in 1...2 { mouse(.leftMouseDown, spot, in: canvas, clicks: n); mouse(.leftMouseUp, spot, in: canvas, clicks: n); await pause(0.05) }
        await pause()
        for c in "Hallo" { await key(String(c)) }
        check("Doppelklick und Tippen ändert den Text", model.page!.screens[0].elements.first { $0.id == title.id }?.text == "Hallo")
        await key("\u{1B}", code: 53)
        await pause()
        check("Escape beendet das Tippen", model.editingText == nil && window.firstResponder === canvas)

        let count = model.page!.screens[0].elements.count
        await key("\u{7F}", code: 51)
        check("Löschtaste entfernt das Element", model.page!.screens[0].elements.count == count - 1)
        model.undoFromMenu()

        model.saveNow()
        check("Speichern und wieder laden", (try? model.store.load()) == model.library)

        model.startPreview()
        await pause(0.6)
        guard let preview = find(PreviewNSView.self) else { check("Vorschau öffnet sich", false); return }
        let (origin, scale) = preview.layout, target = model.page!.screens[0].elements.first { $0.id == title.id }!.rect
        let p = CGPoint(x: origin.x + (target.minX + 40) * scale, y: origin.y + target.midY * scale)
        mouse(.leftMouseDown, p, in: preview)
        await pause(0.7)
        mouse(.leftMouseUp, p, in: preview)
        check("Vorschau öffnet sich", model.previewing != nil)
        // Das Bildschirmfoto zeigt jetzt den Stift am gedrückten Text
    }
}
#endif
