import AppKit
import DraftKit
import SwiftUI
import UniformTypeIdentifiers

struct Selection: Equatable {
    var screen: UUID?
    var element: UUID?
}

struct Toast: Equatable {
    var id = UUID()
    var text: String
    var canUndo = false
}

/// Der Zustand der ganzen App.
@MainActor
final class AppModel: ObservableObject {
    @Published var library = Library() { didSet { if library != oldValue { scheduleSave() } } }
    @Published var pageID: UUID?
    @Published var selection = Selection()

    // Ansicht der Zeichenfläche
    @Published var offset = CGPoint(x: 80, y: 80)
    @Published var scale: CGFloat = 0.7
    var canvasSize = CGSize(width: 1000, height: 800)
    private var views: [UUID: (CGPoint, CGFloat)] = [:]

    // Oberfläche
    @Published var sidebarVisible = true
    @Published var slashAt: CGPoint?
    @Published var hoveredScreen: UUID?
    @Published var renaming: UUID?
    @Published var editingText: UUID?
    @Published var showExport = false
    @Published var toast: Toast?

    // Vorschau
    @Published var previewing: UUID?
    @Published var previewEditing = false
    @Published var askToSavePreview = false
    private var previewStart: Page?

    private(set) var store: Store
    private var saveTask: Task<Void, Never>?
    private var undoStack: [Library] = []
    private var redoStack: [Library] = []

    init(store: Store = Store()) {
        self.store = store
        #if DEBUG
        if let shot = Demo.requested {
            self.store = Store(folder: FileManager.default.temporaryDirectory.appendingPathComponent("draft-demo-\(UUID().uuidString)"))
            library = Self.example()
            pageID = library.pages.first?.id
            Task { await Demo.run(shot, model: self) }
            return
        }
        #endif
        load()
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.saveNow() }
        }
    }

    // MARK: Laden und Speichern

    private func load() {
        do {
            library = try store.load() ?? Self.example()
        } catch {
            store.setAsideBrokenFile()
            library = Self.example()
            show("Die Datei war nicht lesbar. Sie liegt unverändert im Speicherordner.")
        }
        pageID = library.pages.first?.id
        selection = Selection()
        undoStack = []; redoStack = []
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            if !Task.isCancelled { self?.saveNow() }
        }
    }

    func saveNow() {
        do { try store.save(library) } catch { show("Speichern hat nicht geklappt: \(error.localizedDescription)") }
    }

    /// Beim ersten Start liegt eine Beispielseite bereit.
    static func example() -> Library {
        var library = Library(), page = Page(title: "Beispiel")
        var first = Screen(device: Device.all[0], x: 0, y: 0)
        first.elements = Templates.filled(for: first.device)
        page.screens = [first]
        library.pages = [page]
        return library
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true; panel.canChooseFiles = false; panel.canCreateDirectories = true
        panel.prompt = "Hier speichern"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        saveNow()
        do {
            let target = Store(folder: url)
            if target.hasLibrary {
                // Im Ordner liegen schon Seiten: diese öffnen, nichts überschreiben
                try store.move(to: url, images: [])
                load()
                show("Seiten aus „\(url.lastPathComponent)“ geöffnet")
            } else {
                try store.move(to: url, images: usedImages(library))
                saveNow()
                show("Deine Seiten liegen jetzt in „\(url.lastPathComponent)“")
            }
        } catch { show("Der Ordner lässt sich nicht nutzen: \(error.localizedDescription)") }
    }

    private func usedImages(_ l: Library) -> Set<String> {
        Set(l.pages.flatMap(\.screens).flatMap(\.elements).compactMap(\.imageID))
    }

    func saveBackup() {
        let images = Dictionary(uniqueKeysWithValues: usedImages(library).compactMap { id in store.imageData(id).map { (id, $0) } })
        guard let data = try? JSONEncoder().encode(ProjectFile(library: library, images: images)) else { return }
        save(data, name: "Draft My App Sicherung.json", type: .json)
    }

    func openBackup() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let project = try JSONDecoder().decode(ProjectFile.self, from: Data(contentsOf: url))
            for (id, data) in project.images where UUID(uuidString: id) != nil { try store.writeImage(data, id: id) }
            pushUndo()
            // Vorhandenes bleibt, Neues kommt dazu
            library.sections += project.library.sections.filter { s in !library.sections.contains { $0.id == s.id } }
            library.folders += project.library.folders.filter { f in !library.folders.contains { $0.id == f.id } }
            let new = project.library.pages.filter { p in !library.pages.contains { $0.id == p.id } }
            library.pages += new
            if let first = new.first { open(first.id) }
            show(new.isEmpty ? "Diese Seiten sind schon da" : "\(new.count) \(new.count == 1 ? "Seite" : "Seiten") hinzugefügt", undo: !new.isEmpty)
        } catch { show("Das ist keine Sicherung von Draft My App") }
    }

    func save(_ data: Data, name: String, type: UTType) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.allowedContentTypes = [type]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try data.write(to: url, options: .atomic); show("Gespeichert") }
        catch { show("Speichern hat nicht geklappt: \(error.localizedDescription)") }
    }

    func show(_ text: String, undo: Bool = false) {
        let new = Toast(text: text, canUndo: undo)
        toast = new
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(undo ? 7 : 4))
            if self?.toast == new { self?.toast = nil }
        }
    }

    // MARK: Rückgängig

    func pushUndo() {
        if undoStack.last == library { return }
        undoStack.append(library)
        if undoStack.count > 100 { undoStack.removeFirst() }
        redoStack = []
    }

    var canUndo: Bool { !undoStack.isEmpty }

    func undo() {
        while let last = undoStack.popLast() {
            if last == library { continue }
            redoStack.append(library)
            restore(last)
            return
        }
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(library)
        restore(next)
    }

    private func restore(_ l: Library) {
        editingText = nil
        library = l
        if page == nil { pageID = l.pages.first?.id }
        if selectedScreen == nil { selection = Selection() }
        else if selectedElement == nil { selection.element = nil }
        toast = nil
    }

    /// Beim Tippen gehört ⌘Z dem Textfeld, sonst der Zeichenfläche.
    func undoFromMenu() { if !sendToTextField("undo:") { undo() } }
    func redoFromMenu() { if !sendToTextField("redo:") { redo() } }
    private func sendToTextField(_ action: String) -> Bool {
        guard NSApp.keyWindow?.firstResponder is NSTextView else { return false }
        return NSApp.sendAction(Selector((action)), to: nil, from: nil)
    }

    // MARK: Seiten, Ordner, Abschnitte

    var page: Page? { library.pages.first { $0.id == pageID } }
    private var pageIndex: Int? { library.pages.firstIndex { $0.id == pageID } }

    func open(_ id: UUID) {
        guard id != pageID else { return }
        if let pageID { views[pageID] = (offset, scale) }
        editingText = nil
        selection = Selection()
        pageID = id
        if let view = views[id] { (offset, scale) = view } else { zoomToFit() }
    }

    func newPage(in folder: UUID? = nil, section: UUID? = nil) {
        pushUndo()
        var new = Page()
        new.folderID = folder; new.sectionID = section
        library.pages.append(new)
        if let i = library.folders.firstIndex(where: { $0.id == folder }) { library.folders[i].isOpen = true }
        open(new.id)
    }

    func newFolder(in section: UUID? = nil) {
        pushUndo()
        let new = Folder(name: "Neuer Ordner", sectionID: section)
        library.folders.append(new); renaming = new.id
    }

    func newSection() {
        pushUndo()
        let new = PageSection(name: "Neuer Abschnitt")
        library.sections.append(new); renaming = new.id
    }

    func setTitle(_ title: String, of id: UUID) {
        if let i = library.pages.firstIndex(where: { $0.id == id }) { library.pages[i].title = title }
        if title.trimmingCharacters(in: .whitespaces).isEmpty { return }
        if let i = library.folders.firstIndex(where: { $0.id == id }) { library.folders[i].name = title }
        if let i = library.sections.firstIndex(where: { $0.id == id }) { library.sections[i].name = title }
    }

    func togglePin(_ id: UUID) {
        guard let i = library.pages.firstIndex(where: { $0.id == id }) else { return }
        pushUndo(); library.pages[i].pinned.toggle()
    }

    func move(_ id: UUID, toFolder folder: UUID?, section: UUID? = nil) {
        guard id != folder else { return }
        pushUndo()
        if let i = library.pages.firstIndex(where: { $0.id == id }) {
            library.pages[i].folderID = folder; library.pages[i].sectionID = folder == nil ? section : nil
        } else if folder == nil, let i = library.folders.firstIndex(where: { $0.id == id }) {
            library.folders[i].sectionID = section
        }
    }

    func toggleFolder(_ id: UUID) {
        if let i = library.folders.firstIndex(where: { $0.id == id }) { library.folders[i].isOpen.toggle() }
    }

    func duplicatePage(_ id: UUID) {
        guard let i = library.pages.firstIndex(where: { $0.id == id }) else { return }
        pushUndo()
        var copy = library.pages[i]
        copy.id = UUID(); copy.pinned = false; copy.title = copy.displayTitle + " Kopie"
        for s in copy.screens.indices { copy.screens[s] = fresh(copy.screens[s]) }
        library.pages.insert(copy, at: i + 1)
        open(copy.id)
    }

    func deletePage(_ id: UUID) {
        guard let i = library.pages.firstIndex(where: { $0.id == id }) else { return }
        pushUndo()
        let title = library.pages[i].displayTitle
        library.pages.remove(at: i)
        if pageID == id {
            pageID = nil
            if let next = library.pages[safe: i] ?? library.pages.last { open(next.id) }
            selection = Selection()
        }
        show("„\(title)“ gelöscht", undo: true)
    }

    /// Löscht nur den Ordner oder Abschnitt. Die Seiten darin bleiben.
    func deleteContainer(_ id: UUID) {
        pushUndo()
        let parent = library.folders.first { $0.id == id }?.sectionID
        for i in library.pages.indices {
            if library.pages[i].folderID == id { library.pages[i].folderID = nil; library.pages[i].sectionID = parent }
            if library.pages[i].sectionID == id { library.pages[i].sectionID = nil }
        }
        for i in library.folders.indices where library.folders[i].sectionID == id { library.folders[i].sectionID = nil }
        library.folders.removeAll { $0.id == id }
        library.sections.removeAll { $0.id == id }
        show("Gelöscht. Die Seiten sind noch da.", undo: true)
    }

    // MARK: Screens und Elemente

    var selectedScreen: Screen? { page?.screens.first { $0.id == selection.screen } }
    var selectedElement: Element? { selectedScreen?.elements.first { $0.id == selection.element } }
    /// Ausgewählter Screen, sonst der erste
    var targetScreen: Screen? { selectedScreen ?? page?.screens.first }

    func updateScreen(_ id: UUID, _ change: (inout Screen) -> Void) {
        guard let p = pageIndex, let s = library.pages[p].screens.firstIndex(where: { $0.id == id }) else { return }
        change(&library.pages[p].screens[s])
    }

    func updateElement(_ id: UUID, in screen: UUID, _ change: (inout Element) -> Void) {
        updateScreen(screen) { s in
            if let i = s.elements.firstIndex(where: { $0.id == id }) { change(&s.elements[i]) }
        }
    }

    /// Ändert das ausgewählte Element als einen Rückgängig-Schritt.
    func editSelected(undo: Bool = true, _ change: (inout Element) -> Void) {
        guard let s = selection.screen, let e = selection.element else { return }
        if undo { pushUndo() }
        updateElement(e, in: s) { change(&$0); $0.fitText() }
    }

    func insert(_ device: Device) {
        if page == nil { newPage() }
        guard let p = pageIndex else { return }
        pushUndo()
        let screens = library.pages[p].screens
        let x = screens.map { $0.x + $0.size.width }.max().map { $0 + 100 } ?? 0
        let y = screens.last?.y ?? 0
        let new = Screen(device: device, x: x, y: y)
        library.pages[p].screens.append(new)
        selection = Selection(screen: new.id)
        slashAt = nil
        withAnimation(.easeOut(duration: 0.25)) { zoomToFit() }
    }

    func setFilled(_ id: UUID, _ filled: Bool) {
        guard let s = page?.screens.first(where: { $0.id == id }) else { return }
        pushUndo()
        updateScreen(id) { $0.elements = filled ? Templates.filled(for: s.device) : [] }
        let hadContent = !s.elements.isEmpty && s.elements.map(\.text) != Templates.filled(for: s.device).map(\.text)
        selection = Selection(screen: id)
        if hadContent { show(filled ? "Inhalt ersetzt" : "Screen geleert", undo: true) }
    }

    /// Fügt ein Element in die Mitte des Screens ein. Ohne Screen öffnet sich zuerst die Rahmen-Auswahl.
    func insert(_ make: (_ w: Double, _ h: Double) -> Element) {
        slashAt = nil
        guard let screen = targetScreen else { openSlash(); return }
        pushUndo()
        let new = make(screen.size.width, screen.size.height)
        updateScreen(screen.id) { $0.elements.append(new) }
        selection = Selection(screen: screen.id, element: new.id)
        if new.kind == .text { editingText = new.id }
    }

    func insertText() {
        insert { w, h in Templates.text("Text", x: 20, y: h / 2 - 14, w: w - 40, size: 20, weight: 500) }
    }
    func insertRect() {
        insert { w, h in Templates.shape(name: "Fläche", x: w / 2 - 80, y: h / 2 - 60, w: 160, h: 120, color: "#CFE7E4", radius: 20) }
    }
    func insertEllipse() {
        insert { w, h in Templates.shape(.ellipse, name: "Kreis", x: w / 2 - 60, y: h / 2 - 60, w: 120, h: 120, color: "#CFE7E4") }
    }
    func insertIcon(_ id: String) {
        insert { w, h in Templates.icon(id, x: w / 2 - 16, y: h / 2 - 16, size: 32) }
    }

    private func pickImage() -> (id: String, size: CGSize)? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        if let image = try? store.addImage(from: url) { return image }
        show("Dieses Bild lässt sich nicht öffnen")
        return nil
    }

    func insertImage() {
        slashAt = nil
        guard targetScreen != nil else { openSlash(); return }
        guard let image = pickImage() else { return }
        let ratio = Double(image.size.height / image.size.width), width = Double(image.size.width)
        insert { screenW, screenH in
            let w = min(screenW - 40, width)
            let h = min(w * ratio, screenH * 0.7)
            var e = Templates.shape(.image, name: "Bild", x: (screenW - w) / 2, y: (screenH - h) / 2, w: w, h: h, color: "#C9D3D1", radius: 16)
            e.imageID = image.id
            return e
        }
    }

    func replaceImage() {
        guard let image = pickImage() else { return }
        editSelected { $0.imageID = image.id }
    }

    private func fresh(_ s: Screen) -> Screen {
        var copy = s
        copy.id = UUID()
        for i in copy.elements.indices { copy.elements[i].id = UUID() }
        return copy
    }

    func duplicateSelection() {
        guard previewing == nil, let p = pageIndex, let screen = selectedScreen else { return }
        pushUndo()
        if var e = selectedElement {
            e.id = UUID(); e.x += 16; e.y += 16
            updateScreen(screen.id) { $0.elements.append(e) }
            selection.element = e.id
        } else {
            var copy = fresh(screen)
            copy.x = (library.pages[p].screens.map { $0.x + $0.size.width }.max() ?? 0) + 100
            library.pages[p].screens.append(copy)
            selection = Selection(screen: copy.id)
            zoomToFit()
        }
    }

    func deleteSelection() {
        guard let p = pageIndex, let screen = selection.screen else { return }
        pushUndo()
        if let e = selection.element {
            updateScreen(screen) { $0.elements.removeAll { $0.id == e } }
            selection.element = nil
        } else {
            library.pages[p].screens.removeAll { $0.id == screen }
            selection = Selection()
            show("Screen gelöscht", undo: true)
        }
    }

    /// Eine Ebene nach vorn (+1) oder hinten (-1)
    func reorder(_ step: Int) {
        guard let s = selection.screen, let id = selection.element else { return }
        pushUndo()
        updateScreen(s) { screen in
            guard let i = screen.elements.firstIndex(where: { $0.id == id }) else { return }
            let j = min(max(i + step, 0), screen.elements.count - 1)
            screen.elements.swapAt(i, j)
        }
    }

    func nudge(_ dx: Double, _ dy: Double) {
        guard let s = selection.screen else { return }
        pushUndo()
        if let e = selection.element { updateElement(e, in: s) { $0.x += dx; $0.y += dy } }
        else { updateScreen(s) { $0.x += dx; $0.y += dy } }
    }

    // MARK: Zoom

    func zoomToFit() {
        guard let screens = page?.screens, let first = screens.first else { offset = CGPoint(x: 80, y: 80); return }
        let all = screens.dropFirst().reduce(first.frame) { $0.union($1.frame) }
        // Oben Platz für den Namen, unten für die beiden Leisten
        let area = CGRect(x: 48, y: 56, width: max(100, canvasSize.width - 96), height: max(100, canvasSize.height - 56 - 146))
        scale = min(1, max(0.1, min(area.width / all.width, area.height / all.height)))
        offset = CGPoint(x: area.midX - all.midX * scale, y: area.midY - all.midY * scale)
    }

    func zoom(to new: CGFloat, around point: CGPoint? = nil) {
        let p = point ?? CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
        let target = min(4, max(0.08, new))
        offset = CGPoint(x: p.x - (p.x - offset.x) * target / scale, y: p.y - (p.y - offset.y) * target / scale)
        scale = target
    }

    func openSlash(at point: CGPoint? = nil) {
        editingText = nil
        slashAt = point ?? CGPoint(x: canvasSize.width / 2 - 140, y: max(20, canvasSize.height / 2 - 220))
    }

    // MARK: Vorschau

    func startPreview() {
        guard previewing == nil, let screen = targetScreen else {
            if previewing == nil { openSlash() }
            return
        }
        editingText = nil; slashAt = nil
        selection = Selection(screen: screen.id)
        previewing = screen.id
    }

    func editInPreview(_ element: UUID) {
        previewStart = page
        selection.element = element
        previewEditing = true
    }

    func savePreview() { previewEditing = false; selection.element = nil; previewStart = nil }

    func resetPreview() {
        guard let start = previewStart, let i = pageIndex, library.pages[i] != start else { return }
        pushUndo()
        library.pages[i] = start
        if selectedElement == nil { selection.element = nil }
    }

    func closePreview() {
        if previewEditing {
            if page != previewStart { askToSavePreview = true; return }
            savePreview()
            return
        }
        previewing = nil
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
